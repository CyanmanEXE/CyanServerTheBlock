local Suppression=require("scripts/player-interface/resources/ui-suppression")
local PlayerControl = require("scripts/player-interface/control")
local CameraFocus = require("scripts/player-interface/camera-focus")
-- camera-controller.lua
-- Unified camera controller with mode-based input handling.
-- Subscribes to the shared per-player InputController's emitter.
--
-- PlayerControlled motion samples physical direction once per tick. Custom
-- input handlers retain their own repeat policy; managed ownership ensures
-- it never overwrites another consumer's policy.

local InputSystem = require("scripts/player-interface/input/api")
local PredefinedEnums = require("scripts/enum/predefined-enums")
local CameraMode = PredefinedEnums.CameraMode

local CameraController = {}
-- Temporary testing diagnostics, using the existing PlayerControl streams.
CameraController.DIAGNOSTICS = false
local logger, combined
local ok, shared = pcall(require, "scripts/logger/logger")
if ok then
    local registered, err = pcall(function()
        combined = shared.register("player_control", {console=false})
        logger = combined:register_subsystem("camera", {console=false})
    end)
    if not registered then print("[CAM] logger registration failed: "..tostring(err)) end
else print("[CAM] logger unavailable: "..tostring(shared)) end
local function log(message, data)
    if logger then
        local success, err = pcall(function()
            logger:debug_data(message, data)
            local a=logger:flush()
            local b=combined:flush()
            if not a or not b then print("[CAM] shared logger flush deferred or failed") end
        end)
        if not success then print("[CAM] logging failed: "..tostring(err)) end
    else print("[CAM] "..message.." area="..tostring(data.area)) end
end
local function camera_area(self)
    if type(Net.get_player_area) ~= "function" then return "unknown" end
    local ok, area = pcall(Net.get_player_area, self.player_id)
    return ok and tostring(area) or "unknown"
end
local function report(self, force)
    local t = self._timing
    if not t or t.ticks == 0 or (not force and t.elapsed < 2) then return end
    log("camera movement timing", {area=camera_area(self),player_id=self.player_id,
        session_id=self.input_session and self.input_session.id,
        interpolation="move",
        avg_api_cpu_ms=t.commands>0 and 1000*t.api_cpu/t.commands or 0,
        max_api_cpu_ms=1000*t.api_max,
        ticks=t.ticks, elapsed_seconds=t.elapsed, avg_tick_ms=1000*t.elapsed/t.ticks,
        max_tick_ms=1000*t.max, commands=t.commands,
        commands_per_sec=t.elapsed>0 and t.commands/t.elapsed or 0,
        max_command_gap_ms=1000*t.max_gap, focus_blocked=t.blocked,
        pending_slide_ticks=t.pending, errors=t.errors, duplicate_ticks=t.duplicates,
        managed_tick_listener_count=self._tick_listener_count or 0})
    self._timing=nil
end
local function sample(self, dt)
    if not (self.debug_timing or CameraController.DIAGNOSTICS) then return end
    local t=self._timing or {elapsed=0,ticks=0,max=0,commands=0,blocked=0,errors=0,pending=0,duplicates=0,max_gap=0,api_cpu=0,api_max=0}
    self._timing=t
    t.elapsed=t.elapsed+dt; t.ticks=t.ticks+1; t.max=math.max(t.max,dt)
    self._command_clock=(self._command_clock or 0)+dt
end

CameraController.DEBUG = false

-- Movement constants
local X_CAMERA_ADJUST = 0.15
local Y_CAMERA_ADJUST = 0.15

-- Default repeat cadence the camera installs while active. Override per
-- controller via `opts.first_repeat_delay` / `opts.repeat_delay` on new().
local DEFAULT_CAMERA_FIRST_REPEAT_DELAY = 0.03
local DEFAULT_CAMERA_REPEAT_DELAY = 0.03

-- Canonical direction action names emitted by InputController.
local CAMERA_DIRECTIONS = {
    "Left", "Right", "Up", "Down",
    "UpLeft", "UpRight", "DownLeft", "DownRight",
}

local function dbg(...)
    if CameraController.DEBUG then
        print("[CAM]", ...)
    end
end

