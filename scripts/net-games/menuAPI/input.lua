local DIRECTIONS = {"Up", "Down", "Left", "Right", "UpLeft", "UpRight", "DownLeft", "DownRight"}
local ACTIONS = {"Up", "Down", "Left", "Right", "UpLeft", "UpRight", "DownLeft", "DownRight", "Confirm", "Cancel"}
-- Settings menus need stricter physical-axis isolation than ordinary lists.
-- Opt in per menu; all other callers retain their existing directional policy.
local function reset_settings(st, ctrl, owner, raw)
    raw = raw or ctrl:get_physical_input_snapshot(owner)
    if not raw then st.settings_sample = nil; return end
    local held = raw.held
    st.settings_sample = {
        presses=raw.presses,
        horizontal={blocked=held.Left or held.Right},
        vertical={blocked=held.Up or held.Down},
    }
end

local function settings_sample(st, ctrl, owner, cfg, dt, cancel, accept, raw)
    if not raw then return false, false, nil, false, false end
    if not st.settings_sample then
        reset_settings(st, ctrl, owner, raw)
        return false, false, nil, false, false
    end
    local sample = st.settings_sample
    local held, presses = raw.held, raw.presses
    local previous = sample.presses
    sample.presses = presses
    local function fresh(action)
        return (presses[action] or 0) ~= (previous[action] or 0)
    end
    local h, v = sample.horizontal, sample.vertical
    local h_down, v_down = held.Left or held.Right, held.Up or held.Down
    local h_dir = held.Left and not held.Right and "Left"
        or held.Right and not held.Left and "Right" or nil
    local v_dir = held.Up and not held.Down and "Up"
        or held.Down and not held.Up and "Down" or nil

    if not h_down then h.blocked=false; h.direction=nil end
    if not v_down then v.blocked=false; v.direction=nil end
    if h_down and not h_dir then h.blocked=true end
    if v_down and not v_dir then v.blocked=true end
    -- Vertical navigation owns a diagonal. Holding its horizontal component
    -- after releasing Up/Down cannot adjust the newly selected row, even if
    -- InputController emits a new logical cardinal edge at that transition.
    if v_down and h_down then h.blocked=true; h.direction=nil end

    local first = math.max(0.20, tonumber(cfg.settings_first_repeat_seconds) or 0.42)
    local interval = math.max(0.08, tonumber(cfg.settings_repeat_seconds) or 0.16)
    local elapsed = math.min(0.25, math.max(0, tonumber(dt) or 0))
    local function axis_action(axis, direction)
        if axis.blocked or not direction then return nil end
        if fresh(direction) then
            axis.direction, axis.remaining = direction, first
            return direction, true, false
        end
        if axis.direction ~= direction then return nil end
        axis.remaining=math.max(0, axis.remaining-elapsed)
        if axis.remaining <= 1e-9 then
            -- At most one repeat per tick; no backlog after a slow frame.
            axis.remaining=interval
            return direction, false, true
        end
        return nil
    end
    local direction, pressed, repeated
    if v_down then direction, pressed, repeated = axis_action(v, v_dir)
    elseif h_down then direction, pressed, repeated = axis_action(h, h_dir) end
    -- Require deliberate A/B after releasing the D-pad. An axis gesture
    -- wins over simultaneous buttons, including the first, nonrepeat edge.
    if h_down or v_down then
        if cancel or accept then
            st.release_ticks.Confirm=0; st.release_ticks.Cancel=0
            ctrl:require_release({"Confirm","Cancel"},owner)
        end
        cancel, accept = false, false
    end
    return cancel, accept, direction, pressed or false, repeated or false
end

