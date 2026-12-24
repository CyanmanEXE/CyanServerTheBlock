-- FootBomb owns the phases and preview graphics. MenuAPI interprets input.
local Selector = require("scripts/net-games/menuAPI/selector")
local Config = require("scripts/ezlibs-custom/footbomb/constants").INPUT
local M = {}

local phases = {
    bomb = {axis="horizontal"},
    navi = {axis="vertical"},
    direction = {directions={Left="Left",Up="Up",Right="Right"}},
}

function M.bind(rep)
    rep.control:poll({})
    rep.control:on_resume(function()
        if rep.pending_selector then M.activate(rep,rep.pending_selector) end
    end)
end

function M.activate(rep,phase)
    local mode=assert(phases[phase],"unknown FootBomb selector")
    -- A round may advance while this participant has a managed child.
    -- Arm the new phase only after the match owns focus again.
    rep.pending_selector=nil
    if not rep.control:is_current() then
        if rep.selector_input then rep.selector_input:close() end
        rep.selector_input=nil
        if rep.control:is_alive() then rep.pending_selector=phase end
        return nil,"waiting for match focus"
    end
    local handle,err=Selector.open(rep.control,{
        phase=phase,axis=mode.axis,directions=mode.directions,input=Config,
    })
    rep.selector_input=handle
    return handle,err
end

function M.deactivate(rep)
    rep.pending_selector=nil
    local handle=rep.selector_input
    rep.selector_input=nil
    if handle then handle:close() end
    local child=rep.selector_confirmation
    rep.selector_confirmation=nil
    if child and child:is_alive() then child:close() end
end

function M.poll(rep,dt)
    if rep.pending_selector and rep.control:is_current() then
        M.activate(rep,rep.pending_selector)
    end
    local handle=rep.selector_input
    if not handle then return end
    local action,value=handle:poll(dt)
    if action=="cancel" then
        if handle.phase=="navi" then return "navi","back" end
        return
    end
    if action then return handle.phase,action,value end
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