-- --------------------------------------------------------------------------
-- Default direction-driven movement.
-- --------------------------------------------------------------------------
local function handle_player_controlled_movement(self, dt)
    if not self.input then
        dbg("movement: no input controller bound")
        return
    end

    if not self:has_input_control() then return end
    local manual = self.mode == CameraMode.PlayerControlled
    local owner = self.input_session.state.owner
    local d
    if manual then d = self.input:get_camera_direction(owner)
    else d = self.input:get_active_direction(owner) end
    dbg("movement: dir=", tostring(d),
        "release_required=", tostring(self.input.release_required[d]))

    if not d then
        self._last_manual_direction = nil
        return
    end
    if self.mode ~= CameraMode.PlayerControlled and self.input.release_required[d] then
        dbg("movement: gated by require_release, skipping")
        return
    end

    -- In the 2:1 isometric projection the world-axis directions (screen
    -- diagonals) travel sqrt(5)/2 as many screen pixels per step as the
    -- cardinal directions. Keep the existing cardinal speed and normalize
    -- only PlayerControlled diagonals, not custom/scripted movement.
    local diagonal = d == "UpLeft" or d == "UpRight" or d == "DownLeft" or d == "DownRight"
    local factor = manual and diagonal and (2 / math.sqrt(5)) or 1
    local X_CAMERA_ADJUST = self.movement_speed * dt * factor
    local Y_CAMERA_ADJUST = self.movement_speed * dt * factor
    local new_x = self.current_position.x
    local new_y = self.current_position.y
    local moved = false

    if d == "UpLeft" then
        new_x = self.current_position.x - X_CAMERA_ADJUST
        new_y = self.current_position.y
        moved = true
    elseif d == "DownLeft" then
        new_x = self.current_position.x
        new_y = self.current_position.y + Y_CAMERA_ADJUST
        moved = true
    elseif d == "DownRight" then
        new_x = self.current_position.x + X_CAMERA_ADJUST
        new_y = self.current_position.y
        moved = true
    elseif d == "UpRight" then
        new_x = self.current_position.x
        new_y = self.current_position.y - Y_CAMERA_ADJUST
        moved = true
    elseif d == "Down" then
        new_x = self.current_position.x + Y_CAMERA_ADJUST
        new_y = self.current_position.y + Y_CAMERA_ADJUST
        moved = true
    elseif d == "Up" then
        new_x = self.current_position.x - Y_CAMERA_ADJUST
        new_y = self.current_position.y - Y_CAMERA_ADJUST
        moved = true
    elseif d == "Left" then
        new_x = self.current_position.x - (X_CAMERA_ADJUST / 2)
        new_y = self.current_position.y + (Y_CAMERA_ADJUST / 2)
        moved = true
    elseif d == "Right" then
        new_x = self.current_position.x + (X_CAMERA_ADJUST / 2)
        new_y = self.current_position.y - (Y_CAMERA_ADJUST / 2)
        moved = true
    end

    if moved then
        dbg("movement: moveTo", new_x, new_y, self.current_position.z)
        local started = self._timing and os.clock()
        -- Preserve the direct move path (no slides or queued targets). On
        -- a new direction send a zero-duration target immediately. While
        -- holding a direction, never request more duration than this tick.
        local duration = self.interpolation_seconds
        if manual then
            duration = d == self._last_manual_direction and math.min(duration, dt) or 0
        end
        local ok = self:moveTo(new_x, new_y, self.current_position.z, duration)
        if manual then self._last_manual_direction = ok and d or nil end
        if started and self._timing then
            local elapsed = math.max(0, os.clock()-started)
            self._timing.api_cpu=self._timing.api_cpu+elapsed
            self._timing.api_max=math.max(self._timing.api_max,elapsed)
        end
        if self._timing then
            if ok then
                local t=self._timing
                t.commands=t.commands+1
                if self._last_command then t.max_gap=math.max(t.max_gap,self._command_clock-self._last_command) end
                self._last_command=self._command_clock
            else self._timing.errors=self._timing.errors+1 end
        end
    else
        dbg("movement: unknown direction", tostring(d))
    end
end

local function emitter_off(emitter, event, cb)
    if type(emitter.off) == "function" then
        emitter:off(event, cb)
    elseif type(emitter.removeListener) == "function" then
        emitter:removeListener(event, cb)
    elseif type(emitter.remove) == "function" then
        emitter:remove(event, cb)
    else
        dbg("emitter_off: no removal method on emitter for", event)
    end
end

