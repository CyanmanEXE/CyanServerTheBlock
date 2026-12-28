local root="scripts/ezlibs-custom/nebulous-liberations/liberations/"
local p=require(root.."combat_profiles")
local pos=require("scripts/combatAPI/positioning")
local function noop() end
local function stub(k,v) package.loaded[root..k]=v end
local target={player={id="P",x=6.5,y=6.5,z=0},health=200}
local m={player_sessions={P=target}}
local collider=require(root.."selection"):new(m)
collider:set_filter(function()return true end)
local e={instance=m,id="S",x=1,y=2,z=0,direction="Up Right",ai_type="shademan_ambush",
 selection={selection=collider,set_shape=function(_,...) collider:set_shape(...) end,
 move=function(_,...) collider:move(...) end,
 detect_player_sessions=function() return collider:is_within(6,6,0) and {target} or {} end}}
local blocked,hits,moves=0,{},{}
stub("enemy_actor",{face=noop,direction=function()return e.direction end})
stub("guard_interception",{})
stub("enemy_helpers",{clear_destination=function(_,_,x,y) return blocked==0 or (blocked==1 and x==5) end,
 reposition=function(_,actor,x,y) moves[#moves+1]={x,y};actor.x=x;actor.y=y end})
stub("ai/attack_runtime",{begin_telegraph=function() collider.objects=collider:cells() end,
 end_telegraph=noop,remove_effect=noop,spawn_effect=function()return 1 end,
 prepare=function()return {{original_session=target}} end,
 impact=function(_,_,damage) hits[#hits+1]=damage end,finish_empty=noop})
Net={get_tile=function()return {gid=1} end}
Async={await=noop,sleep=noop,promisify=function(co)assert(coroutine.resume(co))end}
local a=require(root.."ai/patterned_attack")
assert(#p.enums.LiberationAttackProfile==15)
for _,key in ipairs(p.enums.LiberationAttackProfile) do assert(p.build({["Base Attack"]=key})) end
local b=p.build({["Base Attack"]="Swordy",["OW Follow Up"]="AirMan"})
pos.configure(b,e.ai_type)
assert(b.positioning=="Ambush" and b.go_back)
e.attacks={b}
a.take_turn(e)
assert(#hits==2 and hits[1]==22 and hits[2]==15)
assert(moves[1][1]==6 and moves[1][2]==5 and e.x==1 and e.y==2 and e.direction=="Up Right")
blocked=1
a.take_turn(e,{session=target,attack_index=1})
assert(moves[3][1]==5 and moves[3][2]==6 and #hits==4)
blocked=2
a.take_turn(e)
assert(#hits==4 and #moves==4)
blocked=0;b.detection=2
a.take_turn(e)
assert(#hits==4)
print("PASS ambush combo, return, alternate destination, blocked and distant targets")
