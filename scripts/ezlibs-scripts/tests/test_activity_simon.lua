-- Real CyberSimon event handlers and shared services; mock rendering/engine.
local hooks,areas={},{P="hub",Q="hub"}
local calls=0
local function noop() end
Net=setmetatable({
 on=function(_,e,cb) hooks[e]=hooks[e] or {}; table.insert(hooks[e],cb) end,
 is_player=function(pid) return areas[pid]~=nil end,
 get_player_area=function(pid) return areas[pid] end,
 get_player_secret=function(pid) return pid end,
 list_areas=function() return {"hub"} end,
 list_objects=function() return {1} end,
 get_object_by_id=function() return {name="Test",type="Simon Says",x=1,y=1,z=0,custom_properties={}} end,
 get_player_position=function() return {x=2,y=2,z=0} end,
 get_player_direction=function() return "Down Right" end,
 initiate_encounter=function() calls=calls+1 end,
},{__index=function() return noop end})
Async={promisify=function(co) local ok,a=coroutine.resume(co);assert(ok,a);return a end,
 await=function(v)return v end,sleep=noop,question_player=function()return 1 end,message_player=noop}
local noop_table=setmetatable({},{__index=function()return noop end})
package.loaded["scripts/logger/logger"]={createLogger=function() return noop_table end}
package.loaded["scripts/player-interface/main"]=noop_table
package.loaded["scripts/net-games/main"]=noop_table
require("scripts/activityAPI/authority").map.get_for_player = ({get_for_player=noop}).get_for_player
local P=require("scripts/activityAPI/party")
local L=require("scripts/activityAPI/lobby")
require("scripts/net-games/simon-activity-entry")
local function fire(name,event) for _,cb in ipairs(hooks[name] or {}) do cb(event) end end
local party=assert(P.create("P",{activity="tournament"}))
local queue=assert(L.create("tournament",{persistent=true,require_ready=false}))
assert(L.join(queue.id,"P"))
fire("actor_interaction",{player_id="P",actor_id="Test-simon-hub",button=0})
local simon=assert(L.get_for_player("P"))
assert(simon.activity=="simon-says" and simon.state=="active")
assert(not P.get(party.id) and #L.get(queue.id).player_ids==0)
assert(not L.join(queue.id,"P"))
assert(not P.create("P",{activity="nebulous-liberations"}))
local legacy=require("scripts/libs/encounters")
assert(legacy.initiate_direct_encounter("P","test.zip")==false and calls==0)
fire("countdown_ended",{player_id="P",countdown_id="unrelated"})
assert(L.get_for_player("P").id==simon.id)
fire("countdown_ended",{player_id="P",countdown_id="simon_says"})
assert(not L.get_for_player("P"))
legacy.initiate_direct_encounter("P","test.zip")
assert(calls==1)
assert(L.join(queue.id,"P"))
assert(L.begin(queue.id,"P")); assert(L.commit(queue.id))
fire("actor_interaction",{player_id="P",actor_id="Test-simon-hub",button=0})
assert(L.get_for_player("P").id==queue.id)
print("PASS: CyberSimon admission, cleanup, timer isolation, active-game rejection and ordinary encounter guard")