-- --------------------------------------------------------------------------
-- Constructor
-- --------------------------------------------------------------------------
function CameraController:new(player_id, opts)
    opts = opts or {}
    local mode = opts.mode or CameraMode.PlayerControlled
    assert(CameraMode:isValid(mode), "Invalid CameraMode for controller")

    local input = opts.input
        or InputSystem.get_controller(player_id)
        or InputSystem.create_controller(player_id)

    -- Per-camera repeat cadence. Independent from the shared controller's
    -- configured defaults; applied on activate and restored on deactivate.
    local cam_first = tonumber(opts.first_repeat_delay) or DEFAULT_CAMERA_FIRST_REPEAT_DELAY
    local cam_repeat = tonumber(opts.repeat_delay) or DEFAULT_CAMERA_REPEAT_DELAY
    if cam_first < 0 then cam_first = 0 end
    if cam_repeat < 0 then cam_repeat = 0 end

    dbg("new: player=", tostring(player_id),
        "mode=", tostring(CameraMode:getName(mode)),
        "input_instance=", tostring(input),
        "input_owner=", tostring(input and input:get_input_owner()),
        "input_ctrl=", tostring(input ~= nil),
        "first_repeat=", cam_first,
        "repeat=", cam_repeat)

    local controller = {
        player_id = player_id,
        input = input,
        mode = mode,
        custom_handlers = opts.custom_handlers or nil,
        is_active = false,
        input_locked = false,
        input_session = nil,
        keep_player_input_locked = opts.keep_player_input_locked or false,
        current_position = { x = 0, y = 0, z = 100 },
        pending_position = nil,
        pending_seconds = 0,
        camera_color = { r = 255, g = 255, b = 255, a = 0 },
        camera_first_repeat_delay = cam_first,
        camera_repeat_delay = cam_repeat,
        movement_speed = math.max(0, tonumber(opts.movement_speed) or 5),
        interpolation_seconds = math.max(0, tonumber(opts.interpolation_seconds) or 0.03),
        activation_settle_seconds = math.max(0, tonumber(opts.activation_settle_seconds) or 0.20),
        deactivation_settle_seconds = math.max(0, tonumber(opts.deactivation_settle_seconds) or 0.20),
        settle_remaining = 0,
        exit_remaining = 0,
        debug_timing = opts.debug_timing == true,
        _input_bound = false,
        _activating = false,
        _handler_pressed  = nil,
        _handler_released = nil,
        _handler_repeat   = nil,
    }

    setmetatable(controller, self)
    self.__index = self

    -- Logical input focus is coordinated by PlayerControl rather than a
    -- second direct claim on the InputController.
    return controller
end

-- --------------------------------------------------------------------------
-- Input binding
-- --------------------------------------------------------------------------
function CameraController:_bind_input()
    if self._input_bound or not self.input then
        dbg("_bind_input: skip (bound=", tostring(self._input_bound),
            "input=", tostring(self.input ~= nil), ")")
        return
    end
    self._input_bound = true
    dbg("_bind_input: binding to InputController for player", tostring(self.player_id))

    local function make_handler(kind)
        return function(ev)
            if ev and ev.player_id and ev.player_id ~= self.player_id then
                return
            end
            self:_on_input_event(kind, ev or {})
        end
    end

    self._handler_pressed  = make_handler("pressed")
    self._handler_released = make_handler("released")
    self._handler_repeat   = make_handler("repeat")

    self.input:on("button_pressed",  self._handler_pressed)
    self.input:on("button_released", self._handler_released)
    self.input:on("button_repeat",   self._handler_repeat)
end

function CameraController:_unbind_input()
    if not self._input_bound or not self.input then return end
    self._input_bound = false
    dbg("_unbind_input: player", tostring(self.player_id))

    emitter_off(self.input, "button_pressed",  self._handler_pressed)
    emitter_off(self.input, "button_released", self._handler_released)
    emitter_off(self.input, "button_repeat",   self._handler_repeat)

    self._handler_pressed  = nil
    self._handler_released = nil
    self._handler_repeat   = nil
end

-- --------------------------------------------------------------------------
-- Repeat cadence override
-- --------------------------------------------------------------------------
function CameraController:_apply_repeat_delays()
    if self.input_session then
        return self.input_session:set_repeat_delays(
            self.camera_first_repeat_delay, self.camera_repeat_delay)
    end
    return false
end

function CameraController:_restore_repeat_delays()
    -- The session releases its owner-scoped cadence automatically. Restoring
    -- defaults here would overwrite the new menu/minigame's policy.
    return true
end

function CameraController:set_camera_repeat_delays(first_repeat_delay, repeat_delay)
    if first_repeat_delay ~= nil then
        local n=tonumber(first_repeat_delay)
        if n and n>=0 then self.camera_first_repeat_delay=n end
    end
    if repeat_delay ~= nil then
        local n=tonumber(repeat_delay)
        if n and n>=0 then self.camera_repeat_delay=n end
    end
    if self.is_active and self.mode==CameraMode.Custom and self.custom_handlers and self.custom_handlers.onInput then self:_apply_repeat_delays() end
end

function CameraController:has_input_control()
    return self.input_session ~= nil and self.input_session:is_current()
end

