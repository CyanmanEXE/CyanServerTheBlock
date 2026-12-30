local root="scripts/ezlibs-custom/nebulous-liberations/liberations/"
local function stub(k,v) package.loaded[root..k]=v end
local noop=function() end
local C=require("scripts/combatAPI/main")
local D=require(root.."darkloid")
local m={phase=1,commander_id="B",commander_player={id="B"},commander={active=true},
    player_sessions={},order_points=3}
local e={id="B",player_id="B",health=70,max_health=100,is_boss=true}
local virus={id="v",health=10,max_health=40}
local s={player={id="P",x=1,y=1,z=0},health=200,max_health=400}
m.player_sessions.P=s
D.init(m,{})
D.enemy(m,e,true)
D.enemy(m,virus,true)
m.combat:register(s,{team="liberators"})
assert(m.combat:allows(e,virus,"Ally") and m.combat:allows(e,s,"Opponent"))
D.begin_phase(m);D.begin_phase(m)
local t=m.darkloid.team
assert(t.points==1)
D.damage(m,e,s,70);D.damage(m,s,s,100);D.damage(m,virus,s,40)
assert(t.points==2 and m.darkloid.progress==10)
local state={moved=true}
local repair,step=D.abilities[1],D.abilities[2]
m.darkloid.equipped="step"
assert(not D.use(m,e,state,repair) and e.health==70 and t.points==2)
m.darkloid.equipped="repair"
assert(not D.use(m,e,state,step) and state.moved and t.points==2)
stub("versus_battle",{sync_boss=function() return false end})
assert(not D.use(m,e,state,repair) and e.health==70 and t.points==2)
stub("versus_battle",{sync_boss=function() return true end})
assert(D.use(m,e,state,repair) and e.health==90 and t.points==0)
D.earn(m,30);assert(t.points==9 and m.order_points==3)
assert(not D.use(m,virus,state,repair))
m.darkloid.equipped="step"
m.combat:assign(virus,"other")
assert(not D.use(m,virus,state,step))
m.combat:assign(virus,"B")
assert(D.use(m,virus,state,step) and not state.moved and t.points==8)
state.moved=true
assert(not D.use(m,e,state,step))
m.phase=2;D.begin_phase(m)
m.commander.timed_out=true
assert(not D.use(m,e,state,step))
m.commander.timed_out=false
state.attacked=true
assert(not D.use(m,e,state,step))
m.combat:remove(virus)
assert(not D.available(m,virus,state,repair))
local solo={};D.init(solo,{});assert(not solo.darkloid and not D.earn(solo,1))
D.init(m,{["Darkloid Damage Per Point"]=0,["Max Darkloid Points"]=4})
D.enemy(m,e,true);m.combat:register(s,{team="liberators"})
D.damage(m,e,s,500);assert(m.darkloid.team.points==0 and m.darkloid.team.limit==4)
local errors=0
stub("logger",{config={debug_data=noop},map_problems={error_data=function() errors=errors+1 end}})
local objects={
    {id=1,type="Bot Config",custom_properties={["Attack 1"]=2,["Attack 2"]=3,["Attack 3"]=4,["Attack Selection"]="Cycle"}},
    {id=2,type="Attack Config",custom_properties={["Base Attack"]="Swordy",["OW Attack Shape"]="diamond",["OW Radius"]=2,["OW Attack Damage"]=31}},
    {id=3,type="Attack Config",custom_properties={["Base Attack"]="Cannodumb V1",["OW Attack Range"]=2,["OW Effect"]="wind_burst"}},
    {id=4,type="Attack Config",custom_properties={["Base Attack"]="wrong"}},
}
Net={list_objects=function() return {} end,get_object_by_id=function(_,id) return objects[id] end,
    get_tile=function() return {gid=1} end}
local Config=require(root.."enemy_config")
local cfg=Config.resolve("test",{id=8,custom_properties={["Bot Config"]=1}},"HP","Dark Hole")
assert(errors==1 and #cfg.attacks==2)
Config.apply(e,cfg);Config.apply(virus,cfg)
virus.attacks[1].stages[1].radius=1
assert(#C.Shapes.make(e.attacks[1].stages[1])==5)
assert(e.attacks[2].stages[1].motion=="travel")
local paths=require(root.."ai/attack_assets").collect_profile(e.attacks[2],"test")
assert(paths["/server/assets/ezlibs-custom/nebulous-liberations/bots/attacks/wind_burst.animation"])
local hits={}
stub("enemy_actor",{face=noop})
stub("guard_interception",{})
stub("enemy_helpers",{can_move_to=function() return false end})
stub("ai/attack_runtime",{begin_telegraph=noop,end_telegraph=noop,remove_effect=noop,
    spawn_effect=function() return "fx" end,move_effect=function() return true end,
    prepare=function(_,list) assert(#list==1 and list[1]==s);return {{original_session=s}} end,
    impact=function(_,records,n) assert(#records==1);hits[#hits+1]=n end,finish_empty=noop})
Async={sleep=noop,await=noop,promisify=function(co) assert(coroutine.resume(co));assert(coroutine.status(co)=="dead") end}
e.instance=m;e.x=1;e.y=2;e.z=0
e.selection={set_shape=noop,move=noop,selection={objects={{x=1,y=1}},is_within=function() return true end},
    detect_player_sessions=function() return {s,virus} end}
D.enemy(m,virus,true)
local A=require(root.."ai/patterned_attack")
A.take_turn(e);A.take_turn(e);A.take_turn(e,{attack_index=2,direction=require("scripts/libs/direction").UP_RIGHT})
assert(#hits==3 and hits[1]==31 and hits[2]==24 and hits[3]==24)
print("Combat profiles and Darkloid tests passed")
