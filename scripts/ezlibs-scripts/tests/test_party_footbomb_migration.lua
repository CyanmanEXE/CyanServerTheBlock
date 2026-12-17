-- Actual FootBomb matchmaking entry logic; stub field construction, visuals and engine.
local areas={A="hub",B="hub",C="hub",D="hub"}
Net={is_player=function(pid) return areas[pid]~=nil end,
    get_player_area=function(pid) return areas[pid] end,
    get_player_secret=function(pid) return "s-"..pid end,
    list_areas=function() return {"hub","template"} end,
    list_objects=function() return {} end,
    clone_area=function() return true end,remove_area=function() return true end,
    message_player=function() end,on=function() end}
Async={promisify=function(co) local ok,err=coroutine.resume(co); assert(ok,err) end,
    await=function(v) return v end,sleep=function() end}
local logger={info=function() end}; logger.register_subsystem=function() return logger end
package.preload["scripts/logger/logger"]=function() return {register=function() return logger end} end
for _,name in ipairs({"scripts/player-interface/main","scripts/net-games/main","scripts/net-games/ui-safe",
    "scripts/ezlibs-scripts/ezexplosions","scripts/displayer/text-layout","scripts/boom/main",
    "scripts/ezlibs-scripts/ezbus","scripts/world-attachment","scripts/ezlibs-custom/footbomb/sfx_driver"}) do
    package.preload[name]=function() return {} end
end
package.preload["scripts/ezlibs-scripts/object_registry"]=function() return {register_handler=function() end} end
package.preload["scripts/displayer/displayer"]=function() return {Builder={sliceStyle9=function() return {} end}} end
local mode,join=1,0
package.preload["scripts/ezlibs-custom/footbomb/referee_menu"]=function()
    return {select_mode=function() return mode end,select_join=function() return join end,
        select_waiting=function() return 0 end,configure=function() return {points_to_win=5,grace_enabled=true} end}
end
local L=require("scripts/ezlibs-scripts/ezlobby")
local M=require("scripts/ezlibs-scripts/ezmapinstance")
local FootBomb=require("scripts/ezlibs-custom/footbomb/main")
local State=require("scripts/ezlibs-custom/footbomb/state")
local function up(fn,key,new)
    for i=1,100 do local k,v=debug.getupvalue(fn,i); if not k then break end
        if k==key then if new then debug.setupvalue(fn,i,new) end; return v end
    end
    error("Missing upvalue: "..key)
end
local interaction=up(FootBomb.handle_actor_interaction,"begin_interaction")
up(interaction,"await_player_message",function() end)
up(interaction,"get_area_role",function() return "other" end)
local join_waiting=up(interaction,"join_waiting_match")
local roster
up(join_waiting,"launch_match",function(r) roster=r; L.commit(r.id,"field"); return true end)
State.npc_refs.hub={ref1={object={id=1,custom_properties={}},npc={}},ref2={object={id=2,custom_properties={}},npc={}}}
FootBomb.handle_actor_interaction("A","ref1",0)
FootBomb.handle_actor_interaction("C","ref2",0)
assert(L.find("footbomb","3:hub:1").host_id=="A")
assert(L.find("footbomb","3:hub:2").host_id=="C")
FootBomb.handle_actor_interaction("B","ref1",0)
assert(roster.host_id=="A" and #roster.player_ids==2 and roster.player_ids[2]=="B")
assert(not L.find("footbomb","3:hub:1"),"new match can wait at the same referee")
FootBomb.handle_actor_interaction("C","ref2",0)
assert(not L.find("footbomb","3:hub:2"),"host cancels existing reservation")
L.finish(roster.id)
-- Verify FootBomb event fan-out does not unregister another activity's players.
local other=assert(M.create("template","other",{player_ids={"D"},metadata={game="nebulous-liberations"}}))
FootBomb.handle_player_transfer("D")
assert(M.get_for_player("D")==other)
FootBomb.handle_player_disconnect("D")
assert(M.get_for_player("D")==other)
M.remove(other.id)
print("PASS: actual FootBomb referee flow, concurrent per-referee lobbies, guest join, host cancel and scoped ownership")
