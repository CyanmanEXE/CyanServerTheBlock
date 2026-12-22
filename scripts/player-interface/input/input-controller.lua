-- input-controller.lua
-- Unified sticky-state input controller with release/repeat edges and UI handoff guards.
-- Timing is driven only by tick(delta_time); missing packet keys never imply release.
--
-- Lifecycle:
--   local ctrl = InputController.new(player_id, button_mappings, dir_names, config)
--   ctrl:activate()     -- begin processing (default unless config.auto_activate == false)
--   ctrl:deactivate()   -- stop processing, clear transient state (no events emitted)
--   ctrl:reset()        -- clear transient state, keep active flag as-is
--   ctrl:reload(m, d)   -- swap in new mappings/dir-names and reset transient state
--   ctrl:destroy()      -- permanent teardown
--
-- Repeat cadence:
--   Per-instance. `config.first_repeat_delay` and `config.repeat_delay`
--   override the module defaults at construction. `:set_repeat_delays(first,
--   repeat)` changes them at runtime; `:restore_repeat_delays()` reverts to
--   the values used at construction.
--
-- Extension:
--   local MyController = InputController.extend({
--       _init = function(self, ...) InputController._init(self, ...); ... end,
--       some_method = function(self) ... end,
--   })
--
-- Cloning (same mappings, new instance):
--   local copy = ctrl:clone(other_player_id_or_nil)

local Utility = require("scripts/utils/utility")
local DPad = require("scripts/player-interface/input/d-pad")

local InputController = {}
InputController.__index = InputController
InputController.DEBUG = false   -- set true for verbose direction logging

-- Module-level defaults. Individual controllers may override these via
-- construction options or :set_repeat_delays().
local NON_DIR_UP_TIMEOUT = 0.06
local FIRST_REPEAT_DELAY = 0.30
local REPEAT_DELAY = 0.10
local MAX_TICK_DT = 0.25

-- Exposed so external code can reference the defaults if needed.
InputController.DEFAULT_FIRST_REPEAT_DELAY = FIRST_REPEAT_DELAY
InputController.DEFAULT_REPEAT_DELAY = REPEAT_DELAY

local function normalize_state(value)
    if value == 1 or value == 2 or value == 3 or value == 4 then return value end
    if type(value) == "string" then
        local s = value:lower()
        if s == "pressed" then return 1 end
        if s == "held" then return 2 end
        if s == "released" then return 3 end
        if s == "scroll" then return 4 end
    end
    return nil
end