-- --------------------------------------------------------------------------
-- Input event handling
-- --------------------------------------------------------------------------
function CameraController:_on_input_event(kind, ev)
    -- Check both activity and ownership before handling *any* action. In the
    -- previous ordering, Cancel deactivated the camera even while it was
    -- inactive and another system owned the shared input controller.
    if not self.is_active or not self.input or not self:has_input_control() then
        return
    end

    dbg("_on_input_event: kind=", kind,
        "action=", tostring(ev.action),
        "is_active=", tostring(self.is_active),
        "mode=", tostring(CameraMode:getName(self.mode)),
        "pending=", tostring(self:hasPendingMove()))

    if self.settle_remaining > 0 then return end
    -- Opt-in shoulder action. Only the direct child opened synchronously
    -- by this callback may borrow input while the camera retains its lease.
    if kind=="pressed" and ev.action=="ShoulderL" and self.mode==CameraMode.PlayerControlled
        and self._shoulder_action then
        self._opening_focus_child=true
        local ok,err=pcall(self._shoulder_action,self)
        self._opening_focus_child=nil
        if not ok then
            log("free camera shoulder action failed",{player_id=self.player_id,error=tostring(err)})
            self:deactivate(false)
        end
        return
    end
    if kind == "pressed" and (ev.action == "Cancel"
        or (ev.action == "ShoulderL" and self.mode == CameraMode.PlayerControlled)) then
        dbg("_on_input_event: Exit button pressed -> deactivate")
        self:deactivate(false, true)
        return
    end

    if self:hasPendingMove() then
        dbg("_on_input_event: pending move, ignoring")
        return
    end

    -- Custom mode with a handler: dispatch to the handler and let it decide.
    if self.mode == CameraMode.Custom and self.custom_handlers and self.custom_handlers.onInput then
        self.custom_handlers.onInput(self)
        return
    end

    if self.mode == CameraMode.MiniMap or self.mode == CameraMode.ServerControlled then
        return
    end

    -- Direction state is sampled by tick(), not input repeats.

end

-- Legacy entry point.
function CameraController:handle_input()
    if not self.is_active or not self.input or not self:has_input_control() then return end
    if self:hasPendingMove() then return end

    if self.mode == CameraMode.PlayerControlled then
        handle_player_controlled_movement(self, self.camera_repeat_delay or 0.03)
    elseif self.mode == CameraMode.Custom then
        if self.custom_handlers and self.custom_handlers.onInput then
            self.custom_handlers.onInput(self)
        else
            handle_player_controlled_movement(self, self.camera_repeat_delay or 0.03)
        end
    elseif self.mode == CameraMode.MiniMap or self.mode == CameraMode.ServerControlled then
        -- no-op
    else
        error("Unknown camera mode: " .. tostring(self.mode))
    end
end

