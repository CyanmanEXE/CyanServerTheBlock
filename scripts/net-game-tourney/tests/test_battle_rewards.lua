-- Run from server root. Real tournament flow, authority, reward registration,
-- reward selection and persistence. Mock engine transport and balances.
local listeners = {}
local balances = {A=100,B=100}
local frags = {A=0,B=0}
local sent = {}
local boards = {
    {id=1,type="Tournament Board",custom_properties={
        ["Board Type"]="hosted",["Tournament Battle Reward Money"]=250,
        ["Tournament Battle Reward BugFrags"]=2,
    }},
}
Net = {
    on=function(_,name,fn)
        listeners[name]=listeners[name] or {}
        listeners[name][#listeners[name]+1]=fn
    end,
    list_areas=function() return {"hub"} end,
    list_objects=function() return {1} end,
    get_object_by_id=function() return boards[1] end,
    is_player=function(pid) return balances[pid]~=nil end,
    is_player_battling=function()return false end,
    get_player_area=function()return "hub" end,
    get_player_secret=function(pid)return pid end,
    get_player_name=function(pid)return pid end,
    get_player_money=function(pid)return balances[pid] end,
    get_player_fragments=function(pid)return frags[pid] end,
    provide_asset_for_player=function()end,
    send_player_battle_rewards=function(pid,packets)
        sent[#sent+1]={pid=pid,packets=packets}
        -- Simulate a native build which applies packets immediately.
        for _,p in ipairs(packets) do
            if p.type==0 then balances[pid]=balances[pid]+p.value
            elseif p.type==3 then frags[pid]=frags[pid]+p.value
            else error("Unexpected reward packet") end
        end
    end,
}
Async={
    promisify=function(co)local ok,x,y=coroutine.resume(co);assert(ok,x);return {mock=true,x=x,y=y}end,
    await=function(x)if type(x)=="table" and x.mock then return x.x,x.y end;return x end,
    sleep=function()end,
}
local function emit(name,event)
    for _,listener in ipairs(listeners[name] or {}) do listener(event) end
end
local function result(pid,reason,extra)
    local e={player_id=pid,reason=reason,health=reason==1 and 500 or 0,score=10}
    for k,v in pairs(extra or {}) do e[k]=v end
    emit("battle_results",e)
    return e
end
local function exit(pid)emit("battle_exit",{player_id=pid})end
local prefix="scripts/ezlibs-scripts/"
local function mock(name,value)package.loaded[name]=value end
local logger={info=function()end};logger.register_subsystem=function()return logger end
mock("scripts/logger/logger",{register=function()return logger end})
mock(prefix.."ezwarps/main",{})
mock(prefix.."ezmemory",{
    get_player_money=Net.get_player_money,get_player_fragments=Net.get_player_fragments,
    set_player_money=function(pid,n)balances[pid]=n end,
    set_player_fragments=function(pid,n)frags[pid]=n end,
})
mock(prefix.."helpers",{ensure_directory=function()end})
mock(prefix.."eztriggers/eztriggers",{})
mock(prefix.."object_registry",{register_handler=function()end})
mock(prefix.."ezconfig",{ENCOUNTERS_PATH="encounters/"})
mock(prefix.."ezbus",{emit=function()end})
mock(prefix.."ezencounters/scale_registry",{init=function()end})
mock("scripts/player-interface/main",{})
mock("scripts/net-game-tourney/tournament-ui",{})
mock("scripts/net-game-tourney/board-menu",{})
mock("scripts/net-game-tourney/ui-pos",{})
local L=require("scripts/activityAPI/lobby")
require("scripts/activityAPI/authority").map.get_for_player=function()end
local Manager=require("scripts/net-game-tourney/tournament-manager")
local Host=require("scripts/net-game-tourney/host-settings")
local Core=require("scripts/net-game-tourney/tournament-core")
local State=require("scripts/net-game-tourney/tournament-state")
local Flow=require("scripts/net-game-tourney/tournament-flow")
local Policy=require("scripts/net-game-tourney/battle-rewards")
Manager.init()
local function config()return assert(Manager.get_queue("hub",1)).effective_settings end
assert(config().battle_rewards==false,"amounts alone must not enable rewards")
boards[1].custom_properties["Tournament Battle Rewards"]=true
Manager.scan_tournament_boards()
local policy=config().battle_rewards
assert(policy.enabled and policy.money==250 and policy.bugfrags==2)
assert(not Host.validate("battle_rewards",false))
assert(Host.resolve({board_type="hosted",battle_rewards=false},{battle_rewards=policy}).battle_rewards==false)
local visible={}
for _,row in ipairs(Host.rows(config(),false))do visible[row.id]=row end
assert(visible.battle_rewards.right=="On" and visible.battle_rewards.selectable==false)
assert(visible.battle_reward_money.right=="250" and visible.battle_reward_bugfrags.right=="2")
assert(visible.battle_reward_money.text=="Money / match" and visible.battle_reward_bugfrags.text=="BugFrags / match")
boards[1].custom_properties["Tournament Battle Rewards"]=nil
Manager.scan_tournament_boards()
assert(config().battle_rewards==false and policy.money==250,"rescan must not mutate snapshot")
assert(not Policy.normalize({enabled=true,money=-1,bugfrags=1.5}))
print("PASS: default off, explicit board opt-in, immutable policy, read-only rules, no host override")

local lobby=assert(L.open("tournament",{"A","B"},{min_players=2,max_players=8,require_ready=false}))
assert(L.begin(lobby.id,"A"));assert(L.commit(lobby.id,"hub"))
local tid=assert(Core.create_tournament({lobby_id=lobby.id,force_pvp_hp=false,best_of=1,battle_timeout_seconds=1}))
local tournament=State.get_tournament(tid)
local index=0
local function play(pvp,mode,best_of,format,reverse)
    index=index+1
    local match={player1={id="A",type="player",name="A"},player2=pvp and {id="B",type="player",name="B"} or {id="npc:airman",type="npc",name="NPC"},
        best_of=best_of or 1,match_format=format or (best_of and "best_of" or "single"),battles={},wins={p1=0,p2=0}}
    if reverse then match.player1,match.player2=match.player2,match.player1 end
    tournament.matches.round1[index]=match
    Flow.start_player_battle(tid,1,index,match)
    assert(match.completed,mode)
    return match
end
local function promise(e)return {and_then=function(fn)fn(e)end}end
local function assert_presentation(data,hidden)
    assert(type(data)=="table" and data.no_results==hidden and data.no_battle_rewards==hidden,
        "Battle results presentation must match the registered reward policy")
    assert(data.rewards==nil,"Reward amounts must remain server-owned")
end
local hidden_payloads={}
Async.initiate_encounter=function(pid,_,data)
    assert_presentation(data,true)
    assert(data~=hidden_payloads[#hidden_payloads],"Each fight needs its own payload")
    hidden_payloads[#hidden_payloads+1]=data
    local e=result(pid,1);exit(pid);return promise(e)
end
play(false,"disabled")
play(false,"disabled best of",3)
assert(#hidden_payloads==3)
assert(#sent==0 and not package.loaded[prefix.."ezencounters/main"],"default path must not eagerly load enc library")
tournament.config.battle_rewards=policy
local hits=0
local last_payload
Async.initiate_encounter=function(pid,_,data)
    assert_presentation(data,hits==0)
    if hits==0 then assert(not package.loaded[prefix.."ezencounters/main"],"non-deciding fight must not load rewards") end
    assert(data~=last_payload)
    last_payload=data
    hits=hits+1
    local e=result(pid,1);result(pid,1);exit(pid);return promise(e)
end
play(false,"best of",3)
assert(hits==2 and #sent==1 and balances.A==350 and frags.A==2,"one prize per match-winning native victory, no duplicates")
for _,failure in ipairs({{reason=2},{reason=3},{reason=4},{reason=1,ran=true},{reason=1,fled=true},{reason=1,cancelled=true},{reason=1,missing_battle_results=true},{reason=0,won=true}}) do
    Async.initiate_encounter=function(pid)
        local e=result(pid,failure.reason,failure);exit(pid);return promise(e)
    end
    play(false,"non-victory")
    assert(#sent==1)
end
print("PASS: default suppression, one match-winning prize for two best-of victories, duplicates, losses, draws and runs")
-- If opt-in registration fails, the actual dispatched presentation still
-- suppresses an empty reward scene; the bracket remains playable.
local EncForTest=require(prefix.."ezencounters/main")
local register=EncForTest.register_external_battle
EncForTest.register_external_battle=function()error("mock registration failure")end
Async.initiate_encounter=function(pid,_,data)
    assert_presentation(data,true)
    local e=result(pid,1);exit(pid);return promise(e)
end
play(false,"registration failure")
assert(#sent==1)
EncForTest.register_external_battle=register
print("PASS: per-fight flags for single/best-of, opt-in and failed registration")

-- Native PvP results are per participant; opponent may report after the
-- Async promise for the first fighter has completed.
Async.initiate_pvp=function(a,b)
    local e=result(a,2);exit(a);return promise(e)
end
play(true,"pvp")
assert(#sent==1)
result("B",1);result("B",1);exit("B")
assert(#sent==2 and sent[2].pid=="B" and balances.B==350 and frags.B==2)
print("PASS: PvP reward uses the winning player's native event, not the bracket's result")

Async.initiate_encounter=function()error("mock start failure")end
play(false,"start failure")
result("A",1)
assert(#sent==2)
Async.initiate_encounter=function()return {and_then=function()end}end
play(false,"timeout")
result("A",1);exit("A");assert(#sent==2)
Async.initiate_pvp=function()return {and_then=function()end}end
play(true,"pvp timeout")
result("A",1);result("B",1);assert(#sent==2)
Async.initiate_encounter=function(pid)exit(pid);return promise({reason=2})end
play(false,"missing results")
result("A",1);assert(#sent==2)

-- Exercise real dispatch and native results for every relevant series shape.
local function series(format,best_of,outcomes,hidden,expected_prize,reverse)
    local before=#sent
    local money,bugfrags=balances.A,frags.A
    local fight=0
    local observed={}
    local grants={}
    Async.initiate_encounter=function(pid,_,data)
        fight=fight+1
        observed[fight]={pid=pid,data=data}
        local n=#sent
        local e=result(pid,outcomes[fight]);result(pid,outcomes[fight]);exit(pid)
        grants[fight]=#sent-n
        return promise(e)
    end
    local match=play(false,format.." series",best_of,format,reverse)
    assert(fight==#outcomes)
    for i,entry in ipairs(observed) do
        assert(entry.pid=="A" and (i==1 or entry.data~=observed[i-1].data))
        assert_presentation(entry.data,hidden[i])
        assert(grants[i]==((i==fight and expected_prize) or 0),"Reward must occur only on the final winning fight")
        assert(match.battles[i].winner_id==(outcomes[i]==1 and "A" or "npc:airman"))
    end
    assert(#sent-before==expected_prize)
    assert(balances.A==money+250*expected_prize and frags.A==bugfrags+2*expected_prize)
    return match
end
series("single",1,{1},{false},1)
series("best_of",3,{1,1},{true,false},1)
series("best_of",3,{1,2,1},{true,false,false},1)
series("best_of",3,{2,1,1},{true,true,false},1,true)
series("best_of",3,{2,1,2},{true,true,false},0)
series("best_of",3,{2,2},{true,true},0)
series("best_of",5,{1,1,1,1},{true,true,true,false},1)
local final_loss=series("best_of",5,{1,1,1,2},{true,true,true,false},0)
assert(final_loss.winner.id=="A","Series winner must not change if final battle is lost")
series("best_of",5,{1,2,1,2,1},{true,true,true,false,false},1)
series("best_of",5,{2,2,1,1,1},{true,true,true,true,false},1)
series("first_to",3,{1,1},{true,false},1)
series("first_to",3,{2,1,1},{true,true,false},1)
series("first_to",5,{1,1,1},{true,true,false},1)
series("first_to",5,{1,2,1,2,1},{true,true,true,false,false},1)
print("PASS: single, best-of sweep, comeback, tie-breaks, final loss, early first-to finish, reversed sides")

-- Check both PvP players against the same series score; native presentation
-- and dispatch are unchanged.
local start=#sent
local pvp_fight=0
local pvp_grants={}
Async.initiate_pvp=function(a,b)
    pvp_fight=pvp_fight+1
    local a_wins=pvp_fight~=2
    local e=result(a,a_wins and 1 or 2)
    result(b,a_wins and 2 or 1);exit(a);exit(b)
    pvp_grants[pvp_fight]=#sent-start
    return promise(e)
end
play(true,"pvp decider",3)
assert(pvp_fight==3 and pvp_grants[1]==0 and pvp_grants[2]==0 and pvp_grants[3]==1)
assert(#sent==start+1 and sent[#sent].pid=="A")
print("PASS: PvP decider awards only the native match-winning fighter")

-- Exhaustively compare both prospective sides with the actual match rules
-- for every reachable score state in all supported formats.
local Rules=require("scripts/net-game-tourney/match-rules")
local states=0
for _,format in ipairs({"single","best_of","first_to"}) do
    for _,best_of in ipairs(format=="single" and {1} or {1,3,5,7,9}) do
        for a=0,best_of do
            for b=0,best_of-a do
                local match={match_format=format,best_of=best_of,wins={p1=a,p2=b},
                    player1={type="player",id="A"},player2={type="player",id="B"}}
                if a+b<best_of and not Rules.winning_side(match) then
                    states=states+1
                    local candidates=Policy.eligible_players(match)
                    local eligible={}
                    for _,id in ipairs(candidates) do eligible[id]=true end
                    for side=1,2 do
                        local hypothetical={match_format=format,best_of=best_of,
                            wins={p1=a+(side==1 and 1 or 0),p2=b+(side==2 and 1 or 0)}}
                        assert((eligible[side==1 and "A" or "B"]==true)==(Rules.winning_side(hypothetical)==side))
                    end
                    assert(match.wins.p1==a and match.wins.p2==b,"Prediction mutated live score")
                    match.completed=true
                    assert(#Policy.eligible_players(match)==0)
                end
            end
        end
    end
end
print("PASS: both reward candidates checked across "..states.." score states without mutation")

local total_before_cleanup=#sent
-- Losing activity ownership, transfer, or disconnect also invalidates the
-- token before a subsequently unrelated win.
local Enc=require(prefix.."ezencounters/main")
local scope=Policy.scope(policy,{lobby_id=lobby.id,activity="tournament"})
scope.prepare({"A"});Enc.handle_player_transfer("A");result("A",1);assert(#sent==total_before_cleanup)
scope.prepare({"A"});Enc.handle_player_disconnect("A");result("A",1);assert(#sent==total_before_cleanup)
scope.prepare({"A"});assert(L.finish(lobby.id,"test_finished"));result("A",1);assert(#sent==total_before_cleanup)
scope.clear()
print("PASS: failed dispatch, PvE/PvP timeout, missing results, transfer, disconnect, stale ownership")
print("PASS: real reward packets and currency persistence without double-credit")