local function normalize_events(events)
    local out = {}
    if type(events) ~= "table" then return out end

    -- Array shape: { {name="Confirm", state=1}, ... }
    if events[1] ~= nil then
        for _, ev in ipairs(events) do
            if type(ev) == "table" and ev.name then
                local state = normalize_state(ev.state)
                if state then out[#out + 1] = { name = ev.name, state = state } end
            end
        end
        return out
    end

    -- Map shape: { ["Confirm"] = 1, ["UI Left"] = 2 }
    for name, value in pairs(events) do
        if type(value) == "table" and value.name then
            local state = normalize_state(value.state)
            if state then out[#out + 1] = { name = value.name, state = state } end
        elseif type(name) == "string" then
            local state = normalize_state(value)
            if state then out[#out + 1] = { name = name, state = state } end
        end
    end
    return out
end

-- ---------------------------------------------------------------------------
-- Internal helpers
-- ---------------------------------------------------------------------------

-- Rebuild self.actions and self.raw_to_actions from self.button_mappings.
local function rebuild_action_tables(self)
    self.actions = {}
    self.raw_to_actions = {}

    for action, cfg in pairs(self.button_mappings) do
        local names, allow_repeat
        if type(cfg) == "table" and cfg.names then
            names = cfg.names
            allow_repeat = cfg.allow_repeat == true
        else
            names = cfg or {}
            allow_repeat = false
        end
        self.actions[action] = { names = names, allow_repeat = allow_repeat }
        for _, raw in ipairs(names) do
            self.raw_to_actions[raw] = self.raw_to_actions[raw] or {}
            self.raw_to_actions[raw][#self.raw_to_actions[raw] + 1] = action
        end
    end
end

local function sanitize_delay(value, fallback)
    local n = tonumber(value)
    if not n or n < 0 then return fallback end
    return n
end

-- ---------------------------------------------------------------------------
-- Construction
-- ---------------------------------------------------------------------------

function InputController.new(player_id, button_mappings, direction_raw_names, config)
    local self = setmetatable({}, InputController)
    self:_init(player_id, button_mappings, direction_raw_names, config)
    return self
end

function InputController:_init(player_id, button_mappings, direction_raw_names, config)
    config = config or {}
    self.player_id = player_id
    self.button_mappings = button_mappings or {}
    self.direction_raw_names = direction_raw_names or {}
    self.emitter = Utility.EventEmitter.new()

    rebuild_action_tables(self)

    self.raw_states = {}
    self.raw_last_seen = {}
    -- Monotonic physical press sequences are read by guarded UI.
    -- Synthetic direction/release transitions must not manufacture a press.
    self.physical_press_serials = {}
    -- Explicit release history is separate from the synthetic 60ms release.
    -- A menu can distinguish a real re-press during its transition from a
    -- late opening button packet without waiting for neutral polling ticks.
    self.physical_button_releases = {}
    self.physical_button_presses = {}
    self.physical_raw_button_state = {}
    self.logical = {}
    self.prev_direction = nil
    self.pressed_actions = {}
    self.released_actions = {}
    self.repeat_actions = {}
    self.release_required = {}
    self.time = 0.0
    self.swallow_until = 0.0

    -- Per-instance repeat cadence. Construction-time defaults can be
    -- overridden via config; _default_* remembers them so restore_repeat_delays
    -- can revert to them after a runtime override.
    self.first_repeat_delay = sanitize_delay(config.first_repeat_delay, FIRST_REPEAT_DELAY)
    self.repeat_delay       = sanitize_delay(config.repeat_delay, REPEAT_DELAY)
    self._default_first_repeat_delay = self.first_repeat_delay
    self._default_repeat_delay       = self.repeat_delay

    -- Default: a freshly constructed controller is live, matching previous
    -- behaviour. Pass { auto_activate = false } to construct it dormant.
    self.active = config.auto_activate ~= false
    self.destroyed = false

    -- Exclusive logical-input ownership. The controller continues collecting
    -- raw input, but interactive systems should claim ownership before reading
    -- edges or reacting to button events. Ownership changes are published on
    -- the same emitter as button events.
    self.input_owner = nil
    self._repeat_policy_owner = nil
    self._repeat_policy_previous = nil
end

-- Create a subclass.
function InputController.extend(overrides)
    overrides = overrides or {}
    local subclass = setmetatable({}, { __index = InputController })
    subclass.__index = subclass
    for k, v in pairs(overrides) do
        subclass[k] = v
    end
    if rawget(overrides, "new") == nil then
        function subclass.new(player_id, button_mappings, direction_raw_names, config)
            local self = setmetatable({}, subclass)
            self:_init(player_id, button_mappings, direction_raw_names, config)
            return self
        end
    end
    return subclass
end

-- Clone produces a new controller that inherits the source controller's
-- current repeat cadence (not the class defaults).
function InputController:clone(player_id)
    local class = getmetatable(self) or InputController
    return class.new(
        player_id or self.player_id,
        self.button_mappings,
        self.direction_raw_names,
        {
            auto_activate = self.active,
            first_repeat_delay = self.first_repeat_delay,
            repeat_delay = self.repeat_delay,
        }
    )
end

-- ---------------------------------------------------------------------------
-- Lifecycle
-- ---------------------------------------------------------------------------

function InputController:is_active()
    return self.active == true and self.destroyed ~= true
end

function InputController:activate()
    if self.destroyed then return end
    self.active = true
end

function InputController:deactivate()
    self.active = false
    self:_clear_transient_state()
end

function InputController:reset()
    self:_clear_transient_state()
    DPad.resetPlayerState(self.player_id)
end

function InputController:reload(button_mappings, direction_raw_names)
    if self.destroyed then return end
    if button_mappings ~= nil then
        self.button_mappings = button_mappings
    end
    if direction_raw_names ~= nil then
        self.direction_raw_names = direction_raw_names
    end
    rebuild_action_tables(self)
    self:_clear_transient_state()
    DPad.resetPlayerState(self.player_id)
end

function InputController:_clear_transient_state()
    self.raw_states = {}
    self.physical_raw_button_state = {}
    self.raw_last_seen = {}
    self.logical = {}
    self.prev_direction = nil
    self.pressed_actions = {}
    self.released_actions = {}
    self.repeat_actions = {}
    self.release_required = {}
    self.swallow_until = 0.0
    self.camera_guard_until = 0
    self.camera_blocked_axes = nil
    self.camera_axis_press_order = nil
    self.camera_press_batch = nil
    -- An input reset clears edges, not the active owner's repeat policy.
end

function InputController:destroy()
    if self.destroyed then return end
    if self.input_owner ~= nil then
        local previous_owner = self.input_owner
        self.input_owner = nil
        self:_notify("input_owner_changed", {
            player_id = self.player_id,
            previous_owner = previous_owner,
            owner = nil,
            destroyed = true,
        })
    end
    self.active = false
    self.destroyed = true
    self._repeat_policy_owner = nil
    self._repeat_policy_previous = nil
    self:_clear_transient_state()
    DPad.resetPlayerState(self.player_id)
end

-- ---------------------------------------------------------------------------
-- Repeat cadence
-- ---------------------------------------------------------------------------

-- Change the repeat cadence at runtime. Passing nil for either argument
-- keeps the current value for that field.
function InputController:set_repeat_delays(first_repeat_delay, repeat_delay)
    if first_repeat_delay ~= nil then
        self.first_repeat_delay = sanitize_delay(first_repeat_delay, self.first_repeat_delay)
    end
    if repeat_delay ~= nil then
        self.repeat_delay = sanitize_delay(repeat_delay, self.repeat_delay)
    end
    if InputController.DEBUG then
       --[[ print("[ICTRL] player=" .. tostring(self.player_id) ..
              " set_repeat_delays first=" .. tostring(self.first_repeat_delay) ..
              " repeat=" .. tostring(self.repeat_delay))]]
    end
end

-- Revert to the cadence configured at construction time.
function InputController:restore_repeat_delays()
    self.first_repeat_delay = self._default_first_repeat_delay
    self.repeat_delay       = self._default_repeat_delay
    if InputController.DEBUG then
        --[[print("[ICTRL] player=" .. tostring(self.player_id) ..
              " restore_repeat_delays first=" .. tostring(self.first_repeat_delay) ..
              " repeat=" .. tostring(self.repeat_delay))]]
    end
end

-- Owner-scoped cadence. Only the current logical owner can install or clear
-- its policy. This prevents an old camera/menu from restoring stale delays
-- after another system has taken over the shared input controller.
function InputController:set_owned_repeat_delays(owner, first, repeat_delay)
    if not self:has_input_control(owner) then return false end
    if self._repeat_policy_owner ~= owner then
        if self._repeat_policy_owner ~= nil then
            -- A previous policy must never leak across an ownership handoff.
            self:clear_owned_repeat_delays(self._repeat_policy_owner)
        end
        self._repeat_policy_owner = owner
        self._repeat_policy_previous = { self:get_repeat_delays() }
    end
    self:set_repeat_delays(first, repeat_delay)
    return true
end

function InputController:clear_owned_repeat_delays(owner)
    if self._repeat_policy_owner ~= owner then return false end
    local previous = self._repeat_policy_previous
    self._repeat_policy_owner = nil
    self._repeat_policy_previous = nil
    if previous then self:set_repeat_delays(previous[1], previous[2]) end
    return true
end

function InputController:get_default_repeat_delays()
    return self._default_first_repeat_delay, self._default_repeat_delay
end

-- For input events only; a bad legacy listener must not interrupt other
-- input consumers or prevent an ownership transition from completing.
function InputController:_notify(event, payload)
    if self.emitter and type(self.emitter.emit_safe) == "function" then
        self.emitter:emit_safe(event, payload)
    else
        self.emitter:emit(event, payload)
    end
end

function InputController:get_repeat_delays()
    return self.first_repeat_delay, self.repeat_delay
end

-- ---------------------------------------------------------------------------
-- Events
-- ---------------------------------------------------------------------------

function InputController:on(event, callback)
    return self.emitter:on(event, callback)
end

-- Match the underlying EventEmitter API and let consumers reliably detach
-- subscriptions during teardown. CameraController previously tried to
-- unsubscribe, but InputController did not expose the emitter's method.
function InputController:off(event, callback)
    if self.emitter and type(self.emitter.remove_listener) == "function" then
        self.emitter:remove_listener(event, callback)
    end
    return self
end

function InputController:remove_listener(event, callback)
    return self:off(event, callback)
end

-- Claim exclusive interactive control. A forced claim is intended for an
-- explicit context transition (for example, entering a minigame) and not for
-- competing systems to repeatedly steal control from each other.
function InputController:claim_input(owner, force)
    if self.destroyed or owner == nil then
        return false
    end
    if self.input_owner == owner then return true end
    if self.input_owner ~= nil and force ~= true then
        --[[print("[InputController] claim denied player=" .. tostring(self.player_id)
            .. " instance=" .. tostring(self) .. " current_owner=" .. tostring(self.input_owner)
            .. " requested_owner=" .. tostring(owner))]]
        return false
    end

    local previous_owner = self.input_owner
    if previous_owner ~= nil and self._repeat_policy_owner == previous_owner then
        self:clear_owned_repeat_delays(previous_owner)
    end
    self.input_owner = owner
    --[[print("[InputController] ownership changed player=" .. tostring(self.player_id)
        .. " instance=" .. tostring(self) .. " previous_owner=" .. tostring(previous_owner)
        .. " new_owner=" .. tostring(owner) .. " forced=" .. tostring(force == true))]]

    -- Discard edge flags from the previous owner and require currently-held
    -- actions to be released before the new owner can act on them.
    for action, state in pairs(self.logical) do
        if state and state.down then
            self.release_required[action] = true
        end
    end
    self:consume(owner)

    self:_notify("input_owner_changed", {
        player_id = self.player_id,
        previous_owner = previous_owner,
        owner = owner,
    })
    return true
end

function InputController:release_input(owner)
    if owner == nil or self.input_owner ~= owner then
        --[[print("[InputController] release ignored player=" .. tostring(self.player_id)
            .. " instance=" .. tostring(self) .. " current_owner=" .. tostring(self.input_owner)
            .. " requested_owner=" .. tostring(owner))]]
        return false
    end

    local previous_owner = self.input_owner
    if self._repeat_policy_owner == owner then self:clear_owned_repeat_delays(owner) end
    self.input_owner = nil
    --[[print("[InputController] ownership released player=" .. tostring(self.player_id)
        .. " instance=" .. tostring(self) .. " previous_owner=" .. tostring(previous_owner))]]
    for action, state in pairs(self.logical) do
        if state and state.down then
            self.release_required[action] = true
        end
    end
    self:consume()
    self:_notify("input_owner_changed", {
        player_id = self.player_id,
        previous_owner = previous_owner,
        owner = nil,
    })
    return true
end

function InputController:has_input_control(owner)
    return owner ~= nil and self.input_owner == owner and not self.destroyed
end

function InputController:get_input_owner()
    return self.input_owner
end

function InputController:_swallowing()
    return self.time < self.swallow_until
end

function InputController:_emit_edge(kind, action, state)
    if kind == "released" then self.release_required[action] = nil end
    if not self:is_active() then return end
    if self:_swallowing() then
        if kind == "pressed" and self.time < (self.camera_guard_until or 0) then self.release_required[action]=true end
        return
    end
    if kind == "pressed" then
        if self.release_required[action] then
            return
        end
        self.pressed_actions[action] = true
        self:_notify("button_pressed", { player_id = self.player_id, action = action, state = state or 1, input_owner = self.input_owner })
    elseif kind == "released" then
        self.released_actions[action] = true
        self:_notify("button_released", { player_id = self.player_id, action = action, state = state or 3, input_owner = self.input_owner })
    elseif kind == "repeat" then
        if self.release_required[action] then return end
        self.repeat_actions[action] = true
        self:_notify("button_repeat", { player_id = self.player_id, action = action, state = state or 4, input_owner = self.input_owner })
    end
end

-- ---------------------------------------------------------------------------
-- Input handling
-- ---------------------------------------------------------------------------

local function raw_is_down(state)
    return state == 1 or state == 2 or state == 4
end

local function direction_is_physically_down(self, direction)
    for _, alias in ipairs(DPad.Directions[direction] or {}) do
        if self.direction_raw_names[alias] and raw_is_down(self.raw_states[alias]) then
            return true
        end
    end
    return false
end

local function note_physical_press(self, action)
    local serials = self.physical_press_serials
    serials[action] = (serials[action] or 0) + 1
end

function InputController:handle_raw_input(events)
    if not self:is_active() then return end
    local normalized = normalize_events(events)
    -- Move/UI aliases represent the same physical axis. A fresh edge on
    -- either alias supersedes stale state on the other. If a packet contains
    -- both a release and a held/pressed alias, the positive state wins.
    local direction_updates = {}
    for _, ev in ipairs(normalized) do
        for dir, aliases in pairs(DPad.Directions) do
            for _, alias in ipairs(aliases) do
                if ev.name == alias and self.direction_raw_names[alias] then
                    local previous = direction_updates[dir]
                    if not previous or ev.state ~= 3 then
                        direction_updates[dir] = ev.state == 3 and 3 or 2
                    end
                end
            end
        end
    end
    -- Separate free-camera recency from generic direction/gesture handling.
    -- All new presses in one packet share an order: simultaneous opposites
    -- cancel, rather than depending on pairs() iteration order.
    local camera_order = self.camera_axis_press_order
    if camera_order then
        self.camera_press_batch = self.camera_press_batch + 1
    end
    -- Capture actual cardinal-axis transitions before alias reconciliation.
    -- A diagonal becoming a cardinal direction does not constitute a new
    -- physical press of that cardinal button.
    for dir, state in pairs(direction_updates) do
        if state ~= 3 and not direction_is_physically_down(self, dir) then
            note_physical_press(self, dir)
            if camera_order then camera_order[dir] = self.camera_press_batch end
        end
    end
    for _, ev in ipairs(normalized) do
        local name, state = ev.name, ev.state
        -- Only protocol Pressed (1) can create a new button gesture.
        -- A Held (2) packet after a synthetic timeout is not a press.
        -- State 1 after Held/Scroll is explicit even if a release packet
        -- was lost. Repeated identical Pressed while still down is ignored.
        if not self.direction_raw_names[name] then
            local prior = self.raw_states[name]
            local prior_explicit = self.physical_raw_button_state[name]
            self.physical_raw_button_state[name] = state
            for _, action in ipairs(self.raw_to_actions[name] or {}) do
                local releases = self.physical_button_releases
                local last_press = self.physical_button_presses[action]
                if state == 3 and prior_explicit ~= 3 then
                    releases[action] = (releases[action] or 0) + 1
                elseif state == 1 and (prior ~= 1 or
                    (last_press and (releases[action] or 0) > last_press.releases)) then
                    note_physical_press(self, action)
                    self.physical_button_presses[action] = {
                        serial = self.physical_press_serials[action],
                        at = self.time,
                        releases = releases[action] or 0,
                    }
                end
            end
        end
        self.raw_states[name] = state
        self.raw_last_seen[name] = self.time

        if state == 4 then
            self.raw_states[name] = 2
            for _, action in ipairs(self.raw_to_actions[name] or {}) do
                if self.actions[action] and self.actions[action].allow_repeat then
                    self:_emit_edge("repeat", action, 4)
                end
            end
        end
    end
    for dir, state in pairs(direction_updates) do
        if self.camera_blocked_axes then
            if state == 3 then self.camera_blocked_axes[dir] = nil
            elseif self.time < (self.camera_guard_until or 0) then self.camera_blocked_axes[dir] = true end
        end
        for _, alias in ipairs(DPad.Directions[dir]) do
            if self.direction_raw_names[alias] then
                self.raw_states[alias] = state
                self.raw_last_seen[alias] = self.time
            end
        end
    end
    self:_update_logical_states()
    self:_update_direction()
end

function InputController:_set_action_down(action, down)
    self.logical[action] = self.logical[action] or { down = false, hold_time = 0, repeat_phase = 0 }
    local state = self.logical[action]
    state.down = down == true
    if down then
        state.hold_time = 0
        state.repeat_phase = 0
    else
        state.hold_time = 0
        state.repeat_phase = 0
    end
end

function InputController:_update_logical_states()
    for action, cfg in pairs(self.actions) do
        local old = self.logical[action] and self.logical[action].down or false
        local down = false
        for _, raw in ipairs(cfg.names) do
            local state = self.raw_states[raw]
            if state == 1 or state == 2 or state == 4 then down = true; break end
        end

        if down and not old then
            self:_set_action_down(action, true)
            self:_emit_edge("pressed", action, 1)
        elseif not down and old then
            self:_set_action_down(action, false)
            self:_emit_edge("released", action, 3)
        end
    end
end

function InputController:_update_direction()
    local pressed = {}
    for raw, state in pairs(self.raw_states) do
        if self.direction_raw_names[raw] and (state == 1 or state == 2 or state == 4) then
            pressed[#pressed + 1] = { name = raw }
        end
    end

    local new_dir = DPad.getActiveDirectionWithMemory(pressed, self.player_id)
    local old_dir = self.prev_direction
    if new_dir == old_dir then return end

    self.prev_direction = new_dir

    if self.DEBUG then
        --[[print("[ICTRL] player=" .. tostring(self.player_id) ..
              " dir " .. tostring(old_dir) .. " -> " .. tostring(new_dir))]]
    end

    if old_dir then
        self:_set_action_down(old_dir, false)
        self:_emit_edge("released", old_dir, 3)
    end
    if new_dir then
        self:_set_action_down(new_dir, true)
        self:_emit_edge("pressed", new_dir, 1)
    end
end

function InputController:_synthesize_non_direction_releases()
    local changed = false
    for raw, state in pairs(self.raw_states) do
        if not self.direction_raw_names[raw] and (state == 1 or state == 2 or state == 4) then
            local last_seen = self.raw_last_seen[raw] or self.time
            if self.time - last_seen >= NON_DIR_UP_TIMEOUT then
                self.raw_states[raw] = 3
                changed = true
            end
        end
    end
    if changed then self:_update_logical_states() end
end

function InputController:_process_holds(dt)
    for action, state in pairs(self.logical) do
        if state.down then
            local cfg = self.actions[action]
            local allow_repeat = cfg and cfg.allow_repeat or (self.prev_direction == action)
            if allow_repeat then
                state.hold_time = state.hold_time + dt
                local threshold = state.repeat_phase == 0
                    and self.first_repeat_delay
                    or self.repeat_delay
                if state.hold_time >= threshold then
                    -- Do not replay accumulated repeats after a slow server tick.
                    state.hold_time = 0
                    state.repeat_phase = 1
                    self:_emit_edge("repeat", action, 4)
                end
            end
        end
    end
end

function InputController:tick(delta_time)
    if not self:is_active() then return end
    local dt = tonumber(delta_time) or 0
    if dt < 0 then dt = 0 end
    if dt > MAX_TICK_DT then dt = MAX_TICK_DT end
    self.time = self.time + dt
    self:_synthesize_non_direction_releases()
    self:_update_direction()
    self:_process_holds(dt)
end

-- ---------------------------------------------------------------------------
-- Queries
-- ---------------------------------------------------------------------------

-- Backward compatibility is retained while the controller is unclaimed. Once
-- an owner exists, callers must identify themselves; legacy pollers can no
-- longer consume the active owner's edge flags by calling without an owner.
local function can_access_input(self, owner)
    if self.input_owner ~= nil then
        return owner ~= nil and self.input_owner == owner
    end
    return owner == nil
end

function InputController:is_action_down(action, owner)
    if not can_access_input(self, owner) then return false end
    if owner ~= nil and not self:has_input_control(owner) then return false end
    if not self:is_active() then return false end
    local state = self.logical[action]
    return state and state.down or false
end

function InputController:peek_action_pressed(action, owner)
    if not can_access_input(self, owner) then return false end
    if owner ~= nil and not self:has_input_control(owner) then return false end
    if not self:is_active() then return false end
    return (not self.release_required[action]) and (not self:_swallowing()) and self.pressed_actions[action] == true
end

function InputController:peek_action_released(action, owner)
    if not can_access_input(self, owner) then return false end
    if owner ~= nil and not self:has_input_control(owner) then return false end
    if not self:is_active() then return false end
    return (not self:_swallowing()) and self.released_actions[action] == true
end

function InputController:peek_action_repeated(action, owner)
    if not can_access_input(self, owner) then return false end
    if owner ~= nil and not self:has_input_control(owner) then return false end
    if not self:is_active() then return false end
    return (not self.release_required[action]) and (not self:_swallowing()) and self.repeat_actions[action] == true
end

function InputController:is_action_pressed(action, owner)
    if not can_access_input(self, owner) then return false end
    if owner ~= nil and not self:has_input_control(owner) then return false end
    if not self:is_active() then return false end
    if self.release_required[action] or self:_swallowing() then return false end
    if self.pressed_actions[action] then self.pressed_actions[action] = nil; return true end
    return false
end

function InputController:is_action_released(action, owner)
    if not can_access_input(self, owner) then return false end
    if owner ~= nil and not self:has_input_control(owner) then return false end
    if not self:is_active() then return false end
    if self:_swallowing() then return false end
    if self.released_actions[action] then self.released_actions[action] = nil; return true end
    return false
end

function InputController:is_action_repeated(action, owner)
    if not can_access_input(self, owner) then return false end
    if owner ~= nil and not self:has_input_control(owner) then return false end
    if not self:is_active() then return false end
    if self.release_required[action] or self:_swallowing() then return false end
    if self.repeat_actions[action] then self.repeat_actions[action] = nil; return true end
    return false
end

-- Camera-specific physical-axis guard; never blocks an unrelated axis.
function InputController:begin_camera_guard(seconds, owner)
    if not self:has_input_control(owner) then return false end
    self.camera_guard_until = self.time + math.max(0, seconds)
    self.camera_blocked_axes = {}
    self.camera_axis_press_order = {}
    self.camera_press_batch = 0
    for dir, aliases in pairs(DPad.Directions) do
        for _, raw in ipairs(aliases) do
            local state = self.raw_states[raw]
            if state == 1 or state == 2 or state == 4 then
                self.camera_blocked_axes[dir] = true
            end
        end
    end
    for _, state in pairs(self.logical) do state.hold_time=0; state.repeat_phase=0 end
    return true
end

function InputController:get_camera_direction(owner)
    if not self:has_input_control(owner) or not self:is_active() or self:_swallowing() then return nil end
    local held = {}
    for dir in pairs(DPad.Directions) do
        held[dir] = not (self.camera_blocked_axes and self.camera_blocked_axes[dir])
            and direction_is_physically_down(self, dir)
    end

    -- Latest new physical direction wins within each opposing pair. Held
    -- packets and Move/UI alias handoffs do not refresh press order. The
    -- previous axis can resume if it is still held after the newer releases.
    -- Generic D-pad polling, repeat events and menu snapshots remain unchanged.
    local order = self.camera_axis_press_order or {}
    local function resolve_axis(negative, positive)
        if held[negative] and held[positive] then
            local a, b = order[negative] or 0, order[positive] or 0
            if a > b then return negative end
            if b > a then return positive end
            return ""
        end
        return held[negative] and negative or (held[positive] and positive or "")
    end
    local direction = resolve_axis("Up", "Down") .. resolve_axis("Left", "Right")
    return direction ~= "" and direction or nil
end

function InputController:end_camera_guard()
    self.camera_guard_until = 0
    self.camera_blocked_axes = nil
    self.camera_axis_press_order = nil
    self.camera_press_batch = nil
end

-- Owner-scoped, non-destructive snapshot for guarded menus. Opposing
-- directions remain independently visible; button_presses records the
-- timestamp and explicit release count at the latest genuine press.
-- A synthesized release never increments button_releases.
function InputController:get_physical_input_snapshot(owner)
    if not can_access_input(self, owner) or not self:is_active() then return nil end
    local snapshot = {
        held={}, presses={}, button_presses={}, button_releases={},
        time=self.time, swallow_until=self.swallow_until,
    }
    for dir in pairs(DPad.Directions) do
        snapshot.held[dir] = direction_is_physically_down(self, dir)
    end
    for action, serial in pairs(self.physical_press_serials) do
        snapshot.presses[action] = serial
    end
    for action, count in pairs(self.physical_button_releases) do
        snapshot.button_releases[action] = count
    end
    for action, event in pairs(self.physical_button_presses) do
        snapshot.button_presses[action] = {
            serial=event.serial, at=event.at, releases=event.releases,
        }
    end
    return snapshot
end

function InputController:get_active_direction(owner)
    if not can_access_input(self, owner) then return nil end
    if owner ~= nil and not self:has_input_control(owner) then return nil end
    if not self:is_active() then return nil end
    return self.prev_direction
end

-- ---------------------------------------------------------------------------
-- Control
-- ---------------------------------------------------------------------------

function InputController:require_release(actions, owner)
    if not can_access_input(self, owner) then return false end
    if owner ~= nil and not self:has_input_control(owner) then return false end
    if type(actions) == "string" then actions = { actions } end
    for _, action in ipairs(actions or {}) do
        if self:is_action_down(action, owner) then self.release_required[action] = true end
        self.pressed_actions[action] = nil
        self.repeat_actions[action] = nil
    end
    return true
end

function InputController:swallow(seconds, owner)
    if not can_access_input(self, owner) then return false end
    if owner ~= nil and not self:has_input_control(owner) then return false end
    self.swallow_until = math.max(self.swallow_until, self.time + math.max(0, tonumber(seconds) or 0))
    self:consume(owner)
    return true
end

function InputController:consume(owner)
    if not can_access_input(self, owner) then return false end
    if owner ~= nil and not self:has_input_control(owner) then return false end
    self.pressed_actions = {}
    self.released_actions = {}
    self.repeat_actions = {}
end

return InputController