-- --------------------------------------------------------------------------
-- Activation / Deactivation
-- --------------------------------------------------------------------------
function CameraController:activate(mode, lock_player_input, options)
    options=options or {}
    if self._activating or self.is_active or self.exit_remaining > 0 then return false end
    local new_mode=mode or self.mode
    if not CameraMode:isValid(new_mode) then return false, "invalid camera mode" end
    self._activating=true
    local capture=(lock_player_input ~= false)
    -- Acquire resources before changing the engine camera. PlayerControl
    -- rolls back partial capture/HUD/camera failures on session begin.
    local session,err=PlayerControl.begin(self.player_id,{
        owner="free_camera", profile="free_camera", camera="exclusive",
        capture=capture, parent=options.parent, hud=options.hud,
        first_repeat_delay=(new_mode==CameraMode.Custom and self.custom_handlers and self.custom_handlers.onInput) and self.camera_first_repeat_delay or nil,
        repeat_delay=(new_mode==CameraMode.Custom and self.custom_handlers and self.custom_handlers.onInput) and self.camera_repeat_delay or nil,
    })
    if not session then
        self._activating=false
        return false,err
    end
    self.input_session=session
    self._capture_guard=options.interrupt_on_capture and Suppression.input_lock_guard(self.player_id) or nil
    self._shoulder_action=new_mode==CameraMode.PlayerControlled and type(options.on_shoulder_l)=="function"
        and options.on_shoulder_l or nil
    if type(options.on_frame)=="function" and new_mode==CameraMode.PlayerControlled then
        self._view_update={session=session,callback=options.on_frame}
    end
    session:on_close(function()
        if self._view_update and self._view_update.session==session then self._view_update=nil end
        self._capture_guard=nil
        self._shoulder_action=nil
        self._focus_child=nil
        self._opening_focus_child=nil
        if self.input_session==session then
            local was_active=self.is_active
            self.input_session=nil
            self.is_active=false
            self._last_manual_direction=nil
            self.pending_position=nil
            self.pending_seconds=0
            self.input_locked=false
            if was_active and self.mode==CameraMode.Custom and self.custom_handlers
                and self.custom_handlers.onDeactivate then
                local ok,err=pcall(self.custom_handlers.onDeactivate,self)
                if not ok then print("[CameraController] onDeactivate: "..tostring(err)) end
            end
        end
    end)
    if type(options.on_interrupt)=="function" then
        session:on_close(function()
            if session.survey_preempted or session.close_reason then
                options.on_interrupt(session.close_reason or "preempted",session)
            end
        end)
    end
    self.mode=new_mode
    self.input_locked=capture
    local actions={"Left","Right","Up","Down","UpLeft","UpRight",
                   "DownLeft","DownRight","Confirm","Cancel","ShoulderL","ShoulderR"}
    local ok,why=pcall(function()
        for _,action in ipairs(actions) do
            session:on_pressed(action,function(ev) self:_on_input_event("pressed",ev) end)
            session:on_released(action,function(ev) self:_on_input_event("released",ev) end)
            session:on_repeat(action,function(ev) self:_on_input_event("repeat",ev) end)
        end
        session:on_suspend(function()
            local child=PlayerControl.get_active(self.player_id)
            if self._opening_focus_child and child and child.parent==session
                and not child.camera_handle then
                self._focus_child=child
                self._last_manual_direction=nil
                return
            end
            -- Forced ownership changes are abnormal but must never restore
            -- camera position or repeat policy over the new owner.
            if self.is_active then
                session.survey_preempted=true
                self:deactivate(true)
            end
        end)
        session:on_resume(function()
            if not self._focus_child then return end
            self._focus_child=nil
            if not self.is_active or session.closing then return end
            self._last_manual_direction=nil
            self.settle_remaining=self.activation_settle_seconds
            session:guard_input(self.settle_remaining)
            self.input:begin_camera_guard(self.settle_remaining,session.state.owner)
        end)
        local pos=options.start_position or Net.get_player_position(self.player_id)
        assert(pos and type(pos.x)=="number" and type(pos.y)=="number" and type(pos.z)=="number",
            "camera start position unavailable")
        if not options.start_position or new_mode==CameraMode.PlayerControlled then
            -- Native actor tracking survives position-only camera commands.
            -- Release it before entering manual control, including borrowed
            -- surveys that start at a piece rather than the player.
            assert(type(Net.unlock_player_camera)=="function","camera API unavailable")
            local unlocked=Net.unlock_player_camera(self.player_id)
            assert(unlocked~=false,"camera unlock failed")
        end
        if options.start_position then
            local moved=Net.move_player_camera(self.player_id,pos.x,pos.y,pos.z,0)
            assert(moved~=false,"camera start failed")
        end
        self.current_position={x=pos.x,y=pos.y,z=pos.z}
        self.pending_position=nil
        self.pending_seconds=0
        self.is_active=true
        self._timing=nil
        self._command_clock=0
        self._last_command=nil
        self._last_manual_direction=nil
        if self.mode==CameraMode.PlayerControlled then
            self.settle_remaining=self.activation_settle_seconds
            session:guard_input(self.settle_remaining)
            self.input:begin_camera_guard(self.settle_remaining, session.state.owner)
        end
        if self.mode==CameraMode.Custom and self.custom_handlers and self.custom_handlers.onActivate then
            self.custom_handlers.onActivate(self)
        end
    end)
    self._activating=false
    if not ok then
        self.is_active=false
        self.input_session=nil
        if session.camera_handle then session.camera_handle.restore_on_release=false end
        local closed,cerr=session:close()
        if not closed then dbg("activation rollback pending",tostring(cerr)) end
        return false,why
    end
    return true
end

