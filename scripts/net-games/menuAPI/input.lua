local DIRECTIONS = {"Up", "Down", "Left", "Right", "UpLeft", "UpRight", "DownLeft", "DownRight"}
local ACTIONS = {"Up", "Down", "Left", "Right", "UpLeft", "UpRight", "DownLeft", "DownRight", "Confirm", "Cancel"}
local function guard_input(st, cfg)
    st.release_ticks = {Confirm=0, Cancel=0}
    st.settle = math.max(0, tonumber(cfg.input_settle_seconds) or 0.20)
    st.control_session:guard_input(st.settle, ACTIONS)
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

local function read_navigation(ctrl, owner)
    local direction = ctrl:get_active_direction(owner)
    local edge, repeat_edge = false, false
    for _, action in ipairs(DIRECTIONS) do
        local pressed = ctrl:is_action_pressed(action, owner)
        local repeated = ctrl:is_action_repeated(action, owner)
        if action == direction then edge, repeat_edge = pressed, repeated end
    end
    return direction, edge, repeat_edge
end


return {guard=guard_input, fresh=fresh_press, navigation=read_navigation, actions=ACTIONS}
