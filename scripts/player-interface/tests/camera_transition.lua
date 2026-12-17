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
assert(Players.enable_overworld_camera())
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
areas.p1='footbomb_p1_123'
emit('tile_interaction',{player_id='p1',button=1})
assert(not camera.is_active,'footbomb instance must prevent free camera')
areas.p1='normal_area'
local ctx=assert(Players.begin('p1',{owner='test_menu',profile='menu'}))
assert(calls.lock==1,'managed input lock acquired')
emit('tile_interaction',{player_id='p1',button=1})
assert(not camera.is_active,'menu focus must prevent camera activation')
ctx:close()
assert(calls.unlock==1,'managed input lock released')
emit('tile_interaction',{player_id='p1',button=1})
assert(camera.is_active,'free camera activates after menu closes')
assert(Players.is_free_camera_active('p1'))
assert(calls.lock==2,'free camera owns engine lock')
assert(Players.get_controller('p1'):get_input_owner()~=nil,'free camera owns logical focus')
assert(Players.deactivate_free_camera('p1',false))
assert(not camera.is_active and calls.unlock==2,'free camera releases its lock')
areas.p1='liberation_test'
assert(Players.activate_free_camera('p1',Players.CameraMode.PlayerControlled,true))
assert(camera.activation_settle_seconds==.2 and camera.deactivation_settle_seconds==.2)
local input=Players.get_controller('p1')
input:handle_raw_input({{name='Move Right',state=1}})
local before=calls.move
emit('tick',{delta_time=.19})
assert(camera.settle_remaining>0)
emit('tick',{delta_time=.02})
assert(camera.settle_remaining==0)
emit('tick',{delta_time=.03})
assert(calls.move==before,'held direction leaked through activation')
input:handle_raw_input({{name='Move Up',state=1}})
emit('tick',{delta_time=.03})
assert(calls.move==before+1,'unrelated axis must move despite held Right')
input:handle_raw_input({{name='Move Up',state=3}})
input:handle_raw_input({{name='Move Right',state=3}})
emit('tick',{delta_time=.03})
before=calls.move
input:handle_raw_input({{name='Move Right',state=1}})
emit('tick',{delta_time=.03})
assert(calls.move==before+1,'fresh direction did not move')
local pos=camera:getPosition()
emit('tick',{delta_time=.06})
local nextpos=camera:getPosition()
assert(math.abs(nextpos.x-pos.x-.15)<.00001,'delta time movement')
input:handle_raw_input({{name='Move Right',state=3}})
emit('tick',{delta_time=.03})
assert(calls.move==before+2,'release must stop movement')
camera:_on_input_event('pressed',{action='Cancel'})
assert(not camera.is_active and camera.exit_remaining>0)
assert(not Players.activate_free_camera('p1',Players.CameraMode.PlayerControlled,true))
emit('tick',{delta_time=.3})
assert(camera.exit_remaining==0)
assert(Players.get_debug_state('p1').capture.input_lock.count==0)
print('Camera transition and time-based movement tests passed')

areas.p1='normal_area'
assert(Players.activate_free_camera('p1',Players.CameraMode.PlayerControlled,true))
emit('tick',{delta_time=.21})
local slides=calls.slide
local moves=calls.move
input:handle_raw_input({{name='Move Right',state=1}})
for i=1,20 do emit('tick',{delta_time=.05}) end
assert(calls.move==moves+20,'overworld moves every tick')
assert(calls.slide==slides,'no free camera slides')
input:handle_raw_input({{name='Move Right',state=3}})
emit('tick',{delta_time=.05})
assert(calls.move==moves+20,'release stops new commands')
assert(not camera:hasPendingMove())
print('Unified overworld movement passed')

local count=#events.tick
assert(dofile('scripts/player-interface/camera/events.lua')==Players.Camera)
assert(#events.tick==count,'bootstrap must not register duplicate tick listeners')
input:handle_raw_input({{name='Move Right',state=1}})
local token={delta_time=.04}
local before=calls.move
emit('tick',token)
emit('tick',token)
assert(calls.move==before+1,'same tick event must not move twice')
for i=1,60 do emit('tick',{delta_time=.04}) end
assert(camera:deactivate(false))
print('Duplicate registration and tick protection passed')
