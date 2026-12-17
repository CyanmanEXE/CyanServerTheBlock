-- Mission-owned free camera policy. The generic camera listener still excludes
-- Liberation areas, so only a live mission can authorize activation.
local Players = require("scripts/player-interface/main")
local M = { BUTTON = 1 }

function M.close(player_id)
    if Players.is_free_camera_active(player_id) then
        Players.deactivate_free_camera(player_id, false)
    end
end

function M.close_all(mission)
    for id in pairs(mission.player_sessions or {}) do M.close(id) end
end

function M.handle(mission, session, player_id, button)
    if button ~= M.BUTTON then return false end
    -- The camera owns virtual ShoulderL/Cancel while active. Do not toggle
    -- again from a tile event; one physical press must not toggle twice.
    if Players.is_free_camera_active(player_id) then return true end
    if mission.disposed or mission.updating or not mission.begin_started
        or not session or session.disconnected or session.completed_turn
        or not Net.is_player(player_id) or Net.get_player_area(player_id) ~= mission.area_id
        or Net.is_player_in_widget(player_id)
        or (Net.is_player_battling and Net.is_player_battling(player_id))
        or (session.player and session.player:is_battling())
        or Players.get_active(player_id) then return true end
    local input = Players.get_input_controller(player_id)
    if not input or input:get_input_owner() ~= nil then return true end
    local state = Players.get_debug_state(player_id)
    if state.capture.input_lock.count > 0 then return true end
    if type(Net.is_player_input_locked) == "function" and Net.is_player_input_locked(player_id) then
        return true
    end
    Players.activate_free_camera(player_id, Players.CameraMode.PlayerControlled, true)
    return true
end
return M
