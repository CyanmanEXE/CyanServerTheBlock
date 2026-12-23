-- Real manager, EzLobby, core, state and flow. Mock only runtime/UI.
local started, choices, check_rows, observe_memory
local textbox_calls=0
local P=require("scripts/activityAPI/party")
local area={A="hub",B="hub",C="hub",D="hub"}
local live={A=true,B=true,C=true,D=true}
local board={id=1,type="Tournament Board",custom_properties={
    ["Board Type"]="hosted",["Tournament Best Of"]=3,["Tournament Force PVP HP"]=false,
    ["Tournament Battle Timeout Seconds"]=600
}}
local board2={id=2,type="Tournament Board",custom_properties={["Board Type"]="scheduled",["Tournament Best Of"]=5}}
Net={
    provide_asset_for_player=function(pid,path,hint) assert(type(pid)=="string" and type(path)=="string" and #hint==2 and hint[1]==3 and hint[2]==2) end,
    is_player=function(pid) return live[pid]==true end,
    get_player_area=function(pid) return area[pid] end,
    get_player_name=function(pid) return pid end,
    get_player_secret=function(pid) return "secret-"..pid end,
    get_player_mugshot=function() return {} end,
    list_areas=function() return {"hub"} end,
    list_objects=function() return {1,2} end,
    get_object_by_id=function(_,id) return id==1 and board or board2 end,
    message_player=function() textbox_calls=textbox_calls+1; error("Tournament must never open an engine textbox") end,
    on=function() end
}
Async={
    promisify=function(co) local ok,v,w=coroutine.resume(co); assert(ok,v); return {mock_promise=true,v=v,w=w} end,
    await=function(v) if type(v)=="table" and v.mock_promise then return v.v,v.w end; return v end, sleep=function() end
}
require("scripts/activityAPI/authority").map.get_for_player = ({get_for_player=function() end}).get_for_player
package.loaded["scripts/player-interface/main"]={}
package.loaded["scripts/net-game-tourney/tournament-ui"]={}
package.loaded["scripts/net-game-tourney/ui-pos"]={
    get_mugshot_positions=function() local a={} for i=1,8 do a[i]={x=i,y=1} end return a end
}
local function find(rows,id)
    for _,r in ipairs(rows) do if r.id==id then return r end end
end
package.loaded["scripts/net-game-tourney/board-menu"]={
    select=function(pid,build,valid,on_action,opts)
        if observe_memory then observe_memory(build(),opts) end
        while valid() do
        local rows=build()
        if check_rows then check_rows(pid,rows) end
        local chosen=table.remove(choices,1)
        if type(chosen)=="function" then return chosen(pid,rows,valid,opts) end
        if type(chosen)=="table" then
            local row=assert(find(rows,chosen.id),"Missing adjustable row: "..chosen.id)
            assert(row.adjust and row.selectable~=false and opts and opts.on_horizontal)
            for _=1,chosen.count or 1 do opts.on_horizontal(row,chosen.delta) end
        else
        if not chosen then return nil end
        local row=assert(find(rows,chosen),"Missing menu action: "..chosen)
        assert(row.selectable~=false and row.enabled~=false,"Disabled action: "..chosen)
        if not on_action or not on_action(row,{mock=true}) then return chosen end
        end
        end
    end
}
local L=require("scripts/activityAPI/lobby")
local Manager=require("scripts/net-game-tourney/tournament-manager")
local State=require("scripts/net-game-tourney/tournament-state")
local Core=require("scripts/net-game-tourney/tournament-core")
local NPCs=require("scripts/net-game-tourney/tournament-npcs")
local Rules=require("scripts/net-game-tourney/match-rules")
local Flow=require("scripts/net-game-tourney/tournament-flow")
Flow.run_tournament=function(id) started=id end
Manager.init()
local function interact(pid,...)
    choices={...}
    Manager.handle_board_interaction(pid,board,"hub")
    assert(#choices==0,"Unconsumed menu actions: "..#choices)
end
local function queue() return Manager.get_queue("hub",1) end
local function lobby() return queue().lobby end
local function config() return queue().effective_settings end
local function set(pid,key,value,id) return Manager.set_host_setting("hub",id or 1,pid,key,value) end

assert(config().best_of==3 and config().force_pvp_hp==false)
local previous=assert(P.create("A",{activity="nebulous-liberations",mission_area_id="mission_a"}))
interact("A","register"); assert(not P.get(previous.id) and not P.get_for_player("A"))
local lib=assert(P.create("C",{activity="nebulous-liberations",mission_area_id="mission_a"}))
interact("B","register"); interact("C","next"); assert(not P.get(lib.id))
assert(lobby().host_id=="A" and #lobby().player_ids==2 and #lobby().spectator_ids==1)
-- Board action routes to the same shared UI and exact waiting reservation.
-- Only that UI is mocked here; real rendering/confirmation is covered by
-- test_slice_fit.lua. The board must not open native textboxes.
local PartyMenu=require("scripts/ezlibs-scripts/ezparty-menu")
local original_kick_menu=PartyMenu.kick_menu
local kick_target="B"
PartyMenu.kick_menu=function(pid,opts)
    assert(pid=="A" and opts.kind=="lobby" and opts.id==lobby().id and opts.valid())
    assert(L.kick(opts.id,pid,kick_target,{member_token=lobby().member_tokens[kick_target]}))
    return {player_id=kick_target}
end
check_rows=function(pid,rows)
    if rows.title:match("Tournament lobby") then
        local first=assert(find(rows,"member:A"))
        assert(first.text=="A" and first.tint.g==112 and first.roster_columns==2)
        if pid=="A" then assert(find(rows,"kick_member"))
        else assert(not find(rows,"kick_member")) end
    end
end
interact("B","cancel")
interact("C","cancel")
interact("A","kick_member","cancel")
assert(not L.get_for_player("B") and #lobby().player_ids==1)
interact("B","register","cancel")
kick_target="C"
interact("A","kick_member","cancel")
assert(not L.get_for_player("C") and #lobby().spectator_ids==0)
interact("C","next","cancel")
PartyMenu.kick_menu=original_kick_menu
check_rows=nil
print("PASS: hosted tournament kick action, role colors, participant and spectator release")
assert(not set("B","best_of",5)); assert(not set("C","best_of",5))
assert(not set("A","best_of",4)); assert(not set("A","best_of",0)); assert(not set("A","best_of",2.5))
assert(not set("A","winner_money_reward",1000000))
assert(not set("A","theme","unknown"))
assert(not set("A","best_of",5,2))
local other=assert(L.create("footbomb")); assert(not L.join(other.id,"A",{switch_activity=false}))
interact("A","settings",
    {id="best_of",delta=1},{id="pvp_hp",delta=1,count=15},
    {id="battle_timeout_seconds",delta=-1},"cancel",
    "visuals",{id="theme",delta=1},{id="title_banner_key",delta=1,count=2},"cancel","cancel")
assert(config().best_of==5 and config().force_pvp_hp==true and config().pvp_hp==1500 and config().battle_timeout_seconds==300)
assert(config().theme=="blue_bn4" and config().title_banner_key=="eagle")
-- A rescan must not overwrite the active lobby overrides.
Manager.scan_tournament_boards()
assert(config().best_of==5 and queue().best_of==3)
check_rows=function(_,rows)
    if rows.title=="Tournament rules" then
        local r=assert(find(rows,"best_of")); assert(r.right=="5" and r.selectable==false)
        assert(not find(rows,"reset"))
    elseif rows.title:match("Tournament lobby") then
        assert(find(rows,"settings").right=="BO5")
        assert(find(rows,"settings").text=="View Rules")
        assert(not find(rows,"start"))
    end
end
interact("B","settings","cancel","cancel"); interact("C","settings","cancel","cancel")
check_rows=nil
assert(set("A","force_pvp_hp",false)); assert(config().force_pvp_hp==false)
assert(set("A","force_pvp_hp",nil)); assert(config().force_pvp_hp==false)
-- The host can switch formats and edit the series without closing settings.
interact("A","settings",{id="best_of",delta=-1,count=2},"cancel","cancel")
assert(config().best_of==1 and config().match_format=="best_of")
interact("A","settings",{id="best_of",delta=1,count=2},"cancel","cancel")
assert(config().best_of==5)
interact("A","settings",{id="match_format",delta=1},{id="first_to",delta=1},"cancel","cancel")
assert(config().match_format=="first_to" and config().first_to==4 and config().best_of==7)
interact("A","settings",{id="match_format",delta=-1},"cancel","cancel")
assert(config().match_format=="best_of" and config().best_of==5)
-- Simulate host transfer while a settings menu is open. Even a stale
-- horizontal callback cannot mutate another host's lobby.
interact("A","settings",function(_,rows,valid,opts)
    assert(L.set_host(lobby().id,"A","B")); assert(not valid())
    opts.on_horizontal(assert(find(rows,"best_of")),1)
end,"cancel")
assert(config().best_of==5 and lobby().host_id=="B")
assert(not set("A","best_of",9))
local switched=assert(P.create("A",{activity="nebulous-liberations",mission_area_id="mission_b"}))
assert(not L.get_for_player("A") and P.get(switched.id))
assert(lobby().host_id=="B" and config().best_of==5)
interact("B","visuals","theme","cancel","cancel")
assert(config().theme=="red_orange_bn4" and config().best_of==5)
interact("B","settings","reset","cancel","cancel")
assert(config().best_of==3 and config().theme=="red_orange_bn4")
assert(set("B","best_of",5)); assert(set("B","pvp_hp",1700))
assert(not set("B","pvp_hp",1750)); assert(not set("B","pvp_hp",3100))
assert(set("B","match_format","single") and config().best_of==1)
assert(set("B","first_to",4) and config().best_of==7 and config().match_format=="first_to")
assert(set("B","match_format","best_of") and config().best_of==5)
local ids=NPCs.get_all_ids()
assert(not set("A","allowed_npc_ids",{}))
assert(not set("B","allowed_npc_ids",{ids[1],ids[1]}))
assert(not set("B","allowed_npc_ids",{"unknown"}))
interact("B","settings","allowed_npc_ids","npc_none","npc:"..ids[1],"npc:"..ids[2],"npc:"..ids[3],"npc:"..ids[4],"npc:"..ids[5],"npc:"..ids[6],"cancel","cancel","cancel")
assert(#config().allowed_npc_ids==6)
interact("B","start",function(_,rows)
    local found=false
    for _,r in ipairs(rows) do if r.text=="Need 1 more NPC." then found=true; assert(r.selectable==false) end end
    assert(found,"Missing menu error row")
    return "cancel"
end)
assert(not started and lobby().state=="open")
interact("B","settings","allowed_npc_ids","npc:"..ids[7],"cancel","cancel","cancel")
assert(#config().allowed_npc_ids==7)
assert(set("B","theme","blue_bn4")); assert(set("B","battle_timeout_seconds",300))
assert(not set("A","grid_key","pink_bn4")); assert(not set("B","grid_key","invalid"))
assert(set("B","grid_key","pink_bn4")); assert(set("B","bracket_color","#292929"))
assert(set("B","progress_color","5299F0"))
assert(config().outline_color==nil)
assert(not set("A","outline_color","#FFFFFF")); assert(not set("B","outline_color","#390094"))
assert(not set("B","outline_color","linked"))
local HostSettings=require("scripts/net-game-tourney/host-settings")
local constants=require("scripts/net-game-tourney/tournament-constants")
assert(HostSettings.field("outline_color")==nil and not HostSettings.validate("outline_color",nil))
assert(HostSettings.label("bracket_color",constants.default_bracket_color)=="Deep Purple")
assert(HostSettings.label("bracket_color","#292929")=="Charcoal")
assert(HostSettings.label("bracket_color","390094")=="Deep Purple")
assert(HostSettings.label("bracket_color","#123ABC")=="Custom")
assert(HostSettings.label("progress_color","#5299F0")=="Blue")
local default_config=HostSettings.resolve({board_type="hosted",outline_color="#FFFFFF"},{outline_color="#FF0000"})
assert(default_config.outline_color==nil)
local row=find(HostSettings.rows(config(),true,"visual"),"bracket_color")
assert(row.value=="Charcoal" and row.right_tint.r==41)
assert(not find(HostSettings.rows(config(),true,"visual"),"outline_color"))
assert(HostSettings.step(config(),"bracket_color",1))
print("PASS: named color presets, custom color label, removed outline control and stale override ignored")
-- Visual reset must not reset battle settings.
interact("B","visuals","reset","cancel","cancel")
assert(config().best_of==5 and config().pvp_hp==1700 and config().outline_color==nil)
assert(set("B","grid_key","pink_bn4")); assert(set("B","theme","blue_bn4"))
assert(set("B","bracket_color","#292929")); assert(set("B","progress_color","#5299F0"))
assert(not set("B","outline_color","390094"))
assert(set("B","topper_style","bn45")); assert(set("B","frame_style","simple")); assert(set("B","overlay_style","mask"))
assert(set("B","title_banner_key","custom"))
assert(not set("B","title",string.rep("X",31))); assert(not set("B","banner_color","nope"))
local prompt_values={"Custom Cup","43AAEF","nope",false}
Async.prompt_player=function(pid,limit,default)
    assert(pid=="B" and (limit==30 or limit==7) and type(default)=="string")
    local v=table.remove(prompt_values,1)
    return v or nil
end
local board_memory,settings_memory,settings_opens,board_opens=nil,nil,0,0
observe_memory=function(rows,opts)
    assert(opts and type(opts.selection_memory)=="table")
    if rows.title:match("^Tournament lobby") then
        board_memory=board_memory or opts.selection_memory
        assert(board_memory==opts.selection_memory)
        board_opens=board_opens+1
    else
        settings_memory=settings_memory or opts.selection_memory
        assert(settings_memory==opts.selection_memory and settings_memory~=board_memory)
        settings_opens=settings_opens+1
        if settings_opens==4 then assert(rows.title=="Invalid RGB color") end
    end
end
interact("B","visuals","title","banner_color","banner_color","title","cancel","cancel")
observe_memory=nil
assert(settings_opens==5 and board_opens==2)

assert(config().title=="Custom Cup" and config().banner_color=="#43AAEF")
assert(config().grid_key=="pink_bn4" and config().theme=="blue_bn4")
assert(#prompt_values==0)
print("PASS: host-only visual settings, custom title and hex prompt, canceled edit and independent grid")
interact("B","start"); assert(started)
local t=assert(State.get_tournament(started)); assert(#t.participants==8 and t.spectators.C)
assert(t.config.best_of==5 and t.config.force_pvp_hp==true and t.config.pvp_hp==1700 and t.config.theme=="blue_bn4" and t.config.battle_timeout_seconds==300)
assert(t.config.title=="Custom Cup" and t.config.banner_color=="#43AAEF" and t.config.grid_key=="pink_bn4")
assert(t.config.bracket_color=="#292929" and t.config.progress_color=="#5299F0" and t.config.outline_color==nil)
assert(t.config.topper_style=="bn45" and t.config.frame_style=="simple" and t.config.overlay_style=="mask")
assert(lobby().state=="active" and not set("B","best_of",9))
local eligible={}; for i=1,7 do eligible[ids[i]]=true end
for _,p in ipairs(t.participants) do if p.type=="npc" then assert(eligible[p.id]); eligible[p.id]=nil end end
assert(next(eligible)==nil)
assert(Rules.odd_best_of(4)==3 and Rules.odd_best_of(2)==1 and Rules.cleanup_age(t.config)==5100)
t.created_time=os.time()-1900
State.cleanup_orphaned_tournaments(); assert(State.get_tournament(started)==t)
interact("D","spectate"); assert(t.spectators.D)
assert(not L.join(other.id,"D"))
-- Every round receives the configured best-of. Exercise the real NPC battle loop
-- with deterministic results, including a deciding fifth battle.
local match
for _,m in ipairs(t.matches.round1) do if m.player1.type=="npc" and m.player2.type=="npc" then match=m; break end end
assert(match)
local mi
for i,m in ipairs(t.matches.round1) do if m==match then mi=i end end
local old=Core.get_npc_battle_result
Core.get_npc_battle_result=function(_,_,_,p1,p2,n)
    assert(n<=5)
    if n%2==1 then return {winner_id=p1,loser_id=p2} end
    return {winner_id=p2,loser_id=p1}
end
Flow.resolve_npc_battle(started,1,mi,match)
assert(match.completed and match.winner==match.player1 and #match.battles==5)
Core.get_npc_battle_result=old
-- Exercise the real player-vs-NPC flow with alternating mock battle results.
local player_match,player_index
for i,m in ipairs(t.matches.round1) do
    if m.player1.type=="player" or m.player2.type=="player" then player_match=m; player_index=i; break end
end
assert(player_match)
local encounters=0
local pve_hp,pve_max=650,800
Net.get_player_health=function() return pve_hp end
Net.get_player_max_health=function() return pve_max end
Net.set_player_health=function(_,n) pve_hp=n end
Net.set_player_max_health=function(_,n) pve_max=n end
Async.initiate_encounter=function(pid,npc_id)
    assert(pid=="B" and type(npc_id)=="string")
    assert(pve_hp==1700 and pve_max==1700,"PvE HP override missing")
    encounters=encounters+1
    pve_hp=0 -- simulate damage in both wins and losses
    local result={reason=encounters%2==1 and 1 or 2}
    return {and_then=function(callback) callback(result) end}
end
Flow.start_player_battle(started,1,player_index,player_match)
assert(encounters==5 and player_match.completed and player_match.winner.id=="B")
assert(pve_hp==650 and pve_max==800,"PvE HP not restored after series")
for i,m in ipairs(t.matches.round1) do
    assert(m.best_of==5)
    if not m.completed then
        assert(not State.record_battle(started,1,i,m.player1.id,m.player1.id,1))
        for n=1,4 do assert(State.record_battle(started,1,i,m.player1.id,m.player2.id,n)) end
        assert(m.completed and #m.battles==4)
    end
end
t.current_round=1
assert(State.advance_round(started))
for i,m in ipairs(t.matches.round2) do
    assert(m.best_of==5)
    for n=1,4 do assert(State.record_battle(started,2,i,m.player1.id,m.player2.id,n)) end
end
assert(State.advance_round(started) and t.matches.round3[1].best_of==5)
t.config.on_complete(started,nil,nil)
assert(lobby().state=="open" and #lobby().player_ids==0 and not L.get_for_player("B") and not L.get_for_player("C"))
State.delete_tournament(started)
assert(config().best_of==3 and #config().allowed_npc_ids==#ids)
assert(L.join(other.id,"B")); L.finish(other.id)
interact("B","register"); assert(set("B","best_of",9)); interact("B","withdraw")
assert(config().best_of==3)
interact("A","register"); assert(config().best_of==3)
print("PASS: hosted board settings, read-only rules, rescan, permissions, host migration, launch snapshot, odd-series decider, NPC whitelist, adjustable HP, format and cleanup budget, round propagation and reset")
-- A second tournament uses the real PvP execution path. Pair the two mock
-- human participants explicitly so the randomized bracket cannot hide this test.
interact("B","register")
assert(set("A","match_format","single"))
assert(set("A","pvp_hp",2300))
interact("A","start")
local second=assert(State.get_tournament(started))
local p1,p2
for _,p in ipairs(second.participants) do
    if p.id=="A" then p1=p elseif p.id=="B" then p2=p end
end
assert(p1 and p2)
local pm=second.matches.round1[1]
pm.player1,pm.player2=p1,p2
assert(pm.best_of==1 and pm.match_format=="single")
local hp,maxhp={A=350,B=650},{A=500,B=800}
Net.get_player_health=function(pid)return hp[pid]end
Net.get_player_max_health=function(pid)return maxhp[pid]end
Net.set_player_health=function(pid,n)hp[pid]=n end
Net.set_player_max_health=function(pid,n)maxhp[pid]=n end
local fights=0
Async.initiate_pvp=function(a,b)
    fights=fights+1
    assert(hp[a]==2300 and hp[b]==2300 and maxhp[a]==2300 and maxhp[b]==2300)
    return {and_then=function(fn)fn({health=1})end}
end
Flow.start_player_battle(started,1,1,pm)
assert(pm.completed and fights==1)
assert(hp.A==350 and hp.B==650 and maxhp.A==500 and maxhp.B==800)
-- Fixed-count best-of and conventional first-to are distinct.
local sample={best_of=5,match_format="best_of",wins={p1=3,p2=0}}
assert(not Rules.winning_side(sample))
sample.wins.p1=4; assert(Rules.winning_side(sample)==1)
sample.wins={p1=2,p2=2}; assert(not Rules.winning_side(sample))
sample.wins.p2=3; assert(Rules.winning_side(sample)==2)
sample.match_format="first_to"; sample.wins={p1=3,p2=0}; assert(Rules.winning_side(sample)==1)
print("PASS: one-battle PvP, selected HP applied/restored, fixed initial count vs first-to")
-- Each battle gets a fresh timeout. Five delayed results take ten seconds
-- total even though the test's per-battle limit is two seconds.
local series=second.matches.round1[2]
series.player1,series.player2=p1,p2
series.match_format,series.best_of="best_of",5
second.config.battle_timeout_seconds=2
local callbacks,elapsed,series_fights,total_wait=nil,0,0,0
Async.initiate_pvp=function()
    series_fights=series_fights+1
    callbacks={}; elapsed=0
    return {and_then=function(fn)callbacks[#callbacks+1]=fn end}
end
Async.sleep=function(seconds)
    if callbacks then
        elapsed=elapsed+seconds; total_wait=total_wait+seconds
        if elapsed>=2 then
            local cbs=callbacks; callbacks=nil
            for _,fn in ipairs(cbs) do fn({health=series_fights%2==1 and 1 or 0}) end
        end
    end
end
Flow.start_player_battle(started,1,2,series)
assert(series.completed and series.winner.id=="A" and series_fights==5 and total_wait==10)
assert(hp.A==350 and hp.B==650 and maxhp.A==500 and maxhp.B==800)
print("PASS: timeout restarts per battle across a five-battle series")


-- Current HP remains unforced in PvE, with normal encounter damage retained.
local npc
for _,p in ipairs(second.participants) do if p.type=="npc" then npc=p;break end end
local current=second.matches.round1[3]
current.player1,current.player2=p1,npc
second.config.force_pvp_hp=false
Async.initiate_encounter=function(pid)
    assert(pid=="A" and hp.A==350 and maxhp.A==500)
    hp.A=275
    return {and_then=function(cb)cb({reason=1})end}
end
Flow.start_player_battle(started,1,3,current)
assert(current.completed and hp.A==275 and maxhp.A==500)
-- A failed initiation must not leave the temporary HP applied.
local failed=second.matches.round1[4]
failed.player1,failed.player2=p1,npc
second.config.force_pvp_hp=true
Async.initiate_encounter=function() assert(hp.A==2300 and maxhp.A==2300);error("mock initiation failure") end
Flow.start_player_battle(started,1,4,failed)
assert(failed.completed and failed.winner.id==npc.id and hp.A==275 and maxhp.A==500)
-- On timeout keep the override until the actual pending encounter finishes.
local pending={player1=p1,player2=npc,best_of=1,match_format="single",battles={},wins={p1=0,p2=0}}
second.matches.round2[1]=pending
local finish_callbacks={}
Async.initiate_encounter=function()
    assert(hp.A==2300 and maxhp.A==2300)
    return {and_then=function(cb)finish_callbacks[#finish_callbacks+1]=cb end}
end
Async.sleep=function()end
Flow.start_player_battle(started,2,1,pending)
assert(pending.completed and pending.winner.id==npc.id and hp.A==2300)
for _,cb in ipairs(finish_callbacks) do cb({reason=2}) end
assert(hp.A==275 and maxhp.A==500)
print("PASS: PvE HP override each fight, restoration on loss/failed launch/late completion, Current HP preserved")

assert(textbox_calls==0,"Tournament opened a native textbox")

-- Regression: stale bracket copies must never dispatch into a newer game.
local previous_lobby=second.config.lobby_id
assert(L.finish(previous_lobby,"test_stale_snapshot"))
local fb=assert(L.create("footbomb",{require_ready=false}))
assert(L.join(fb.id,"A"));assert(L.begin(fb.id,"A"));assert(L.commit(fb.id,"field"))
local dispatches=0
Async.initiate_encounter=function() dispatches=dispatches+1;error("Stale PvE dispatched") end
Async.initiate_pvp=function() dispatches=dispatches+1;error("Stale PvP dispatched") end
local stale={player1=p1,player2=npc,best_of=1,match_format="single",battles={},wins={p1=0,p2=0}}
second.matches.round2[2]=stale
Flow.start_player_battle(started,2,2,stale)
assert(dispatches==0 and stale.completed and stale.winner.id==npc.id)
stale={player1=p1,player2=p2,best_of=1,match_format="single",battles={},wins={p1=0,p2=0}}
second.matches.round2[2]=stale
Flow.start_player_battle(started,2,2,stale)
assert(dispatches==0 and L.get_for_player("A").id==fb.id)
print("PASS: stale tournament PvP and PvE cannot start during FootBomb")

-- Old bracket metadata is no longer a membership index. B can join a newer
-- tournament while the old game record still exists.
assert(not State.get_player_tournament("A") and not State.get_player_tournament("B"))
local next_lobby=assert(L.open("tournament",{"B"},{min_players=1,max_players=8,allow_spectators=true,require_ready=false}))
assert(L.spectate(next_lobby.id,"D"))
assert(L.begin(next_lobby.id,"B"))
local new_id,new_game=State.create_tournament({lobby_id=next_lobby.id})
assert(State.add_participant(new_id,{id="B",type="player"}))
assert(State.add_spectator(new_id,"D","D"))
assert(L.commit(next_lobby.id,new_id))
assert(State.get_player_tournament("B")==new_id)
-- Deleting the historical game must not clear the membership of a newer one.
State.delete_tournament(started)
assert(State.get_player_tournament("B")==new_id)
-- Lobby disconnect can precede Manager disconnect; events update game data
-- while keeping the bracket entry for positioning and forfeit resolution.
L.handle_disconnect("B")
Manager.handle_player_disconnect("B")
assert(not State.get_player_tournament("B"))
assert(#new_game.participants==1 and new_game.participants[1].disconnected and new_game.participants[1].wants_updates==false)
Manager.handle_player_disconnect("D")
L.handle_disconnect("D")
assert(not new_game.spectators.D and not L.get_for_player("D"))
print("PASS: single tournament membership authority, historical bracket isolation, disconnect ordering")