function CameraController:deactivate(keep_camera_position, user_exit)
    if not self.is_active and not self.input_session then return false end
    report(self,true)
    local session=self.input_session
    -- A user leaving a nested liberation survey must return to native
    -- self tracking even though the commander still owns the parent lease.
    -- The ordinary root CameraFocus release already performs this reset.
    if user_exit and not keep_camera_position and self._shoulder_action and session
        and session:is_current() and CameraFocus.is_current(session.camera_handle)
        and session.camera_handle.parent then
        local unlocked,result=pcall(Net.unlock_player_camera,self.player_id)
        local reset,followed=false,false
        if unlocked and result~=false then
            reset,followed=pcall(Net.track_with_player_camera,self.player_id)
        end
        if reset and followed~=false then
            session.survey_user_exit=true
            self._tracked_actor=nil
            self._tracking_area=nil
        else
            log("survey self-tracking restore failed",{player_id=self.player_id,error=tostring(followed or result)})
        end
    end
    -- Freeze a native actor-follow before returning a borrowed view or
    -- handing off an owned one. Never issue commands from a stale lease,
    -- or after the viewer has transferred/disconnected.
    if self._tracked_actor and self.input_session
        and CameraFocus.is_current(self.input_session.camera_handle)
        and self._tracking_area==camera_area(self) and self._tracking_area~="unknown"
        and (keep_camera_position==true or self.input_session.camera_handle.parent) then
        self:stopTracking()
    end
    self._tracked_actor=nil
    self._tracking_area=nil
    self.is_active=false
    self._last_manual_direction=nil
    self.pending_position=nil
    self.pending_seconds=0
    self.input_session=nil
    self.settle_remaining=0
    if self.input then self.input:end_camera_guard() end
    if session and user_exit and session:is_current() then
        self.exit_remaining=self.deactivation_settle_seconds
        session:guard_input(self.exit_remaining)
        self.input:begin_camera_guard(self.exit_remaining, session.state.owner)
        if self.input_locked and self.exit_remaining>0 then
            self.exit_capture=PlayerControl.begin_capture_scope(self.player_id,"free_camera:settle")
        end
    end
    if session then
        if session.camera_handle and keep_camera_position==true then
            session.camera_handle.restore_on_release=false
        end
        session:close()
    end
    self.input_locked=false
    if self.mode==CameraMode.Custom and self.custom_handlers and self.custom_handlers.onDeactivate then
        local ok,err=pcall(self.custom_handlers.onDeactivate,self)
        if not ok then print("[CameraController] onDeactivate: "..tostring(err)) end
    end
    return true
end

function CameraController:clear_exit_guard()
    self.exit_remaining=0
    if self.input then self.input:end_camera_guard() end
    if self.exit_capture then self.exit_capture:close(); self.exit_capture=nil end
end

function CameraController:destroy()
    self:clear_exit_guard()
    self:deactivate(true)
    self:_unbind_input()
    if self.input and self._handler_owner_changed then
        emitter_off(self.input,"input_owner_changed",self._handler_owner_changed)
    end
    self._handler_owner_changed=nil
end

function CameraController:returnToPlayer()
    if self.is_active then
        local pos=Net.get_player_position(self.player_id)
        self:moveTo(pos.x,pos.y,pos.z)
    else
        -- Do not restore over a camera owned by another feature.
        if CameraFocus.get_current(self.player_id) then return false end
        Net.unlock_player_camera(self.player_id)
        Net.track_with_player_camera(self.player_id)
    end
end

-- --------------------------------------------------------------------------
-- Mode switching
-- --------------------------------------------------------------------------
function CameraController:setMode(new_mode, custom_handlers)
    assert(CameraMode:isValid(new_mode), "Invalid CameraMode")
    dbg("setMode: ", tostring(self.mode), " -> ", tostring(new_mode))
    local old_mode = self.mode
    self.mode = new_mode
    self._last_manual_direction = nil
    if custom_handlers then
        self.custom_handlers = custom_handlers
    end
    if self.is_active and self.input_session then
        local _,owner=self.input_session:input()
        if owner then
            self.input:require_release(CAMERA_DIRECTIONS,owner)
            if old_mode ~= new_mode and new_mode == CameraMode.PlayerControlled then
                self.input:begin_camera_guard(self.settle_remaining, owner)
            elseif old_mode == CameraMode.PlayerControlled and new_mode ~= old_mode then
                self.input:end_camera_guard()
            end
        end
        if new_mode==CameraMode.Custom and self.custom_handlers and self.custom_handlers.onInput then self:_apply_repeat_delays() end
    end
end

function CameraController:setCustomHandlers(handlers)
    self.custom_handlers = handlers
end

-- --------------------------------------------------------------------------
-- Camera movement API (unchanged)
-- --------------------------------------------------------------------------
-- The native tracking lock is independent of queued camera coordinates.
local function unlock_tracking(self)
    local ok,result=pcall(Net.unlock_player_camera,self.player_id)
    if not ok or result==false then return false,result end
    self._tracked_actor=nil
    self._tracking_area=nil
    return true
end

function CameraController:moveTo(x, y, z, duration)
    self._last_manual_direction = nil
    local current=CameraFocus.get_current(self.player_id)
    if (current and (not self.input_session or
        not CameraFocus.is_current(self.input_session.camera_handle))) or
        (self.is_active and not self.input_session) then
        return false, "camera focus lost"
    end
    if self._tracked_actor then
        local unlocked,err=unlock_tracking(self)
        if not unlocked then return false,err end
    end
    self.pending_position = {
        x = x,
        y = y,
        z = z or self.current_position.z or 100
    }
    local ok,err=pcall(Net.move_player_camera,self.player_id,x,y,z or self.current_position.z or 100,duration or 0)
    if not ok or err==false then self.pending_position=nil; return false,err end
    self.current_position = self.pending_position
    self.pending_position = nil
    self.pending_seconds = 0
    self._tracked_actor=nil
    self._tracking_area=nil
    return true
