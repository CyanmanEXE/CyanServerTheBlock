-- Offline exercise of actual template AI, movement helpers and actor adapters.
local root="scripts/ezlibs-custom/nebulous-liberations/liberations/"
local function mock(name,value) package.loaded[name]=value end
local noop=function() end
mock(root.."logger",{spawning={error_data=noop},config={debug_data=noop},map_problems={error_data=noop,warn_data=noop}})
mock(root.."enemy_selection",{new=function() return {set_shape=noop,move=noop,detect_player_sessions=function() return {} end} end})
mock(root.."preloader",{provide_template=noop})
mock(root.."guard_interception",{})
mock(root.."ai/attack_runtime",{})
mock("scripts/ezlibs-custom/nebulous-liberations/utils/recover_effect",{})
local hidden=0
mock(root.."hp_indicators",{hide_enemy=function() hidden=hidden+1 end,show_enemy=function() hidden=hidden-1 end})
Async={}
function Async.create_promise(execute)
    local resolved,value,callbacks=false,nil,{}
    local p={and_then=function(f) if resolved then f(value) else callbacks[#callbacks+1]=f end end}
    execute(function(v) resolved,value=true,v;for _,f in ipairs(callbacks) do f(v) end end)
    return p
end
function Async.await(p) local done,v;p.and_then(function(r) done,v=true,r end);assert(done);return v end
function Async.sleep() return Async.create_promise(function(r) r() end) end
function Async.promisify(co)
    return Async.create_promise(function(r)
        local ok,v=coroutine.resume(co);assert(ok,v);assert(coroutine.status(co)=="dead");r(v)
    end)
end
local bots,events,serial={}, {},0
local player={id="human",x=1.5,y=2.5,z=0}
local function record(kind,...) events[#events+1]={kind,...} end
local function count(kind) local n=0;for _,v in ipairs(events) do if v[1]==kind then n=n+1 end end;return n end
Net={}
function Net.create_bot(v) serial=serial+1;bots[serial]=v;return serial end
function Net.is_bot(id) return bots[id]~=nil end
function Net.get_bot_area(id) return bots[id].area_id end
function Net.get_bot_direction(id) return bots[id].direction end
function Net.set_bot_direction(id,d) bots[id].direction=d end
function Net.get_width() return 8 end
function Net.transfer_bot(id,area,warp,x,y,z)
    local b=assert(bots[id]);b.x,b.y,b.z=x,y,z
    if not b.texture_path:find("blur",1,true) then record("transfer",x,y,z) end
end
function Net.animate_bot(id,state) record(state) end
function Net.remove_bot(id) bots[id]=nil end
Net.set_bot_minimap_color=noop
Net.slide_player_camera=noop
function Net.animate_bot_properties(id,frames)
    local b=assert(bots[id])
    for _,p in ipairs(frames[1].properties) do b[p.property]=p.value;record(p.property,p.value) end
end
function Net.is_player(id) return id=="human" end
function Net.get_player_area() return "mission" end
Net.set_player_direction=noop
function Net.move_player(id,x,y,z) player.x,player.y,player.z=x,y,z;record("snap") end
function Net.animate_player_properties(id,frames) record("player_frames",frames[1].duration) end
function Net.get_tile(_,x,y,z) return {gid=(x>=0 and x<=6 and y>=0 and y<=6 and z==0) and 1 or 0} end
local config_objects={
    [1]={id=1,type="Bot Config",custom_properties={["OW Movement Style"]="Warp"}},
    [2]={id=2,type="Liberation Enemy Defaults",custom_properties={Category="All",["OW Movement Style"]="Smooth"}},
}
function Net.list_objects() return {1,2} end
function Net.get_object_by_id(_,id) return config_objects[id] end
local H=require(root.."enemy_helpers")
local T=require(root.."enemy_templates")
local C=require(root.."enemy_config")
local m={area_id="mission",players={},enemies={},player_sessions={target={health=100,player={x=4.5,y=2.5,z=0}}},commander_player=player}
function m:get_panel_at(x,y,z) if Net.get_tile(nil,x,y,z).gid>0 and x~=5 then return {type="Dark Panel"} end end
local names={}
for name,template in pairs(T) do
    if type(template)=="table" and template.texture_path and template.animation_path then
        assert(template.movement_style=="warp",name.." is not a warp template")
        names[#names+1]=name
    end
end
assert(#names>=131,"registered templates unexpectedly missing")
-- Exercise the constructor and actual repositioning primitive for ALL
-- registered aliases, including DEBUGLIB generic bots. A stale/mutated
-- movement_style must not be able to route an actor into a slide.
for _,name in ipairs(names) do
    local unit=assert(T.create(m,{x=1,y=2,z=0},"Down Right",name,{scale=1.5}))
    assert(unit.movement_style=="warp",name)
    m.enemies={unit}
    unit.movement_style="smooth"
    events={}
    assert(Async.await(H.reposition(m,unit,2,2,0,"Down Right")),name)
    assert(unit.x==2 and count("transfer")==2 and count("X")==0
        and count("Y")==0 and count("Z")==0 and hidden==0,name)
    assert(bots[unit.id].ScaleX==1.5 and bots[unit.id].ScaleY==1.5,name)
    Net.remove_bot(unit.id)
end
m.enemies={};events={}
local legacy_template={}
for k,v in pairs(T.Mettaur) do legacy_template[k]=v end
legacy_template.movement_style="smooth"
T.register("LegacyMovementTest",legacy_template)
assert(T.LegacyMovementTest.movement_style=="warp")
print("PASS: all "..#names.." registered templates create and warp without position interpolation")
local e=T.create(m,{x=1,y=2,z=0},"Down Right","BigBrute",{scale=1.5})
m.enemies={e}
assert(e.movement_style=="warp")
Async.await(T.ai.simple_charge(e))
assert(e.x==3 and e.y==2 and count("transfer")==2 and count("X")==0 and count("DISAPPEAR")==1 and count("APPEAR")==1)
assert(bots[e.id].ScaleX==1.5 and bots[e.id].ScaleY==1.5 and hidden==0)
local cfg=C.resolve("mission",{id=3,custom_properties={["Bot Config"]=1,["OW Movement Style"]="Auto"}},"HP","Boss")
assert(cfg.ow_move_style=="warp")
cfg=C.resolve("mission",{id=3,custom_properties={["Bot Config"]=1,["OW Movement Style"]="Smooth"}},"HP","Boss")
assert(cfg.ow_move_style=="warp")
C.apply(e,cfg);assert(e.movement_style=="warp")
C.apply(e,{ow_move_style="slide"});assert(e.movement_style=="warp")
for _,category in ipairs({"Dark Hole","Buffed Virus","Boss"}) do
    local inherited=C.resolve("mission",{id=3,custom_properties={}},"HP",category)
    assert(inherited.ow_move_style=="warp",category)
end
local explicit=C.resolve("mission",{id=3,custom_properties={["OW Movement Style"]="Slide"}},"HP","Buffed Virus")
assert(explicit.ow_move_style=="warp")
events={};assert(Async.await(H.reposition(m,e,2,2,0,"Up Left")))
assert(e.x==2 and count("X")==0 and count("transfer")==2 and hidden==0)
assert(not Async.await(H.reposition(m,e,4,2,0,"Down Right"))) -- occupied by liberator
assert(not Async.await(H.reposition(m,e,5,2,0,"Down Right"))) -- not dark
assert(Async.await(H.reposition(m,e,5,2,0,"Down Right",{special=true})))
assert(not Async.await(H.reposition(m,e,8,2,0,"Down Right",{special=true})))
events={}
local human=T.create(m,{x=1,y=2,z=0},"Down Right","BigBrute",{player_id="human"})
m.enemies={e,human}
assert(Async.await(H.reposition(m,human,2,2,0,"Down Right")))
assert(human.x==2 and player.x==2.5 and count("snap")==1 and count("player_frames")==0 and count("transfer")==0 and count("ScaleX")==0)
Net.move_player=nil;events={}
assert(Async.await(H.reposition(m,human,3,2,0,"Down Right")))
assert(human.x==3 and player.x==3.5 and count("player_frames")==1 and events[#events][1]=="player_frames" and events[#events][2]==0)
human.movement_style="smooth";events={}
assert(Async.await(H.reposition(m,human,3,1,0,"Up Right")))
assert(count("player_frames")==1 and events[#events][1]=="player_frames" and events[#events][2]==0 and hidden==0)
assert(not H.can_move_to(m,3,1,0,e))
print("PASS: real BigBrute AI warp, preserved scale, Tiled override rejection, warp-only movement, blocked and special destinations, human native snap and zero-duration fallback")


-- Real attack effect runtime remains the separate interpolated movement path.
package.loaded[root.."ai/attack_runtime"]=nil
package.loaded[root.."preloader"].ensure_paths=function() return true end
package.loaded[root.."preloader"].validate_animation_state=function() return true end
local Attack=require(root.."ai/attack_runtime")
events={}
assert(not Attack.move_effect(e,e.id,2.5,3.5,0,"SHOCKWAVE",.36))
assert(count("X")==0)
local effect=assert(Attack.spawn_effect(e,{texture_path="test-effect.png",animation_path="test-effect.animation",
    animation="SHOCKWAVE",area_id=m.area_id,x=2.5,y=3.5,z=0}))
local moved,duration=Attack.move_effect(e,effect,3.5,3.5,0,"SHOCKWAVE",.36)
assert(moved and duration==.36 and count("X")==1 and count("Y")==1 and count("Z")==1)
assert(count("transfer")==0 and e.x==5 and e.y==2)
Attack.remove_effect(effect);assert(not Net.is_bot(effect))
print("PASS: attack-effect bots retain interpolation, live enemy IDs are rejected by effect travel")

-- Hold the real return path on an unresolved wave. Nothing should start the
-- movement blur, camera pan or actor transfer until placement has committed.
local F=require(root.."panel_flicker")
local sleep,await=Async.sleep,Async.await
local expire,committed
m.darkloid={munition=e}
events={}
Async.sleep=function(t)
    assert(t==F.duration)
    return {and_then=function(cb) expire=cb end}
end
local wave=assert(F.play(m,"dark-panel",{{x=5,y=2,z=0}},function(ok) committed=ok end))
Async.sleep=sleep
local blur_serial=serial
Async.await=function(p)
    if expire then
        local end_wave=expire;expire=nil
        assert(not committed and wave.waiters and #wave.waiters==1)
        assert(serial==blur_serial and hidden==0 and count("transfer")==0)
        end_wave()
        assert(committed and not bots[blur_serial])
    end
    return await(p)
end
assert(await(H.move(m,e,1,2,0,"Down Right")))
assert(committed and e.x==1 and count("transfer")==2)
print("PASS: attacker waits for flicker and panel commit before returning")
