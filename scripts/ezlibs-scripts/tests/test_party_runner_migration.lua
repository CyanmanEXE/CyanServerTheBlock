-- Actual Runner public enter/stop lifecycle; stub engine-heavy floor setup.
Net={is_player=function() return true end,get_player_area=function() return "hub" end,
    get_player_secret=function(pid) return pid end,on=function() end}
Async={promisify=function(co) local ok,a,b=coroutine.resume(co); assert(ok,a); return a,b end,
    await=function(a) return a end}
async=function(fn) return fn() end; await=function(v) return v end
local logger={info_data=function() end,forceFlush=function() end}
logger.register_subsystem=function() return logger end
package.preload["scripts/logger/logger"]=function() return {register=function() return logger end} end
for _,name in ipairs({"scripts/player-interface/main","scripts/ezlibs-scripts/ezmemory",
    "scripts/ezlibs-scripts/eznpcs/eznpcs","scripts/avatar_registry/main","scripts/net-games/main",
    "scripts/displayer/text-layout","scripts/ezlibs-scripts/ezbus"}) do
    package.preload[name]=function() return {} end
end
package.preload["scripts/ezlibs-scripts/eztriggers/ezbottriggers"]=function() return {radius_triggers={},rectangle_triggers={}} end
local L=require("scripts/ezlibs-scripts/ezlobby")
local P=require("scripts/ezlibs-scripts/ezparty")
local R=require("scripts/ezlibs-custom/endless-runner/endless-runner")
local function up(fn,key,new)
    for i=1,100 do local k,v=debug.getupvalue(fn,i); if not k then break end
        if k==key then if new then debug.setupvalue(fn,i,new) end; return v end
    end
    error("Missing upvalue: "..key)
end
local runners=up(R.enter,"active_runners")
local other=assert(L.create("footbomb")); assert(L.join(other.id,"P"))
assert(not R.enter("P","template",{switch_activity=false}))
assert(L.get_for_player("P").id==other.id)
L.finish(other.id)
up(R.enter,"do_enter",function(pid,base,options,roster)
    assert(L.get_for_player(pid).id==roster.id)
    return false,"injected preparation failure"
end)
assert(not R.enter("P","template")); assert(not L.get_for_player("P"))
up(R.enter,"do_enter",function(pid,base,options,roster)
    local runner={player_id=pid,lobby_id=roster.id,instance_id="mockfloor",party_id=roster.party_id,
        triggers={},current_floor_index=1,hp=100,max_hp=100}
    runners[pid]=runner
    return true,runner
end)
local old=assert(P.create("P",{activity="tournament"}))
local ok,runner=R.enter("P","template")
assert(ok and L.get_for_player("P").state=="active")
assert(not P.get(old.id) and not runner.party_id)
assert(not R.enter("P","template"))
assert(R.stop("P",{reason="test"}))
assert(not L.get_for_player("P"))
print("PASS: actual Runner entry wrapper, cross-game rejection, setup rollback, successful reservation and stop release")