end

-- Native actor tracking uses the existing exclusive camera scope. The
-- client follows the rendered actor with no per-tick packets. Liberation
-- surveys deliberately do not use this API: some client builds retain
-- the external actor after unlock. Use coordinate following when a
-- reliably detachable manual view is required.
function CameraController:trackActor(actor_id)
    local session=self.input_session
    if not self.is_active or not session or not CameraFocus.is_current(session.camera_handle) then
        return false, "camera focus lost"
    end
    if type(Net.track_with_player_camera)~="function" or actor_id==nil then
        return false, "native actor tracking unavailable"
    end
    local ok,result
    if actor_id==self.player_id then
        -- The default native tracking call selects the viewer. Unlike a
        -- coordinate move, this replaces a previously tracked remote actor.
        local unlocked,err=unlock_tracking(self)
        if not unlocked then return false,err end
        ok,result=pcall(Net.track_with_player_camera,self.player_id)
    else
        ok,result=pcall(Net.track_with_player_camera,self.player_id,actor_id)
    end
    if not ok or result==false then return false,result end
    self._tracked_actor=actor_id
    self._tracking_area=camera_area(self)
    self.pending_position=nil
    self.pending_seconds=0
    self._last_manual_direction=nil
    return true
end

-- Release native tracking explicitly before pinning a manual view.
-- A position-only command can update the camera briefly while the
-- native actor-follow lock remains active and overrides manual panning.
function CameraController:stopTracking(p)
    if not self._tracked_actor and not p then return true end
    local session=self.input_session
    if not self.is_active or not session or not CameraFocus.is_current(session.camera_handle) then
        return false,"camera focus lost"
    end
    p=p or self:getPosition()
    if type(p)~="table" or type(p.x)~="number"
        or type(p.y)~="number" or type(p.z)~="number" then
        return false,"tracking return position unavailable"
    end
    local unlocked,err=unlock_tracking(self)
    if not unlocked then return false,err end
    return self:moveTo(p.x,p.y,p.z,0)
end

-- Return from a delegated tracking menu without releasing the survey lease.
-- The normal survey follows coordinates only. Pin its final selected
-- position directly; do not unlock or reenable native tracking on this
-- handoff. Legacy native-tracking callers still get a best-effort unlock.
function CameraController:resumeManualAt(p)
    local session=self.input_session
    if not self.is_active or self.mode~=CameraMode.PlayerControlled
        or not session or not session:is_current()
        or not CameraFocus.is_current(session.camera_handle) then
        return false,"manual camera focus lost"
    end
    if type(p)~="table" or type(p.x)~="number"
        or type(p.y)~="number" or type(p.z)~="number" then
        return false,"tracking return position unavailable"
    end
    local moved,err
    if self._tracked_actor then
        moved,err=self:stopTracking(p)
    else
        moved,err=self:moveTo(p.x,p.y,p.z,0)
    end
    if not moved then return false,err end
    self.settle_remaining=self.activation_settle_seconds
    session:guard_input(self.settle_remaining)
    self.input:begin_camera_guard(self.settle_remaining,session.state.owner)
    return true
end

function CameraController:relativeMoveTo(dx, dy, dz)
    local new_x = self.current_position.x + (dx or 0)
    local new_y = self.current_position.y + (dy or 0)
    local new_z = self.current_position.z + (dz or 0)
    return self:moveTo(new_x, new_y, new_z)
end

function CameraController:pan(dx, dy, dz) self:relativeMoveTo(dx, dy, dz) end

function CameraController:setPosition(new_x, new_y, new_z)
    self._last_manual_direction = nil
    self.current_position.x = new_x or self.current_position.x
    self.current_position.y = new_y or self.current_position.y
    self.current_position.z = new_z or self.current_position.z
    self.pending_position = nil
    self.pending_seconds = 0
end

function CameraController:getPosition()
    return { x = self.current_position.x, y = self.current_position.y, z = self.current_position.z }
end

function CameraController:getPendingPosition()
    if self.pending_position then
        return { x = self.pending_position.x, y = self.pending_position.y, z = self.pending_position.z }
    end
    return nil
end

function CameraController:hasPendingMove() return self.pending_position ~= nil end

