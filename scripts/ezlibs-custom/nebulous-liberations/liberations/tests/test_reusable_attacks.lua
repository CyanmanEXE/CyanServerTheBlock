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
assert(#p.enums.LiberationAttackProfile==28)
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

-- Each tile in a Swordy arc must retain the cast direction through cleanup.
local runtime=package.loaded[root.."ai/attack_runtime"]
local file=assert(io.open("assets/ezlibs-custom/nebulous-liberations/bots/attacks/sword_arc.animation"))
local states,current={}
for line in file:lines() do
    local key=line:match('animation state="(.-)"')
    if key then current={};states[key]=current end
    if line:match("^frame ") then
        local frame={}
        for k,v in line:gmatch('(%w+)="(.-)"') do frame[k]=tonumber(v) or v end
        current[#current+1]=frame
    end
end
file:close()
e.x,e.y,e.ai_type=6,6,"patterned_attack"
e.attacks={assert(p.build({["Base Attack"]="Swordy"}))}
for _,dir in ipairs({{"Up Left","UL",0},{"Up Right","UR",64},{"Down Left","DL",128},{"Down Right","DR",192}}) do
    local count=0
    local state="SWORD_ARC_"..dir[2]
    runtime.spawn_effect=function(_,args)
        assert(e.direction==dir[1] and args.direction==dir[1] and args.animation==state)
        count=count+1
        return count
    end
    a.take_turn(e,{attack_index=1,direction=dir[1]})
    assert(count==3,"arc tiles: "..count)
    local duration=0
    for i,f in ipairs(states[state]) do
        assert(f.y==dir[3] and f.x==(i-1)*64 and not f.flipx and not f.flipy)
        duration=duration+f.duration
    end
    local idle=states["IDLE_"..dir[2]][1]
    assert(duration>=0.53 and idle.y==dir[3] and idle.x==128)
end
print("PASS Swordy directions and held slash frames")

local trace={}
package.loaded[root.."enemy_actor"].animate=function(_,state,loop)
    trace[#trace+1]=state..(loop and "*" or "")
end
local times={}
Async.sleep=function(t)times[#times+1]=t end
m.area_id="clone"
local casts=0
_G.__real_weather_initialized={set_temporary=function(id,condition,intensity)
    assert(id=="clone" and condition=="rain" and intensity=="high")
    casts=casts+1;return true
end}
e.weather={condition="rain",intensity="high",trigger="Attack",turns=3}
e.windup_state="CHARGE";e.hold_state="HOLD";e.windup_seconds=.31;e.hold_seconds=.37
runtime.spawn_effect=function()assert(trace[2]=="HOLD_UR*");return 1 end
runtime.move_effect=function()return true end
for _,key in ipairs({"Cannodumb SP","Piranha Rare2","Quaker NM"}) do
    e.attacks={assert(p.build({["Base Attack"]=key}))}
    trace={};times={}
    a.take_turn(e,{attack_index=1,direction="Up Right"})
    assert(table.concat(trace,",")=="CHARGE_UR,HOLD_UR*,IDLE_UR*")
    assert(times[2]==.31 and times[#times]==.37 and m.weather_turns==3)
end
assert(casts==3)
print("PASS windup and hold with one weather cast per attack")
