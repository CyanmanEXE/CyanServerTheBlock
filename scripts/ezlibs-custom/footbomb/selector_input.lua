-- Custom FootBomb selector surfaces use the same input safeguards as MenuAPI.
-- No listeners, native input locks, or separate InputController ownership.
local Input = require("scripts/net-games/menuAPI/input")
local Config = require("scripts/ezlibs-custom/footbomb/constants").INPUT
local M = {}

local directions = {
    bomb = {Left = -1, Right = 1},
    navi = {Up = -1, Down = 1},
    direction = {Left = "Left", Up = "Up", Right = "Right"},
}

-- Suspend notifications cover even child menus that open and close between
-- two FootBomb ticks. A raw controller owner is shared by parent and child.
function M.bind(rep)
    rep.control:poll({}) -- choose polling, never callback delivery
    rep.control:on_suspend(function()
        if rep.selector_input then rep.selector_input.focus_lost = true end
    end)
    rep.control:on_resume(function()
        local st = rep.selector_input
        if st and st.focus_lost then st.focus_lost = not Input.guard(st, Config) end
    end)
end

function M.activate(rep, phase)
    assert(directions[phase], "unknown FootBomb selector")
    local st = {phase = phase, control_session = rep.control}
    rep.selector_input = st
    st.focus_lost = not Input.guard(st, Config)
end

function M.deactivate(rep)
    rep.selector_input = nil
    -- Only close this selector's exact child, never another activity's menu.
    local child = rep.selector_confirmation
    rep.selector_confirmation = nil
    if child and child:is_alive() then child:close() end
    if rep.control and rep.control:is_current() then
        rep.control:guard_input(0, Input.actions)
    end
end

function M.poll(rep, dt)
    local st = rep.selector_input
    if not st then return end
    local ctrl, owner = st.control_session:input()
    if not ctrl then st.focus_lost = true; return end
    if st.focus_lost then
        st.focus_lost = false
        Input.guard(st, Config)
    end
    local cancel, accept, direction, pressed = Input.step(st, ctrl, owner, Config, dt)
    -- A diagonal follows the selector's own axis, never the other axis.
    if st.phase == "bomb" then
        if direction == "UpLeft" or direction == "DownLeft" then direction = "Left" end
        if direction == "UpRight" or direction == "DownRight" then direction = "Right" end
    elseif st.phase == "navi" then
        if direction == "UpLeft" or direction == "UpRight" then direction = "Up" end
        if direction == "DownLeft" or direction == "DownRight" then direction = "Down" end
    end
    local value = pressed and directions[st.phase][direction]
    if value then
        local allowed = {}
        for action in pairs(directions[st.phase]) do allowed[action] = true end
        if st.phase ~= "direction" then
            allowed.UpLeft, allowed.UpRight, allowed.DownLeft, allowed.DownRight = true, true, true, true
        end
        Input.navigation_guard(st, ctrl, owner, allowed)
        return st.phase, "navigate", value
    end
    if cancel then
        if st.phase == "navi" then return st.phase, "back" end
        return
    end
    if accept then return st.phase, "confirm" end
end

-- Use a child MenuAPI session, so a held A that opened this menu cannot
-- immediately accept it. B or No returns to the previously active selector.
local function select_child(player_id, rep, spec)
    if not rep.control or not rep.control:is_current() then return nil end
    local MenuAPI = require("scripts/net-games/menuAPI/main")
    if MenuAPI.is_open(player_id) then return nil end
    spec.parent_session = rep.control
    local on_close = spec.on_close
    spec.on_close = function(reason, st)
        if rep.selector_confirmation == st.control_session then
            rep.selector_confirmation = nil
        end
        if on_close then on_close(reason, st) end
    end
    local promise = MenuAPI.select(player_id, spec)
    local st = MenuAPI.get_state(player_id)
    if st and st.control_session.parent == rep.control then
        rep.selector_confirmation = st.control_session
    end
    return promise
end

function M.confirm(player_id, rep, title)
    return select_child(player_id, rep, {
        type = "option_menu",
        title = title,
        rows = {{id = "yes", text = "Yes"}, {id = "no", text = "No"}},
        auto_cancel = false,
        visible_rows = 2,
        slice_config = {centered = true, counter = false},
    })
end

-- A power-up choice is mandatory while the match is active. B cannot skip
-- it; forced closure/transfer resolves nil and the controller tears down.
function M.choose_powerup(player_id, rep, role, rows)
    return select_child(player_id, rep, {
        type = "option_menu",
        title = role .. " Power-Up",
        rows = rows,
        auto_cancel = false,
        visible_rows = 3,
        vertical_navigation_priority = true,
        layout = {balance_cursor_padding = true, row_scale = 1.5},
        slice_config = {centered = true, counter = false},
        on_cancel = function() return true end,
    })
end

return M