-- Owner-scoped physical button history. The opening edge is snapshotted
-- immediately, not after two neutral ticks. A real release + re-press can
-- be recognized even if both events arrive before the next UI poll.
local BUTTONS = {"Confirm", "Cancel", "ShoulderL"}
local WITH_L={}
for i,action in ipairs(ACTIONS) do WITH_L[i]=action end
WITH_L[#WITH_L+1]="ShoulderL"
local EPSILON = 1e-9

local function snapshot(ctrl, owner)
    if ctrl.get_physical_input_snapshot then
        return ctrl:get_physical_input_snapshot(owner)
    end
end

local function reset_buttons(st, raw, seconds)
    st.release_ticks = {Confirm=0, Cancel=0, ShoulderL=0}
    st.button_guard = nil
    if not raw or not raw.button_presses or not raw.button_releases then return end
    local guard = {until_time=raw.time + seconds, seen={}, released={}}
    for _, action in ipairs(BUTTONS) do
        guard.seen[action] = raw.presses[action] or 0
        guard.released[action] = raw.button_releases[action] or 0
    end
    st.button_guard = guard
end

local function guard_input(st, cfg)
    st.settings_sample = nil
    st.settle = math.max(0, tonumber(cfg.input_settle_seconds) or 0.20)
    local ok, err = st.control_session:guard_input(st.settle, st.on_shoulder_l and WITH_L or ACTIONS)
    reset_buttons(st, nil, 0)
    if ok then
        local ctrl, owner = st.control_session:input()
        if ctrl then
            local raw = snapshot(ctrl, owner)
            reset_buttons(st, raw, st.settle)
            if st.input_policy=="settings" then reset_settings(st, ctrl, owner, raw) end
        end
    end
    return ok, err
end

local function fresh_press(st, ctrl, owner, action, cfg, raw)
    -- Consume the ordinary edge too, so no other route can replay it.
    local pressed = ctrl:is_action_pressed(action, owner)
    raw = raw or snapshot(ctrl, owner)
    if raw and raw.button_presses and raw.button_releases then
        if not st.button_guard then
            reset_buttons(st, raw, st.settle or 0)
            return false
        end
        local guard = st.button_guard
        local event = raw.button_presses[action]
        if not event or event.serial == guard.seen[action] then return false end
        guard.seen[action] = event.serial
        -- Do not bypass a longer swallow interval imposed by another
        -- control transition. An explicit re-press may bypass only our own
        -- short settle guard; inherited A/held packets cannot do so.
        if raw.swallow_until > guard.until_time + EPSILON
            and event.at + EPSILON < raw.swallow_until then return false end
        return event.at + EPSILON >= guard.until_time
            or event.releases > guard.released[action]
    end
    -- Nonstandard controllers without physical history retain the previous
    -- conservative logical-edge fallback, rather than treating Held as A.
    if ctrl.get_physical_input_snapshot and not raw then return false end
    local count = st.release_ticks[action]
    local required = math.max(1, math.floor(tonumber(cfg.release_ticks_to_arm) or 2))
    if pressed then
        st.release_ticks[action] = 0
        return count >= required
    end
    if not ctrl:is_action_down(action, owner) then
        st.release_ticks[action] = math.min(required, count + 1)
    elseif count < required then
        st.release_ticks[action] = 0
    end
    return false
end

local function read_navigation(ctrl, owner, allow_released_tap)
    local direction = ctrl:get_active_direction(owner)
    local edge, repeat_edge = false, false
    local tap, tap_count = nil, 0
    for _, action in ipairs(DIRECTIONS) do
        local pressed = ctrl:is_action_pressed(action, owner)
        local repeated = ctrl:is_action_repeated(action, owner)
        if action == direction then edge, repeat_edge = pressed, repeated end
        if pressed then tap, tap_count = action, tap_count + 1 end
    end
    -- A custom selector may accept an unambiguous tap released between polls.
    -- Never pick an old direction when a different direction is currently held.
    if allow_released_tap and not direction and tap_count == 1 then
        return tap, true, false
    end
    return direction, edge, repeat_edge
end


-- One sample per active UI tick. Both Confirm and Cancel are consumed, along
-- with every navigation edge, before any caller dispatches an action.
-- The caller must obtain ctrl/owner from its own current control session.
local function step(st, ctrl, owner, cfg, dt)
    local raw = snapshot(ctrl, owner)
    local settling = st.settle > 0
    if settling then
        if st.button_guard and raw then
            st.settle = math.max(0, st.button_guard.until_time - raw.time)
            if st.settle < EPSILON then st.settle = 0 end
        else
            st.settle = math.max(0, st.settle - math.max(0, tonumber(dt) or 0))
        end
        if st.settle == 0 then
            -- Clear directional edges at the boundary, but never replace
            -- the button baseline: that would discard a newly arrived tap.
            st.control_session:guard_input(0, DIRECTIONS)
            if st.input_policy=="settings" then reset_settings(st, ctrl, owner, raw) end
        end
        if not st.button_guard then return nil end
    end
    local cancel = fresh_press(st, ctrl, owner, "Cancel", cfg, raw)
    local accept = fresh_press(st, ctrl, owner, "Confirm", cfg, raw)
    local shoulder = st.on_shoulder_l and fresh_press(st,ctrl,owner,"ShoulderL",cfg,raw)
    if shoulder and (settling or st.input_policy=="settings") then
        local held=raw and raw.held
        if held and (held.Left or held.Right or held.Up or held.Down) then shoulder=false end
    end
    if settling then
        -- A genuine release/re-press can confirm while settling; do not
        -- navigate during the guard or confirm alongside a held D-pad.
        local held = raw and raw.held
        if held and (held.Left or held.Right or held.Up or held.Down) then
            cancel, accept = false, false
        end
        if cancel or accept or shoulder then return cancel, accept, nil, false, false, shoulder end
        return nil
    end
    local direction, pressed, repeated = read_navigation(ctrl, owner, cfg.allow_released_tap)
    if st.input_policy=="settings" then
        cancel,accept,direction,pressed,repeated=settings_sample(st,ctrl,owner,cfg,dt,cancel,accept,raw)
    end
    return cancel, accept, direction, pressed, repeated, shoulder
end

-- Discard incompatible edges and block held actions until released, without
-- swallowing the navigation axis or restarting the transition timer.
local function navigation_guard(st, ctrl, owner, allowed)
    local blocked = {}
    for _, action in ipairs(st.on_shoulder_l and WITH_L or ACTIONS) do
        if not allowed[action] then blocked[#blocked+1] = action end
    end
    ctrl:require_release(blocked, owner)
    -- This navigation gesture consumes any simultaneous A/B. The next
    -- physical press is eligible without an extra neutral poll.
    reset_buttons(st, snapshot(ctrl, owner), 0)
end

return {navigation_guard=navigation_guard, guard=guard_input, fresh=fresh_press, navigation=read_navigation, step=step, actions=ACTIONS}
