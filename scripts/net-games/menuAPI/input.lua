local DIRECTIONS = {"Up", "Down", "Left", "Right", "UpLeft", "UpRight", "DownLeft", "DownRight"}
local ACTIONS = {"Up", "Down", "Left", "Right", "UpLeft", "UpRight", "DownLeft", "DownRight", "Confirm", "Cancel"}
local function guard_input(st, cfg)
    st.release_ticks = {Confirm=0, Cancel=0}
    st.settle = math.max(0, tonumber(cfg.input_settle_seconds) or 0.20)
    return st.control_session:guard_input(st.settle, ACTIONS)
end

local function fresh_press(st, ctrl, owner, action, cfg)
    local pressed = ctrl:is_action_pressed(action, owner)
    local count = st.release_ticks[action]
    local required = math.max(1, math.floor(tonumber(cfg.release_ticks_to_arm) or 2))
    -- A short tap can already be released (including the controller's
    -- synthetic non-direction release) before the tick polls its edge.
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
    if st.settle > 0 then
        st.settle = math.max(0, st.settle - math.max(0, tonumber(dt) or 0))
        if st.settle == 0 then st.control_session:guard_input(0, ACTIONS) end
        return nil
    end
    local cancel = fresh_press(st, ctrl, owner, "Cancel", cfg)
    local accept = fresh_press(st, ctrl, owner, "Confirm", cfg)
    local direction, pressed, repeated = read_navigation(ctrl, owner, cfg.allow_released_tap)
    return cancel, accept, direction, pressed, repeated
end

-- Discard incompatible edges and block held actions until released, without
-- swallowing the navigation axis or restarting the transition timer.
local function navigation_guard(st, ctrl, owner, allowed)
    local blocked = {}
    for _, action in ipairs(ACTIONS) do
        if not allowed[action] then blocked[#blocked+1] = action end
    end
    st.release_ticks.Confirm = 0
    st.release_ticks.Cancel = 0
    ctrl:require_release(blocked, owner)
end

return {navigation_guard=navigation_guard, guard=guard_input, fresh=fresh_press, navigation=read_navigation, step=step, actions=ACTIONS}
