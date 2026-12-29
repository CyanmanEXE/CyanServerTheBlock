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
for _,settings in ipairs({{}, {["Dark Munition Under Attacker"]=false}}) do
    D.init(m,settings)
    D.enemy(m,e,true)
    m.combat:register(p.original_session,{team="liberators"})
    m.darkloid.equipped=a.id
    m.phase=m.phase+1
    m.panels={{}}
    for i=1,9 do m.panels[1][i]={} end
    D.begin_phase(m)
    D.earn(m,2)
    assert(D.use(m,e,{},a))
    e.x,e.y=2,1
    local before=serial
    Guard.apply_damage({p},20,e)
    assert(serial==before+16 and not at(2,2))
    assert(at(e.x,e.y).visual_gid==4 and objects[at(e.x,e.y).id].data.gid==74)
    Guard.apply_damage({p},20,e)
    e.x,e.y=8,8
    D.clear_munition(m)
    assert(serial==before+16 and at(2,1) and not m.darkloid.munition)
end
print("PASS: immediate placement under attacker, including legacy maps, no duplicates")

-- Native animation path. Advance timers manually to check both sides of impact.
local F=require(root.."panel_flicker")
local bots,timers={},{}
local sequence=0
package.loaded[root.."preloader"]={ensure_paths=function(area,paths,name)
    local prefix="/server/assets/ezlibs-custom/nebulous-liberations/bots/effects/"..name
    assert(area=="mission" and paths[prefix..".animation"] and paths[prefix..".png"])
    return true
end}
Net.create_bot=function(opts)
    assert(opts.solid==false and opts.warp_in==false and opts.animation=="IDLE_D")
    assert(opts.x%1==.5 and opts.y%1==.5 and opts.z==0)
    sequence=sequence+1
    bots[sequence]=opts
    return sequence
end
Net.animate_bot=function(id,state,loop)
    assert(bots[id] and state=="Flicker" and loop==false)
end
Net.remove_bot=function(id,warp)
    assert(warp==false and bots[id]);bots[id]=nil
end
Async={
    sleep=function(seconds)
        assert(seconds==56/60)
        return {and_then=function(fn) timers[#timers+1]=fn end}
    end,
    create_promise=function(init)
        local promise={}
        init(function() promise.resolved=true end)
        return promise
    end,
    await=function(promise)
        table.remove(timers,1)()
        assert(promise.resolved)
    end
}
local sounds={}
function m:get_players()
    return {p.original_session.player,self.commander_player,{id="gone",disconnected=true},{id="away"}}
end
Net.is_player=function() return true end
Net.get_player_area=function(id) return id=="away" and "lobby" or "mission" end
Net.play_sound_for_player=function(id,path)
    if path=="/server/assets/ezlibs-custom/nebulous-liberations/sound effects/PanelReturn.ogg" and next(bots) then
        sounds[id]=(sounds[id] or 0)+1
    end
end
local function reset()
    m.panels={{}}
    for i=1,9 do m.panels[1][i]={} end
    m.darkloid.munition=e
    e.x,e.y=2,1
end
reset()
local before=serial
local M=require(root.."dark_munition")
M.spread(m,e,{p,p})
M.spread(m,e,{p})
assert(sounds.p==1 and sounds.B==1 and not sounds.gone and not sounds.away)
assert(sequence==8 and #timers==1 and serial==before and not at(2,1))
assert(bots[1].texture_path:match("/dark%-panel.png$"))
F.await_placement(m)
assert(not next(bots) and not next(m.pending_dark) and serial==before+16 and at(2,1) and not at(2,2))
reset()
M.spread(m,e,{p})
v.x,v.y=3,3
m.panels[1][2][2]=special
table.remove(timers,1)()
assert(not at(3,3) and at(1,1)==special and serial==before+28)
local unlock=F.play(m,"indestructible-panel",{{x=3,y=4,z=0},{x=4,y=4,z=0}})
assert(sounds.p==3 and sounds.B==3)
assert(bots[sequence].texture_path:match("indestructible%-panel.png$") and #timers==1)
F.await_wave(m,unlock)
assert(#timers==0 and not next(bots) and serial==before+28)
reset()
M.spread(m,e,{p})
F.clear(m)
assert(not next(bots) and not next(m.pending_dark))
table.remove(timers,1)()
assert(serial==before+28 and not next(m.panel_waves))
print("PASS: shared timer, deferred collisions, overlapping hits, revalidation, unlock and cancellation")
