-- Run at server root: texlua scripts/player-interface/tests/unified.lua
-- Isolated ONB Net mock validating single-entry initialization, camera
-- activation guards, input session lifetime, and the shared input registry.
package.path = './?.lua;./?/init.lua;' .. package.path
local events = {}
local calls = {lock=0,unlock=0,follow=0,move=0,slide=0}
local areas = {p1='liberation_test', p2='normal_area'}
Net = {}
function Net:on(name,fn)
    events[name] = events[name] or {}
    events[name][#events[name] + 1] = fn
end
local function emit(name,data)
    for _,fn in ipairs(events[name] or {}) do fn(data or {}) end
end
function Net.lock_player_input(pid) calls.lock=calls.lock+1 end
function Net.unlock_player_input(pid) calls.unlock=calls.unlock+1 end
function Net.unlock_player_camera(pid) end
function Net.track_with_player_camera(pid) calls.follow=calls.follow+1 end
function Net.move_player_camera(pid,x,y,z) calls.move=calls.move+1 end
function Net.slide_player_camera(pid,x,y,z,duration) calls.slide=calls.slide+1 end
function Net.toggle_player_hud(pid) end
function Net.get_player_position(pid) return {x=1,y=2,z=0} end
function Net.get_player_area(pid) return areas[pid] end
function Net.is_player(pid) return areas[pid]~=nil end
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
function Net.is_player_in_widget() return false end
function Net.is_player_battling() return false end
local mission={area_id=areas.p1,begin_started=true,player_sessions={p1={}}}
local session=mission.player_sessions.p1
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
assert(FreeCamera.handle(mission,session,'p1',1) and camera.is_active)
camera:_on_input_event('pressed',{action='ShoulderL'})
assert(camera.is_active,'activation guard')
emit('tick',{delta_time=0.3})
emit('tick',{delta_time=0.03})
camera:_on_input_event('pressed',{action='ShoulderL'})
assert(not camera.is_active)
assert(FreeCamera.handle(mission,session,'p1',1) and not camera.is_active)
emit('tick',{delta_time=0.3})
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
print('Liberation free camera policy tests passed')

-- A minigame may borrow the same camera from a live root and start at a
-- controlled piece instead of the player's physical position.
local root=assert(Players.begin("p1",{owner="liberation:commander",profile="minigame",camera="exclusive"}))
local before_unlock=calls.unlock
local before_follow=calls.follow
assert(not Players.activate_free_camera("p1",Players.CameraMode.PlayerControlled,true),
    "an unrelated camera cannot steal the root")
assert(Players.activate_free_camera("p1",Players.CameraMode.PlayerControlled,true,{
    parent=root,start_position={x=8.5,y=4.5,z=1},
}))
assert(camera.input_session.parent==root and not root:is_current())
local position=camera:getPosition()
assert(position.x==8.5 and position.y==4.5 and position.z==1)
assert(Players.get_debug_state("p1").capture.input_lock.count==2)
emit("tick",{delta_time=.3})
camera:_on_input_event("pressed",{action="Cancel"})
assert(root:is_current() and not camera.is_active)
assert(calls.follow==before_follow and calls.unlock==before_unlock)
emit("tick",{delta_time=.3})
assert(Players.get_debug_state("p1").capture.input_lock.count==1)
assert(Players.activate_free_camera("p1",Players.CameraMode.PlayerControlled,true,{
    parent=root,start_position={x=3.5,y=3.5,z=0},
}))
root:close()
assert(not camera.is_active and Players.get_active("p1")==nil)
assert(Players.get_debug_state("p1").capture.input_lock.count==0)
print("PASS: nested free camera uses piece origin, returns root focus and preserves capture")
