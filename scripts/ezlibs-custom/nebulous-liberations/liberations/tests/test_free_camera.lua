-- Run from the server root with texlua.
-- Isolated ONB Net mock validating single-entry initialization, camera
-- activation guards, input session lifetime, and the shared input registry.
package.path = './?.lua;./?/init.lua;' .. package.path
local events = {}
local calls = {lock=0,unlock=0,follow=0,move=0,slide=0}
local areas = {p1='liberation_test', p2='normal_area'}
local locked,widgets,battles={},{},{}
local hud_hidden,sprite_assets,sprite_draws={},{},{}
local sprite_draw_count=0
local fail_sprite=false
Net = {}
function Net:on(name,fn)
    events[name] = events[name] or {}
    events[name][#events[name] + 1] = fn
end
local function emit(name,data)
    for _,fn in ipairs(events[name] or {}) do fn(data or {}) end
end
function Net.lock_player_input(pid) calls.lock=calls.lock+1;locked[pid]=true end
function Net.unlock_player_input(pid) calls.unlock=calls.unlock+1;locked[pid]=nil end
function Net.is_player_input_locked(pid) return locked[pid]==true end
function Net.unlock_player_camera(pid) end
function Net.track_with_player_camera(pid) calls.follow=calls.follow+1 end
function Net.move_player_camera(pid,x,y,z) calls.move=calls.move+1 end
function Net.slide_player_camera(pid,x,y,z,duration) calls.slide=calls.slide+1 end
function Net.toggle_player_hud(pid) hud_hidden[pid]=not hud_hidden[pid] end
function Net.has_asset(path) return true end
function Net.provide_asset_for_player(pid,path) end
function Net.player_alloc_sprite(pid,id,props)
    assert(not sprite_assets[id]);sprite_assets[id]=props
end
function Net.player_draw_sprite(pid,id,props)
    assert(sprite_assets[id])
    if fail_sprite and props.anim_state=="CURSOR_DOWN" then error("injected draw failure") end
    sprite_draws[pid]=sprite_draws[pid] or {};sprite_draws[pid][props.id]=props
    sprite_draw_count=sprite_draw_count+1
end
function Net.player_erase_sprite(pid,id)
    if sprite_draws[pid] then sprite_draws[pid][id]=nil end
end
function Net.player_dealloc_sprite(pid,id) sprite_assets[id]=nil end
function Net.get_player_position(pid) return {x=1,y=2,z=0} end
function Net.get_player_area(pid) return areas[pid] end
function Net.is_player(pid) return areas[pid]~=nil end
local hint_glyphs={}
package.loaded["scripts/displayer/font-system"]={
    getGlyphState=function(_,_,char) return char~=" " and char or nil end,
    getVirtualAdvance=function(_,_,char,scale) return (char==" " and 3 or 5)*(scale or 2)/2 end,
    drawGlyph=function(_,pid,_,char,x,y,opt)
        hint_glyphs[opt.instance_id]={pid=pid,char=char,x=x,y=y,r=opt.r,g=opt.g,b=opt.b}
        return opt.instance_id
    end,
    updateGlyph=function(_,pid,id,opt)
        local g=assert(hint_glyphs[id]);for k,v in pairs(opt) do g[k]=v end
    end,
    eraseGlyph=function(_,pid,id) hint_glyphs[id]=nil end,
}
local Players = require('scripts/player-interface/main')
assert(Players == require('scripts/player-interface/main'), 'single cached public module')
assert(Players.Input == require('scripts/player-interface/input/api'), 'one input registry')
assert(Players.Control == require('scripts/player-interface/control'), 'one control registry')
assert(#events.player_join==3, 'one input, one camera, and one logger join handler')
assert(#events.virtual_input==1, 'only one virtual_input listener')
assert(#events.tile_interaction==1, 'only one camera tile listener')
assert(type(Players.begin)=='function' and type(Players.get_controller)=='function')
assert(type(Players.create_controller)=='function' and type(Players.acquire_capture)=='function')
assert(type(Players.begin_scripted_camera)=='function')
assert(type(Players.activate_free_camera)=='function')
for _,pid in ipairs({'p1','p2'}) do emit('player_join',{player_id=pid}) end
assert(Players.get_input_controller('p1')==Players.get_controller('p1'))
assert(Players.get_camera_controller('p1')~=nil)
assert(package.loaded['scripts/camera/main']==nil,'no legacy camera module required')
-- A late plugin load can lazily provision a camera for an existing player.
local before = Players.get_camera_controller('p2')
Players.Camera.PlayerControllers.p2=nil
assert(Players.get_camera_controller('p2')~=nil,'late-loaded camera provisioned')
assert(Players.get_camera_controller('p2')~=before,'new camera shares the registry')
local camera = Players.get_camera_controller('p1')
emit('tile_interaction',{player_id='p1',button=1})
assert(not camera.is_active,'liberation instance must prevent free camera')
local FreeCamera = require("scripts/ezlibs-custom/nebulous-liberations/liberations/free_camera")
function Net.is_player_in_widget(id) return widgets[id]==true end
function Net.is_player_battling(id) return battles[id]==true end
local mission={area_id=areas.p1,begin_started=true,player_sessions={p1={
    player={id="p1",is_battling=function()return false end},
    is_active=function(self)return areas.p1=="liberation_test" and not self.disconnected end,
}}}
local session=mission.player_sessions.p1
local gauge={visible=true,value=5}
function gauge:hide() self.visible=false end
function gauge:show() self.visible=true end
mission.points_gauges={p1=gauge}
local function arrow(direction,pid)
    for _,props in pairs(sprite_draws[pid or "p1"] or {}) do
        if props.anim_state=="CURSOR_"..string.upper(direction) then return props end
    end
end
local function check_gold(direction,a,r,g,b)
    local props=assert(arrow(direction))
    assert(props.color_mode==0 and props.opacity==255 and props.a==a and props.r==r and props.g==g and props.b==b,
        direction.." cursor palette mismatch")
end
local function idle_gold(direction)
    check_gold(direction,255,235,185,35)
end
local function active_gold(direction)
    local props=assert(arrow(direction))
    assert(props.color_mode==0 and props.a==255 and props.opacity==255
        and props.r>=250 and props.r<=255 and props.g>=210 and props.g<=245
        and props.b>=45 and props.b<=140 and props.r>props.g and props.g>props.b,
        direction.." cursor must remain brighter gold throughout its pulse")
end
-- Physical (480x320) coordinates of the outer tip edge, including
-- the black outline, derived from the original animation origins at 2x.
-- Odd sprite anchors intentionally center the even-width tip on the axis.
local function tip_position(direction)
    local props=assert(arrow(direction))
    assert(props.sx==2 and props.sy==2)
    if direction=="Up" then return props.x+1,props.y-14 end
    if direction=="Right" then return props.x,props.y+1 end
    if direction=="Down" then return props.x+1,props.y+16 end
    return props.x-18,props.y+1
end
local function check_tip(direction,inset)
    local x,y=tip_position(direction)
    if direction=="Up" then assert(x==240 and y==inset,"Up tip alignment: "..x..","..y.." expected inset "..inset)
    elseif direction=="Right" then assert(x==480-inset and y==160,"Right tip alignment: "..x..","..y.." expected inset "..inset)
    elseif direction=="Down" then assert(x==240 and y==320-inset,"Down tip alignment: "..x..","..y.." expected inset "..inset)
    else assert(x==inset and y==160,"Left tip alignment: "..x..","..y.." expected inset "..inset) end
end
local function cursor_count(pid)
    local n=0
    for id in pairs(sprite_draws[pid or "p1"] or {}) do
        if not id:match("^menu_hint_%d+_backdrop$") then n=n+1 end
    end
    return n
end
assert(not FreeCamera.handle(mission,session,'p1',0))
assert(Players.acquire_capture('p1','liberation:intro'))
assert(FreeCamera.handle(mission,session,'p1',1) and not camera.is_active)
Players.release_capture('p1','liberation:intro')
mission.updating=true
assert(FreeCamera.handle(mission,session,'p1',1) and not camera.is_active)
mission.updating=false
session.completed_turn=true
assert(FreeCamera.handle(mission,session,'p1',1) and not camera.is_active)
session.completed_turn=false
assert(FreeCamera.handle(mission,session,'p1',1) and camera.is_active)
assert(hud_hidden.p1 and not gauge.visible and cursor_count()==4)
local allocated,backdrops=0,0
for id,props in pairs(sprite_assets) do
    if id:match("^menu_hint_%d+_backdrop$") then
        assert(props.texture_path=="/server/assets/ezlibs-custom/nebulous-liberations/pulse-hint-strip.png")
        backdrops=backdrops+1
    else
        assert(props.texture_path=="/server/assets/net-games/cursors/bright_grayscale_text_cursor.png")
        assert(props.anim_path=="/server/assets/net-games/cursors/bright_grayscale_text_cursor.animation")
        allocated=allocated+1
    end
end
assert(backdrops==1,"expected one Free Cam hint backdrop")
assert(allocated==4,"four independent bright-atlas sprite allocations")
assert(not hud_hidden.p2 and cursor_count("p2")==0)
for _,name in ipairs({"Up","Right","Down","Left"}) do idle_gold(name);check_tip(name,6) end
assert(FreeCamera.handle(mission,session,'p1',1) and camera.is_active)
camera:_on_input_event('pressed',{action='ShoulderL'})
assert(camera.is_active,'activation guard')
emit('tick',{delta_time=0.3})
emit('tick',{delta_time=0.03})
local input=Players.get_input_controller("p1")
input:handle_raw_input({["Move Up"]=1,["Move Right"]=1})
emit('tick',{delta_time=.03})
check_gold("Up",255,255,245,140);check_gold("Right",255,255,245,140)
idle_gold("Left");idle_gold("Down")
check_tip("Up",0);check_tip("Right",0)
check_tip("Left",6);check_tip("Down",6)
local first_y=arrow("Up").y
local first_g=arrow("Up").g
local first_b=arrow("Up").b
for _=1,6 do
    emit('tick',{delta_time=.05})
    active_gold("Up");active_gold("Right")
end
assert(arrow("Up").y~=first_y and arrow("Up").g~=first_g and arrow("Up").b~=first_b,
    "slow bob and gold pulse with full alpha")
-- Opposite horizontal press before old Right release. Up continues,
-- old Right returns immediately to idle, Left brightens on the same tick.
input:handle_raw_input({["Move Left"]=1})
emit('tick',{delta_time=.01})
active_gold("Up");check_gold("Left",255,255,245,140);idle_gold("Right")
check_tip("Right",6);check_tip("Left",0)
input:handle_raw_input({["Move Up"]=3,["Move Right"]=3,["Move Left"]=3})
emit('tick',{delta_time=.01})
idle_gold("Up");idle_gold("Left")
for _,name in ipairs({"Up","Right","Down","Left"}) do check_tip(name,6) end
local draws=sprite_draw_count
for _=1,6 do emit('tick',{delta_time=.03}) end
assert(sprite_draw_count==draws,"idle arrows must not retransmit")
gauge.value=7
camera:_on_input_event('pressed',{action='Cancel'})
assert(not camera.is_active and not hud_hidden.p1 and gauge.visible and gauge.value==7)
assert(cursor_count()==0 and not next(sprite_assets))
assert(FreeCamera.handle(mission,session,'p1',1) and not camera.is_active)
emit('tick',{delta_time=0.3})
fail_sprite=true
assert(not FreeCamera.activate_survey(mission,"p1"))
assert(not camera.is_active and not hud_hidden.p1 and gauge.visible)
assert(cursor_count()==0 and not next(sprite_assets),"partial overlay cleanup")
fail_sprite=false
assert(FreeCamera.handle(mission,session,'p1',1) and camera.is_active)
emit('tick',{delta_time=0.3})
emit('tick',{delta_time=0.03})
camera:_on_input_event('pressed',{action='Cancel'})
assert(not camera.is_active)
assert(FreeCamera.handle(mission,session,'p1',1) and not camera.is_active)
emit('tick',{delta_time=0.3})
assert(FreeCamera.handle(mission,session,'p1',1) and camera.is_active)
FreeCamera.close_all(mission)
assert(not camera.is_active)
assert(Players.get_debug_state('p1').capture.input_lock.count==0)
-- Exercise every direction through the real overlay and UISafe. Test
-- exact peak/trough/rest positions and all intermediate quantized bobs,
-- proving that all four tips follow the same distance and never clip.
local Overlay=require("scripts/ezlibs-custom/nebulous-liberations/liberations/free_camera_overlay")
local palette_overlay=Overlay.new(mission,"p1")
assert(palette_overlay:open())
local names={"Up","Right","Down","Left"}
for _,name in ipairs(names) do
    palette_overlay:update(0,name)
    check_gold(name,255,255,245,140)
    check_tip(name,0)
    for _,other in ipairs(names) do
        if name~=other then idle_gold(other);check_tip(other,6) end
    end
    for step=1,16 do
        palette_overlay:update(.075,name)
        local pulse=.5+.5*math.cos(step*.075*2*math.pi/1.2)
        local x,y=tip_position(name)
        local inset=({Up=y,Right=480-x,Down=320-y,Left=x})[name]
        -- A floating-point tie may snap either way; allow either nearest pixel.
        assert(inset>=0 and inset<=6 and math.abs(inset-6*(1-pulse))<=.500001,
            name.." bob must remain on the same 6-pixel curve")
        check_tip(name,inset)
        active_gold(name)
        if step==8 then check_gold(name,255,250,210,45);check_tip(name,6) end
    end
    check_gold(name,255,255,245,140)
    check_tip(name,0)
    palette_overlay:update(0,nil)
    for _,other in ipairs(names) do idle_gold(other);check_tip(other,6) end
end
palette_overlay:update(0,"Down Right")
check_tip("Down",0);check_tip("Right",0)
check_tip("Up",6);check_tip("Left",6)
palette_overlay:update(.6,"Down Right")
check_tip("Down",6);check_tip("Right",6)
palette_overlay:update(.6,"Down Right")
check_tip("Down",0);check_tip("Right",0)
palette_overlay:close()
assert(cursor_count()==0 and gauge.visible)
print('Liberation free camera policy, gold palette and tip alignment tests passed')

-- A minigame may borrow the same camera from a live root and start at a
-- controlled piece instead of the player's physical position.
local root=assert(Players.begin("p1",{owner="liberation:commander",profile="minigame",camera="exclusive",hud="hidden"}))
assert(hud_hidden.p1)
local before_unlock=calls.unlock
local before_follow=calls.follow
assert(not Players.activate_free_camera("p1",Players.CameraMode.PlayerControlled,true),
    "an unrelated camera cannot steal the root")
assert(FreeCamera.activate_survey(mission,"p1",{
    parent=root,start_position={x=8.5,y=4.5,z=1},
}))
assert(hud_hidden.p1 and cursor_count()==4 and not gauge.visible)
assert(camera.input_session.parent==root and not root:is_current())
local position=camera:getPosition()
assert(position.x==8.5 and position.y==4.5 and position.z==1)
assert(Players.get_debug_state("p1").capture.input_lock.count==2)
emit("tick",{delta_time=.3})
camera:_on_input_event("pressed",{action="Cancel"})
assert(root:is_current() and not camera.is_active)
assert(hud_hidden.p1 and cursor_count()==0 and gauge.visible,"parent HUD lease must survive")
assert(calls.follow==before_follow+1 and calls.unlock==before_unlock,"full survey exit must track viewer and retain parent capture")
emit("tick",{delta_time=.3})
assert(Players.get_debug_state("p1").capture.input_lock.count==1)
assert(Players.activate_free_camera("p1",Players.CameraMode.PlayerControlled,true,{
    parent=root,start_position={x=3.5,y=3.5,z=0},
}))
root:close()
assert(not camera.is_active and Players.get_active("p1")==nil)
assert(Players.get_debug_state("p1").capture.input_lock.count==0)
print("PASS: nested free camera uses piece origin, returns root focus and preserves capture")

-- Exercise the real mission tick and real PlayerSession turn transition with
-- native APIs mocked. No extra virtual_input listener or raw input owner is
-- installed by the waiting policy.
local prefix="scripts/ezlibs-custom/nebulous-liberations/liberations/"
local function mock(name,t) package.loaded[name]=t end
local noop=function()end
local log=setmetatable({}, {__index=function()return noop end})
log.register_subsystem=function() return log end
mock("scripts/logger/logger",{register=function()return log end})
mock(prefix.."ability",{resolve_for_player=function()return {name="Guard"}end})
mock(prefix.."player_selection",{new=function()return {clear=noop}end})
for _,name in ipairs({"enemy","enemy_helpers","dark_hole_spawns","panel_encounters","loot","enemy_config","battle_scale","numbered_properties","enemy_templates","logger","camera_sequence","points_gauge","hp_indicators","panel_registry","guard_interception","guard_effect"}) do
    mock(prefix..name,{})
end
mock(prefix.."preloader",{prepare_player=noop,forget_player=noop})
mock("scripts/ezlibs-custom/nebulous-liberations/utils/paralyze_effect",{})
mock("scripts/ezlibs-custom/nebulous-liberations/utils/recover_effect",{})
mock("scripts/ezlibs-scripts/ezmemory",{})
mock("scripts/ezlibs-scripts/helpers",{})
Net.set_player_emote=noop
Async={
    sleep=function()return true end,
    await=function(v)return v end,
    promisify=function(co)local ok,v=coroutine.resume(co);assert(ok,v);assert(coroutine.status(co)=="dead");return v end,
}
local Mission=require(prefix.."instance")
local Session=require(prefix.."player_session")
areas.p2=areas.p1
local m=setmetatable({area_id=areas.p1,begin_started=true,ready_count=0,phase=1,
    players={},player_sessions={},catalog_spawn_entries={},emote_timer=1,enemies={},dark_holes={}},
    {__index=Mission})
for _,id in ipairs({"p1","p2"}) do
    local p={id=id,x=1,y=2,z=0,is_battling=function(self)return self.battling==true end}
    m.players[#m.players+1]=p
    m.player_sessions[id]=Session:new(m,p)
end
local p,q=m.player_sessions.p1,m.player_sessions.p2
local function frame(dt)dt=dt or .1;emit("tick",{delta_time=dt});m:on_tick(dt)end
local function raw(name,state)emit("virtual_input",{player_id="p1",events={{name=name,state=state}}})end
local function press(name)raw(name,1);frame();raw(name,3);frame()end
local function count()return Players.get_debug_state("p1").capture.input_lock.count end
local function arm()frame(.3);frame(.3)end
-- Complete a real action while L is held from an earlier context.
raw("Shoulder L",1)
q.player.battling=true;battles.p2=true
p:complete_turn()
assert(p.completed_turn and m.ready_count==1 and count()==1 and locked.p1)
local waiting_unlocks=calls.unlock
frame()
assert(not camera.is_active,"stale L must not open on battle completion")
raw("Shoulder L",2);frame()
assert(not camera.is_active,"held L is not a fresh press")
raw("Shoulder L",3);frame()
-- Native tile interaction is not needed, and cannot bypass the edge guard.
m:handle_tile_interaction("p1",1,2,0,1)
assert(not camera.is_active)
widgets.p1=true;press("Shoulder L");widgets.p1=false;frame()
assert(not camera.is_active,"widget press must not be queued")
battles.p1=true;press("Shoulder L");battles.p1=false;frame()
assert(not camera.is_active,"native battle press must not be queued")
p.player.battling=true;press("Shoulder L");p.player.battling=false;frame()
assert(not camera.is_active,"pending battle exit must prevent camera")
Players.acquire_capture("p1","liberation:loot")
press("Shoulder L")
assert(not camera.is_active and count()==2)
Players.release_capture("p1","liberation:loot")
local other=assert(Players.begin("p1",{owner="unrelated_menu",profile="menu"}))
press("Shoulder L")
assert(not camera.is_active and other:is_current())
other:close();arm()
assert(count()==1)
press("Shoulder L")
assert(camera.is_active and count()==2 and p.completed_turn and m.ready_count==1)
arm()
local move_before=calls.move
raw("UI Right",1);frame();frame();raw("UI Right",3);frame()
assert(calls.move>move_before,"waiting camera receives directional input")
press("Cancel");arm()
assert(not camera.is_active and count()==1 and locked.p1 and calls.unlock==waiting_unlocks)
assert(p.completed_turn and m.ready_count==1)
-- A cannot start a second turn when the camera is closed either.
p.player.select_mission_option=function()error("completed player opened a panel menu")end
m:handle_tile_interaction("p1",1,2,0,0)
m:handle_object_interaction("p1",1,0)
assert(count()==1 and m.ready_count==1)
-- Still waiting while a teammate is selecting/looting, not only fighting.
q.player.battling=false;battles.p2=false
press("Shoulder L");arm()
assert(camera.is_active)
press("Cancel");arm()
assert(not camera.is_active and count()==1 and locked.p1)
-- Enemy death and panel-unlock cinematics borrow the whole team's view;
-- overlapping suspensions must not let a camera reopen too soon.
press("Shoulder L")
assert(camera.is_active)
local resume_one=FreeCamera.suspend(m)
local resume_two=FreeCamera.suspend(m)
assert(not camera.is_active and count()==1)
arm();press("Shoulder L")
assert(not camera.is_active)
resume_one();resume_one();press("Shoulder L")
assert(not camera.is_active)
resume_two();press("Shoulder L")
assert(camera.is_active)
-- The actual enemy death sequence yields the survey before its first camera
-- command; a press during its shared cutscene has no deferred effect.
package.loaded[prefix.."enemy"]=nil
mock(prefix.."enemy_actor",{live=function(e)return e.alive end})
mock(prefix.."hp_indicators",{remove_enemy=noop})
mock("scripts/ezlibs-custom/nebulous-liberations/utils/exploding_effect",{
    new=function()return {remove=noop}end,
})
local destroyed={id="bot",x=4,y=3,z=0,alive=true,get_death_message=function()return nil end}
m.enemies={destroyed}
local old_slide=Net.slide_player_camera
local pan_count=0
Net.slide_player_camera=function(id,...)
    assert(not camera.is_active,"shared death cinematic must own camera first")
    pan_count=pan_count+1
    old_slide(id,...)
end
Net.remove_bot=function(id)assert(id=="bot");destroyed.alive=false end
local old_sleep=Async.sleep
local pressed_during_cinematic=false
Async.sleep=function()
    if not pressed_during_cinematic then
        pressed_during_cinematic=true
        press("Shoulder L")
        assert(not camera.is_active)
    end
    return true
end
require(prefix.."enemy").destroy(m,destroyed)
Async.sleep=old_sleep;Net.slide_player_camera=old_slide
assert(pan_count>0 and not destroyed.alive and #m.enemies==0 and count()==1)
assert((m.free_camera_suspensions or 0)==0 and not camera.is_active)
press("Shoulder L");assert(camera.is_active)
-- The last teammate completing immediately takes the view back for the
-- enemy phase, then restores normal movement only when give_turn executes.
q:complete_turn()
assert(m.ready_count==2 and camera.is_active)
frame()
assert(not camera.is_active and not p.completed_turn and not q.completed_turn
    and m.phase==2 and m.ready_count==0 and count()==0 and not locked.p1 and not locked.p2)
-- No stranded root or stale press across phases.
assert(not Players.get_active("p1") and not Players.get_input_controller("p1"):get_input_owner())
arm();p:complete_turn();press("Shoulder L");assert(camera.is_active)
FreeCamera.finish(m);assert(not camera.is_active and count()==1)
arm();press("Shoulder L");assert(not camera.is_active)
Players.release_capture("p1","liberation:turn")
assert(count()==0)
-- Finishing solo or after everyone else completed gives no survey window.
m.free_camera_finished=nil
p.completed_turn=true;q.completed_turn=true
Players.acquire_capture("p1","liberation:turn")
FreeCamera.arm_waiting("p1")
raw("Shoulder L",1);FreeCamera.poll_waiting(m,p,"p1")
assert(not camera.is_active)
raw("Shoulder L",3)
Players.release_capture("p1","liberation:turn")
assert(count()==0)
print("PASS: real turn completion, virtual L waiting survey, shared lock, cinematic handoff, last-ready enemy phase and next turn")

-- A native error while updating an already visible arrow also closes the
-- session instead of leaving the player with no HUD or input.
areas.p1="liberation_test"
gauge.visible=true
assert(FreeCamera.activate_survey(mission,"p1"))
emit("tick",{delta_time=.3})
fail_sprite=true
Players.get_input_controller("p1"):handle_raw_input({["Move Down"]=1})
emit("tick",{delta_time=.05})
assert(not camera.is_active and not hud_hidden.p1 and gauge.visible and cursor_count()==0)
fail_sprite=false
Players.get_input_controller("p1"):handle_raw_input({["Move Down"]=3})
-- Area transfer / leave must erase this view and not redraw old mission UI.
areas.p1="liberation_test"
gauge.visible=true
assert(FreeCamera.activate_survey(mission,"p1"))
assert(hud_hidden.p1 and cursor_count()==4 and not gauge.visible)
areas.p1="normal_area"
emit("player_area_transfer",{player_id="p1"})
assert(not camera.is_active and not hud_hidden.p1 and cursor_count()==0)
assert(not gauge.visible,"old mission gauge redrawn after transfer")
print("PASS: survey HUD ownership, live diagonal/reversal cues, pulse/bob, cleanup, and transfer")

-- Losing the connection closes the active child, erases its own sprites and
-- does not redraw its old gauge; the other player has no survey resources.
areas.p1="liberation_test";gauge.visible=true
assert(FreeCamera.activate_survey(mission,"p1"))
areas.p1=nil
emit("player_disconnect",{player_id="p1"})
assert(cursor_count()==0 and not next(sprite_assets) and not gauge.visible)
assert(not Players.get_active("p1") and not hud_hidden.p2)
print("PASS: survey render-error and disconnect cleanup")
