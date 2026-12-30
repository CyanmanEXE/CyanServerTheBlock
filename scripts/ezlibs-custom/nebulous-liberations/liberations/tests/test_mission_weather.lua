-- Exercise the actual weather manager with a fake Net and visual sink.
local R="scripts/ezlibs-custom/nebulous-liberations/liberations/"
local function noop()end
local log=setmetatable({},{__index=function() return noop end})
package.loaded[R.."logger"]=setmetatable({},{__index=function() return log end})
package.loaded["scripts/logger/logger"]={}
local props={A={Weather_mode="cus",Weather_condition="rain",Weather_intensity="medium"},
 B={Weather_mode="off"},base={Weather_mode="cus",Weather_condition="sunny"}}
local shown={}
Net={on=noop,list_areas=function()return {"A","B","base"}end,list_objects=function()return {}end,
 get_area_custom_properties=function(a)return props[a] end,
 get_area_custom_property=function(a,k)return props[a][k] end,
 set_area_custom_property=function(a,k,v)props[a][k]=v end}
package.loaded["scripts/real_weather/effects/visuals"]={
 get_supported_secondary_effects=function()return {"lightning"} end,
 get_mandatory_secondary_effects=function(c)return c=="thunderstorm" and {"lightning"} or {} end,
 set_weather=function(id,v)shown[id]=v and v.condition;return true end}
-- Prevent forecast persistence in this offline fixture.
local old=io.open
io.open=function(path,...)
 if path:find("auto_forecast",1,true) then return nil,"test",2 end
 return old(path,...)
end
local rw=require("scripts/real_weather/main")
io.open=old
local battle=require("scripts/real_weather/battle")
local c=require(R.."enemy_config")
local w=require(R.."mission_weather")
local a,b={area_id="A"},{area_id="B"}
local boss={id=1,is_boss=true,instance=a}
local enemy={id=2,instance=b}
local function configure(e,trigger,condition,turns)
 c.apply(e,c.resolve(e.instance.area_id,{custom_properties={
  ["Weather Condition"]=condition,["Weather Trigger"]=trigger,
  ["Weather Intensity"]="high",["Weather Turns"]=turns}}))
end
assert(shown.A=="rain" and shown.base=="sunny")
configure(boss,"Spawn","snow",2)
assert(shown.A=="snow" and not shown.B and shown.base=="sunny")
assert(props.A.Weather_condition=="rain")
local data=battle.prepare("A",{}).rw_battle_visuals
assert(data.primary=="snow" and data.state=="HIGH")
configure(enemy,"Attack","thunderstorm",1)
assert(not shown.B)
w.trigger(enemy,"Attack")
assert(shown.B=="thunderstorm" and battle.prepare("B",{}).rw_battle_visuals.lightning)
props.A.Weather_condition="fog"
rw.refresh_area("A")
w.end_player_phase(a);w.end_player_phase(b)
assert(shown.A=="snow" and a.weather_turns==1 and not shown.B and not rw.get_state("B"))
w.end_player_phase(a)
assert(shown.A=="fog" and not a.weather_turns)
configure(boss,"Spawn","rain",4)
configure(boss,"Spawn","snow",2)
w.end_player_phase(a)
assert(a.weather_turns==1 and shown.A=="snow")
w.clear(a)
assert(shown.A=="fog" and not rw.get_state("A").temporary)
print("PASS room weather, battle layers, latest forecast and cleanup")
