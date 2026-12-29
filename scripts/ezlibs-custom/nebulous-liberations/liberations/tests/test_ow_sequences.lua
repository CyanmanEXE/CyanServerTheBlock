-- Run with Lua 5.2+ from server root, with the linked fixture in tools/.
local R="scripts/ezlibs-custom/nebulous-liberations/liberations/"
local json=require("scripts/libs/json")
local f=assert(io.open("tools/ow_presets.json"))
local raw=json.decode(f:read("*a"));f:close()
local profiles=require(R.."combat_profiles")
local P={}
local total=0
for name,spec in pairs(raw) do
    P[name]=assert(profiles.build({["Attack Name"]=name,["OW Sequence"]=json.encode(spec)}))
    total=total+1
end
assert(total==16)
local bad=raw["Target strike"]
bad.phases[1].effect="../npcs/other"
assert(not profiles.build({["OW Sequence"]=json.encode(bad)}))
assert(not profiles.build({["OW Sequence"]="{}"}))
local function noop()end
local t={player={x=2.5,y=0.5,z=0,id="p"},health=300}
local m={area_id="arena",owTurn=1,player_sessions={p=t}}
local boss={x=0,y=0,z=0,id=1,instance=m,is_boss=true,health=95,max_health=100,ai_type="patterned_attack",selection={selection={}}}
m.enemies={boss}
local live,hits,objects={},0,0
local serial=0
local function create()
    serial=serial+1;live[serial]=true;return serial
end
local function remove(id)assert(live[id]);live[id]=nil end
local function stub(k,v)package.loaded[R..k]=v end
local function free(_,_,x,y) return x~=-10 and not(x==2 and y==0) end
stub("enemy_actor",{face=noop,live=function()return true end,direction=function()return "Up Left" end})
stub("enemy_helpers",{heal=function(e,n)e.health=math.min(e.max_health,e.health+n)end,clear_destination=free,
    can_move_to=function(_,x,y)return free(nil,nil,x,y)end,reposition=function(_,e,x,y)e.x=x;e.y=y end})
stub("guard_interception",{})
stub("enemy_templates",{command_attack_kind=function()return "patterned_attack" end,ai={}})
stub("ai/attack_runtime",{
    begin_telegraph=function(sel) objects=objects+1;assert(#sel.selection:cells()>0)end,
    end_telegraph=function()objects=objects-1 end,
    spawn_effect=create,spawn_named=create,remove_effect=remove,move_effect=function(_,id)return live[id]end,
    animate_falling_effect=noop,prepare=function(_,a)return {{original_session=a[1]}}end,
    impact=function(_,r,h)hits=hits+#r;assert(h>0)end,finish_empty=noop
})
local wall=false
Net={get_tile=function(_,x,y)return {gid=wall and x==1 and 0 or 1}end,animate_bot=noop}
Async={await=noop,sleep=noop,promisify=function(co)local ok,msg=coroutine.resume(co);assert(ok,msg)end}
local M=require(R.."ai/sequence")
local pattern=require(R.."ai/patterned_attack")
local rules=require(R.."commander_rules")
local function turn(...)
 boss.attacks={}
 for _,name in ipairs({...})do table.insert(boss.attacks,P[name])end
 pattern.take_turn(boss)
 assert(objects==0)
end
turn("Discharge relay","Deploy relay","Shockwave")
assert(m.owCount==1 and hits==0)
M.finish(m)
assert(m.owUnits[boss].A.left==4)
m.owTurn=2
local plans=rules.attacks(m,boss)
assert(plans[1].attack_index==1 and rules.valid_attack(m,boss,plans[1]))
local preview,victims=rules.preview(m,boss,plans[1])
assert(#victims==1 and #preview==9)
pattern.take_turn(boss,plans[1])
assert(hits==2 and not rules.valid_attack(m,boss,plans[1]))
for i=2,5 do m.owTurn=i;M.finish(m) end
assert(m.owCount==0 and not next(live))
m.owTurn=6
turn("Storm cloud")
for i=7,9 do m.owTurn=i;M.finish(m)end
assert(hits==5 and not next(live))
turn("Turning seeker")
assert(hits==6)
wall=true
m.owTurn=10;turn("Turning seeker");assert(hits==6)
wall=false
turn("Ambush and return")
assert(hits==7 and boss.x==0 and boss.y==0)
turn("Mend ally");assert(boss.health==100)
turn("Walking sentry")
assert(m.owCount==1)
boss.health=0;m.owTurn=11;M.finish(m)
assert(not next(live) and m.owCount==0)
boss.health=100;turn("Storm cloud")
M.clear(m);assert(not next(live) and objects==0)
m.owTurn=12
local old=hits
Async.sleep=function()t.player.x=8.5 end
turn("Target strike")
assert(old==hits and not next(live))
print("PASS 16 recipes, Commander order, one-use relay, auto expiry, owner death, blocked path, recovery, heal, dodge and mission cleanup")
