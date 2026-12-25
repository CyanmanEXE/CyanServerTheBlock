-- Run at server root. Exercise normal attack records and both halves of a panel.
local root="scripts/ezlibs-custom/nebulous-liberations/liberations/"
local warnings={}
local log={warn_data=function(_,message) warnings[#warnings+1]=message end}
log.register_subsystem=function() return log end
package.loaded["scripts/logger/logger"]={register=function() return log end}
package.loaded["scripts/ezlibs-scripts/ezbus"]={}
local D=require(root.."darkloid")
local Guard=require(root.."guard_interception")
local objects,serial,fail={},0,false
Net={
    get_tile=function(_,x,y,z)
        assert(z==0 and x>=0 and x<9 and y>=0 and y<9)
        return {gid=(x==0 and y==1) and 0 or 1}
    end,
    create_object=function(area,object)
        assert(area=="mission" and object.type=="Dark Panel")
        if fail and object.data.gid==74 then error("simulated collision failure") end
        serial=serial+1
        objects[serial]=object
        return serial
    end,
    remove_object=function(_,id) objects[id]=nil end,
}
local m={area_id="mission",phase=1,commander_id="B",commander_player={id="B"},
    commander={active=true},player_sessions={},panels={{}},enemies={},
    dark_panel_style={columns=9,gid=4,collision=74,dx=0,dy=0,width=50/32,height=30/32}}
for y=1,9 do m.panels[1][y]={} end
local function at(x,y) return m.panels[1][y+1][x+1] end
D.init(m,{})
local a=D.abilities[3]
assert(a.label=="Dark Munition" and a.cost==3)
m.darkloid.equipped=a.id
local function piece(id,x,y)
    local e={id=id,instance=m,x=x,y=y,z=0,health=100}
    D.enemy(m,e,true)
    table.insert(m.enemies,e)
    return e
end
local e=piece("B",8,8)
local v=piece("virus",5,5)
local function target(id,x,y)
    local s={player={id=id,x=x+.5,y=y+.5,z=0},health=100,hurt=function() return 0 end}
    m.player_sessions[id]=s
    m.combat:register(s,{team="liberators"})
    return {original_session=s,damage_session=s,visual_position=s.player}
end
D.begin_phase(m)
assert(not D.use(m,e,{},a))
D.earn(m,2)
assert(not D.use(m,e,{attacked=true},a))
assert(D.use(m,e,{},a) and m.darkloid.team.points==0)
local p=target("p",2,2)
Guard.apply_damage({p},20,v)
Guard.apply_damage({},20,e)
assert(serial==0)
Guard.apply_damage({p,p},20,e)
assert(not at(2,2) and serial==16 and #warnings==0)
for y=1,3 do for x=1,3 do
    if x~=2 or y~=2 then
        local panel=assert(at(x,y))
        assert(panel.visual_gid==4 and objects[panel.visual_object_id].data.gid==4)
        assert(objects[panel.id].data.gid==74 and panel.x==x and panel.y==y)
    end
end end
local special={type="Dark Hole"}
m.panels[1][6][7]=special
local q=target("q",6,6)
local r=target("r",7,6)
q.guard_origin={x=6,y=7,z=0}
Guard.apply_damage({p,q,r},20,e)
assert(not at(6,6) and not at(7,6) and not at(5,5) and not at(6,7))
assert(at(6,5)==special and at(8,6) and at(5,6) and serial==30)
local edge=target("edge",0,0)
fail=true
Guard.apply_damage({edge},20,e)
assert(#warnings==1 and not objects[serial] and not at(1,0) and not at(0,1))
fail=false
D.earn(m,3)
assert(not D.use(m,v,{},a))
m.phase=2
D.begin_phase(m)
Guard.apply_damage({edge},20,e)
assert(not at(1,0) and not m.darkloid.munition)
assert(D.use(m,v,{},a))
Guard.apply_damage({edge},20,v)
assert(at(1,0) and not at(0,1) and not at(0,0))
print("PASS: Dark Munition cost, contacts, multi-target overlap, terrain, rollback and expiry")

-- Reproduce the ambush from the recording. The attacker occupies one of
-- eight cells at impact and then returns to its home tile.
local function ambush()
    m.phase=m.phase+1
    m.panels={{}}
    for i=1,9 do m.panels[1][i]={} end
    D.begin_phase(m)
    D.earn(m,3)
    assert(D.use(m,e,{},a))
    e.x,e.y=2,1
    local before=serial
    Guard.apply_damage({p},20,e)
    assert(serial==before+14 and not at(2,1) and not at(2,2))
    assert(m.darkloid.munition_pending)
    return before
end
local before=ambush()
e.x,e.y=8,8
D.finish_attack(m,v)
assert(not at(2,1))
D.finish_attack(m,e)
D.finish_attack(m,e)
assert(serial==before+16 and not at(2,2) and not m.darkloid.munition_pending)
for y=1,3 do for x=1,3 do
    if x~=2 or y~=2 then assert(at(x,y).visual_gid==4 and at(x,y).id) end
end end
ambush()
D.finish_attack(m,e)
assert(not at(2,1)) -- failed return warp
ambush()
e.x,e.y=8,8
local visitor=target("visitor",2,1)
D.finish_attack(m,e)
assert(not at(2,1)) -- tile claimed while the attacker returned
m.player_sessions.visitor=nil
ambush()
e.x,e.y=8,8
m.panels[1][2][3]=special
D.finish_attack(m,e)
assert(at(2,1)==special)
ambush()
e.x,e.y=8,8
m.commander.timed_out=true
D.finish_attack(m,e)
assert(not at(2,1) and not m.darkloid.munition_pending)
print("PASS: ambush fills all eight neighbors, preserves occupants, special panels and timeout cleanup")
