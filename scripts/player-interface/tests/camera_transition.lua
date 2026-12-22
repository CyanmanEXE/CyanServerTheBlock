-- Run at server root: texlua scripts/player-interface/tests/camera_transition.lua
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
function Net.move_player_camera(pid,x,y,z,duration)
    calls.move=calls.move+1
    calls.last_move={player_id=pid,x=x,y=y,z=z,duration=duration}
end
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

-- Direction priority and duration changes are scoped to manual free camera.
assert(Players.activate_free_camera('p1',Players.CameraMode.PlayerControlled,true))
input:handle_raw_input({['Move Right']=3})
emit('tick',{delta_time=.21})
local function send(raw)
    input:handle_raw_input(raw)
end
local function step(dt, dx, dy, duration)
    local last = camera:getPosition()
    local count = calls.move
    local slides = calls.slide
    emit('tick',{delta_time=dt})
    local pos = camera:getPosition()
    assert(math.abs(pos.x-last.x-dx)<.000001 and math.abs(pos.y-last.y-dy)<.000001,
        'unexpected movement delta: '..(pos.x-last.x)..', '..(pos.y-last.y))
    if dx==0 and dy==0 then
        assert(calls.move==count, 'neutral input issued a move')
    else
        assert(calls.move==count+1 and calls.slide==slides, 'one direct move per tick')
        assert(math.abs(calls.last_move.duration-duration)<.000001, 'unexpected camera command duration')
    end
    assert(not camera:hasPendingMove(), 'manual step left pending motion')
end
send({['Move Left']=1})
step(.02,-.05,.05,0)
step(.02,-.05,.05,.02)
-- Press Right before Left has released: do not pause/cancel on free cam.
send({['Move Right']=1})
step(.02,.05,-.05,0)
local owner=camera.input_session.state.owner
assert(input:get_active_direction(owner)==nil, 'generic direction must still cancel opposites')
assert(input:get_camera_direction('other_owner')==nil, 'camera respects input ownership')
local snapshot=input:get_physical_input_snapshot(owner)
assert(snapshot.held.Left and snapshot.held.Right, 'menu physical snapshot changed')
send({['UI Left']=2})
step(.02,.05,-.05,.02) -- old held alias must not win again
send({['Move Right']=3})
step(.02,-.05,.05,0) -- genuinely held previous direction resumes
send({['UI Left']=3})
step(.02,0,0)
-- Same-packet opposite presses are deterministic and neutral on that axis.
send({['Move Right']=1,['Move Left']=1})
step(.02,0,0)
send({['Move Up']=1})
step(.02,-.1,-.1,0)
send({['Move Down']=1})
step(.02,.1,.1,0)
send({['UI Right']=3})
local diag=.1*2/math.sqrt(5)
step(.02,0,diag,0)
send({['Move Down']=3,['Move Up']=3,['Move Left']=3})
step(.02,0,0)

-- Normalize the eight screen directions (2:1 isometric projection) without
-- changing the established cardinal baseline or losing time-based movement.
local vectors={
    {'Up',-1,-1}, {'Down',1,1}, {'Left',-.5,.5}, {'Right',.5,-.5},
    {'UpLeft',-2/math.sqrt(5),0}, {'UpRight',0,-2/math.sqrt(5)},
    {'DownLeft',0,2/math.sqrt(5)}, {'DownRight',2/math.sqrt(5),0}
}
for _,v in ipairs(vectors) do
    local raw={}
    for _,axis in ipairs({'Up','Down','Left','Right'}) do
        raw['Move '..axis]=v[1]:find(axis,1,true) and 1 or 3
    end
    send(raw)
    local dx, dy=v[2]*.1,v[3]*.1
    local screen_x, screen_y=32*(dx-dy),16*(dx+dy)
    assert(math.abs(math.sqrt(screen_x^2+screen_y^2)-3.2)<.000001)
    step(.02,dx,dy,0)
    send({['Move Up']=3,['Move Down']=3,['Move Left']=3,['Move Right']=3})
    step(.02,0,0)
end
send({['Move Right']=1})
step(.5,.1875,-.1875,0) -- old 75ms cap still prevents catch-up jumps
step(.05,.125,-.125,.03)
send({['Move Right']=3})
step(.02,0,0)

-- A scripted slide (when explicitly requested) remains separate, and manual
-- direction does not interrupt it or replay multiple ticks of displacement.
assert(camera:slideTo(10,20,0,.10))
send({['Move Left']=1})
local count=calls.move
emit('tick',{delta_time=.04})
assert(calls.move==count and camera:hasPendingMove())
emit('tick',{delta_time=.06})
assert(not camera:hasPendingMove() and calls.move==count+1)
assert(calls.last_move.duration==0, 'first movement after slide must start fresh')
send({['Move Left']=3})
assert(camera:deactivate(false))
assert(input.camera_axis_press_order==nil, 'camera recency leaked across exit')
print('Free camera direction priority, normalized speed, duration, and script isolation passed')
