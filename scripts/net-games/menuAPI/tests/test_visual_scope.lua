-- Run from server root with Lua. No ONB runtime or assets required.
local Scope=require("scripts/net-games/visual_scope")
local active=true
local s=Scope.new(function() return active end)
local events={}
local function record(value) events[#events+1]=value end
local old=s:guard(record,"icon")
local fresh=s:guard(record,"icon")
assert(not old("old") and fresh("fresh") and not fresh("twice"))
local suspended=s:guard(record)
active=false
assert(not suspended("blocked"))
active=true
assert(not suspended("replayed"))
local expired=s:guard(record)
s:defer(function(reason) record(reason) end)
s:defer(function() assert(not s:dispose());record("nested") end)
s:own({close=function() record("closed") end})
assert(s:dispose("done") and not s:dispose() and not expired("late"))
assert(table.concat(events,",")=="fresh,closed,nested,done")
assert(not s:defer(function() end))
print("PASS: exact resource lifetime, one-shot jobs, replacement, suspension and reverse cleanup")

local private,bots,timers={},{},{}
local serial=0
local fail=true
package.loaded["scripts/net-games/main"]={
    add_map_element=function(name,pid,tex,anim,state,x,y,z,exclude)
        assert(exclude)
        private[pid..name]={x=x,y=y,z=z}
        if fail and name=="points_2" then error("simulated partial draw") end
    end,
    remove_map_element=function(name,pid) private[pid..name]=nil end,
    move_map_element=function(name,pid,x,y,z) private[pid..name]={x=x,y=y,z=z} end,
}
Net={
    create_bot=function(opts) serial=serial+1;bots[serial]=opts;return serial end,
    animate_bot=function() end,
    remove_bot=function(id) assert(bots[id]);bots[id]=nil end,
    exclude_actor_for_player=function() end,
    is_player=function() return true end,
    get_player_area=function() return "arena" end,
}
Async={sleep=function() return {and_then=function(fn) timers[#timers+1]=fn end} end}
local Numbers=require("scripts/net-games/world_numbers")
local labels=Numbers.new("arena",{viewers={a=true,b=true},cell_width=10,offset=5,lift=2})
local assets={["1"]={texture="digit",animation="anim",state="1"}}
local pos={x=5.5,y=3.5,z=2}
assert(not labels:draw_private("a","points",11,pos,assets) and not next(private))
fail=false
assert(labels:draw_private("a","points",11,pos,assets))
assert(not labels:draw_private("c","points",11,pos,assets))
local left,right=private.apoints_1,private.apoints_2
assert(left.z==4 and left.x+left.y==right.x+right.y)
assert(((right.x-right.y)-(left.x-left.y))*32==10)
local stale=labels:suppress("a",function() error("stale restore") end)
labels:forget("a")
local resumed=0
local release=labels:suppress("a",function() resumed=resumed+1 end)
stale(true);assert(labels.suppressed.a and not next(private))
release(true);release(true);assert(resumed==1)
assert(labels:flash("score",11,pos,assets,.8))
assert(labels:flash("score",1,pos,assets,.8))
timers[1]();assert(bots[3] and not bots[1] and not bots[2])
assert(not labels:flash("score",1/0,pos,assets,.8) and bots[3])
labels:dispose();timers[2]();labels:dispose()
assert(not next(bots) and not next(private))
assert(not labels:flash("score",1,pos,assets,.8))
local other=Numbers.new("arena")
Async.sleep=function() error("timer unavailable") end
assert(not other:flash("score",11,pos,assets,.1) and not next(bots))
print("PASS: private digit rollback, custom spacing, viewer rejoin, re-hit, timer failure and teardown")