-- A duration-scoped camera slide. Pending state represents the requested
-- duration, NOT an engine-render-completion acknowledgement (the supplied
-- Net API does not expose a completion callback).
function CameraController:slideTo(x, y, z, duration)
    self._last_manual_direction = nil
    local current=CameraFocus.get_current(self.player_id)
    if current and (not self.input_session or
        not CameraFocus.is_current(self.input_session.camera_handle)) then
        return false, "camera focus lost"
    end
    if self._tracked_actor then
        local unlocked,err=unlock_tracking(self)
        if not unlocked then return false,err end
    end
    local target={x=x,y=y,z=z or self.current_position.z or 100}
    local seconds=math.max(0,tonumber(duration) or 0)
    local ok,err=pcall(Net.slide_player_camera,self.player_id,target.x,target.y,target.z,seconds)
    if not ok then return false,err end
    self._tracked_actor=nil
    self._tracking_area=nil
    self.pending_position=seconds>0 and target or nil
    self.pending_seconds=seconds
    if seconds==0 then self.current_position=target end
    return true
end

-- Covers the owner and its explicitly delegated shoulder menu only.
function CameraController:ownsView(session)
    if not session or self.input_session~=session or not self.is_active or session.closing
        or not session:is_alive() or not CameraFocus.is_current(session.camera_handle) then return false end
    local child=self._focus_child
    if self._capture_guard and not self._capture_guard(child and child.capture_handle) then return false end
    return session:is_current() or (child and child.parent==session and child:is_current()) or false
end

-- Optional non-yielding frame hook. In manual view it drives presentation;
-- the explicitly delegated menu may use the still-current camera lease to
-- follow a target without enabling manual movement or additional listeners.
local function update_view(self, dt, direction)
    local view=self._view_update
    if not view or self.mode~=CameraMode.PlayerControlled or not self.is_active
        or self.input_session~=view.session
        or not CameraFocus.is_current(view.session.camera_handle) then return end
    local child=self._focus_child
    if not view.session:is_current() and not (child and child.parent==view.session and child:is_current()) then return end
    local ok,err=pcall(view.callback,dt,direction)
    if not ok then
        log("free camera presentation failed",{player_id=self.player_id,error=tostring(err)})
        -- A broken overlay must not leave the player with a hidden HUD.
        self:deactivate(false)
    end
end

function CameraController:tick(delta_time, event_token)
    if event_token ~= nil and self._last_tick_token == event_token then
        if self._timing then self._timing.duplicates=self._timing.duplicates+1 end
        return
    end
    self._last_tick_token=event_token
    local dt=math.max(0,tonumber(delta_time) or 0)
    if self.exit_remaining>0 then
        self.exit_remaining=math.max(0,self.exit_remaining-dt)
        if self.exit_remaining==0 then self:clear_exit_guard() end
    end
    -- If a delegated menu loses focus to anything except its returning
    -- parent, abandon the survey without restoring over the new owner.
    local child=self._focus_child
    local session=self.input_session
    local capture_lost=self._capture_guard and not self._capture_guard(child and child.capture_handle)
    local focus_lost=session and self._shoulder_action and
        ((child and child:is_alive() and not child:is_current()) or not CameraFocus.is_current(session.camera_handle))
    if self.is_active and session and (capture_lost or focus_lost) then
        self.input_session.survey_preempted=true
        self:deactivate(true)
        return
    end
    if self.settle_remaining>0 then
        self._last_manual_direction=nil
        self.settle_remaining=math.max(0,self.settle_remaining-dt)
        if self.settle_remaining==0 and self.input_session and self.input_session:is_current() then
            self.input_session:guard_input(0)
        end
        update_view(self,dt,nil)
        return
    end
    if self.is_active then
        report(self,false)
        sample(self,dt)
        if self._timing and not self:has_input_control() then self._timing.blocked=self._timing.blocked+1 end
    end
    -- Retire the previous slide before issuing another; never queue slides.
    if self.pending_position then
        self._last_manual_direction=nil
        self.pending_seconds=math.max(0,(self.pending_seconds or 0)-dt)
        if self.pending_seconds>0.000001 then
            if self._timing then self._timing.pending=self._timing.pending+1 end
            update_view(self,dt,nil)
            return
        end
        self.current_position=self.pending_position
        self.pending_position=nil
        self.pending_seconds=0
    end
    if self.is_active and self:has_input_control() and
        (self.mode==CameraMode.PlayerControlled or (self.mode==CameraMode.Custom and
        not (self.custom_handlers and self.custom_handlers.onInput))) then
        if dt>0 then handle_player_controlled_movement(self,math.min(dt,0.075)) end
    else
        self._last_manual_direction=nil
    end
    update_view(self,dt,self._last_manual_direction)
end

function CameraController:fadePlayerCamera(color, durationInSeconds)
    local col = color or self.camera_color
    Net.fade_player_camera(self.player_id, col, durationInSeconds)
end

function CameraController:shakePlayerCamera(strength, durationInSeconds)
    Net.shake_player_camera(self.player_id, strength, durationInSeconds)
end

return CameraController