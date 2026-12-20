-- Shared admission, dispatch and map authority against mocked engine APIs.
local live={A=true,B=true,C=true,D=true,E=true,F=true,G=true}
local busy,areas,calls,cloned={},{},0,{}
for pid in pairs(live) do areas[pid]="hub" end
Net={
    provide_asset_for_player=function(pid,path,hint) assert(type(pid)=="string" and type(path)=="string" and #hint==2 and hint[1]==3 and hint[2]==2) end,
    is_player=function(pid)return live[pid] end,
    get_player_area=function(pid)return areas[pid] end,
    get_player_secret=function(pid)return pid end,
    is_player_battling=function(pid)return busy[pid]==true end,
    clone_area=function(_,id)cloned[id]=true;return true end,
    remove_area=function(id)cloned[id]=nil;return true end,
    list_areas=function()local t={"hub"};for id in pairs(cloned)do t[#t+1]=id end;return t end,
    transfer_player=function(pid,id)areas[pid]=id;return true end,
    on=function()end,
}
local L=require("scripts/activityAPI/lobby")
local P=require("scripts/activityAPI/party")
local Map=require("scripts/activityAPI/map")
local wait_hook
Async={
    promisify=function(co)local ok,a,b,c=coroutine.resume(co);assert(ok,a);return {a,b,c} end,
    await=function(v)return v end,
    sleep=function()if wait_hook then wait_hook() end end,
    initiate_encounter=function()calls=calls+1;return {battle=true} end,
    initiate_pvp=function()calls=calls+1;return {battle=true} end,
}
Net.initiate_encounter=function(pid)
    calls=calls+1
    -- An engine callback must not be able to enter another game or dispatch
    -- another battle until the original native invocation returns.
    assert(not L.start_solo("footbomb",pid))
    assert(not L.initiate_encounter(pid,"nested",nil,{native=true}))
end
Net.initiate_pvp=function()calls=calls+1 end
local old=assert(P.create("A",{activity="nebulous-liberations"}))
local previous=assert(L.open("tournament",{"A"},{persistent=true,require_ready=false}))
assert(not P.get(old.id))
local before=calls
assert(not L.initiate_encounter("A","normal"))
assert(calls==before)
local launch=assert(L.start_solo("footbomb","A"))
assert(not L.get_for_player("B"))
assert(#L.get(previous.id).player_ids==0)
assert(not L.initiate_encounter("A","game",nil,{session={activity="footbomb",lobby_id=launch.id}}))
assert(L.commit(launch.id))
local session={activity="footbomb",lobby_id=launch.id}
assert(not L.initiate_encounter("A","game",nil,{session={activity="footbomb"}}))
assert(not L.initiate_pvp("A","B",{session=session}))
assert(not L.initiate_pvp("A",nil,{session=session}))
assert(not L.initiate_pvp("A","A",{session=session}))
assert(not L.initiate_encounter("A","game",nil,{session={activity="tournament",lobby_id=launch.id}}))
assert(not L.initiate_encounter("A","game"))
local prepared=0
assert(not L.initiate_encounter("A","game",nil,{session={activity="footbomb",lobby_id="bad"},prepare=function()prepared=prepared+1 end}))
assert(prepared==0)
assert(L.initiate_encounter("A","game",nil,{session=session,prepare=function()prepared=prepared+1 end}))
assert(prepared==1 and calls==before+1)
assert(not L.initiate_encounter("A","game",nil,{session=session,prepare=function()L.finish(launch.id,"test");return true end}))
assert(calls==before+1)
assert(L.initiate_encounter("A","ordinary",nil,{native=true}))
assert(calls==before+2)
assert(L.start_solo("footbomb","A"),"dispatch lock not released")
-- Failed setup never creates an orphan lobby or steals another participant.
local original=assert(P.create("C",{activity="social"}))
assert(not L.start_solo("footbomb","C",{switch_activity=false}))
assert(P.get(original.id))
local linked=assert(L.start_solo("footbomb","C",{link_party=true,switch_activity=false}))
assert(linked.party_id==original.id and P.get(original.id))
L.finish(linked.id)
local group=assert(L.open("test",{"D","E"},{min_players=2,max_players=2},{ready=true}))
assert(L.begin(group.id,"D"))
L.handle_disconnect("E")
assert(not L.commit(group.id),"stale launch succeeded")
L.finish(group.id)
-- A physical instance cannot claim a waiting or unrelated player's seat.
local waiting=assert(L.open("runner",{"D"},{},{ready=true}))
assert(not Map.create("hub","wrong",{session_id=waiting.id,player_ids={"D"}}))
assert(L.begin(waiting.id,"D"))
local map=assert(Map.create("hub","floor",{session_id=waiting.id,player_ids={"D"}}))
assert(L.commit(waiting.id))
assert(not Map.create("hub","foreign",{player_ids={"D"}}))
assert(not Map.register_player(map.id,"E"))
assert(not Map.transfer_player(map.id,"E",0,0,0))
assert(L.can_start_battle("D",{activity="runner",lobby_id=waiting.id}))
assert(not L.can_start_battle("D"))
assert(Map.remove(map.id));assert(L.finish(waiting.id))
-- Wait checks the exact reservation after a yield, not only native battle state.
local tow=assert(L.start_solo("tournament","F"));assert(L.commit(tow.id))
local ctx={activity="tournament",lobby_id=tow.id}
busy.F=true
wait_hook=function()busy.F=false;L.finish(tow.id);assert(L.start_solo("footbomb","F")) end
assert(L.wait_for_battle({"F"},ctx,2)[1]==false)
wait_hook=nil
assert(not L.initiate_encounter("F","stale",nil,{session=ctx}))
-- A failed native call releases the short dispatch lock.
Net.initiate_encounter=function()error("injected native failure")end
assert(not L.initiate_encounter("G","fail",nil,{native=true}))
assert(L.is_available("G"))
print("PASS: authoritative solo entry, exact dispatch context, all-player PvP validation, async wait, synchronous reentry, linked party, map and launch binding, engine failure")
