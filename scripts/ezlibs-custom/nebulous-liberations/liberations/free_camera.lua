-- Mission-owned free camera policy. The generic camera listener still excludes
-- Liberation areas, so only a live mission can authorize activation.
local Players = require("scripts/player-interface/main")
local M = { BUTTON = 1 }
local survey_log

function M.close(player_id)
    if Players.is_free_camera_active(player_id) then
        Players.deactivate_free_camera(player_id, false)
    end
end

function M.close_all(mission)
    for id in pairs(mission.player_sessions or {}) do M.close(id) end
end

-- Shared cinematics must take priority even over a completed liberator's
-- survey. Count overlapping sequences independently of their input locks.
function M.suspend(mission)
    mission.free_camera_suspensions=(mission.free_camera_suspensions or 0)+1
    M.close_all(mission)
    local released=false
    return function()
        if released then return end
        released=true
        mission.free_camera_suspensions=math.max(0,mission.free_camera_suspensions-1)
    end
end

function M.finish(mission)
    mission.free_camera_finished=true
    M.close_all(mission)
end

local function waiting_for_teammate(mission, session)
    for _,other in pairs(mission.player_sessions or {}) do
        if other~=session and not other.completed_turn and not other.disconnected
            and other:is_active() then return true end
    end
    return false
end

-- Common player/commander entry. The HUD lease belongs to the child camera,
-- so an existing hidden parent HUD is not accidentally toggled back on.
function M.activate_survey(mission, player_id, options)
    options=options or {}
    local Overlay=require("scripts/ezlibs-custom/nebulous-liberations/liberations/free_camera_overlay")
    local overlay=Overlay.new(mission,player_id)
    local ok,err=Players.activate_free_camera(player_id,Players.CameraMode.PlayerControlled,true,{
        parent=options.parent,start_position=options.start_position,hud="hidden",
        on_frame=function(dt,direction) overlay:update(dt,direction) end,
    })
    if not ok then return false,err end
    local camera=Players.get_camera_controller(player_id)
    local scope=camera and camera.input_session
    if not scope then
        Players.deactivate_free_camera(player_id,false)
        return false,"camera scope unavailable"
    end
    scope:on_close(function() overlay:close() end)
    local opened,why=pcall(overlay.open,overlay)
    if not opened or not why then
        Players.deactivate_free_camera(player_id,false)
        return false,opened and "camera overlay unavailable" or why
    end
    return true
end

local function activate(mission, session, player_id)
    -- One physical press can arrive both as tile interaction and virtual
    -- input. A camera already owning focus handles its own L/B exit.
    if Players.is_free_camera_active(player_id) then return end
    if mission.disposed or mission.needs_disposal or mission.party_cleanup_requested
        or mission.versus_result or mission.free_camera_finished
        or (mission.free_camera_suspensions or 0)>0 or mission.updating or not mission.begin_started
        or not session or not session:is_active()
        or Net.is_player_in_widget(player_id)
        or (Net.is_player_battling and Net.is_player_battling(player_id))
        or session.player:is_battling()
        or Players.get_active(player_id) then return end
    local input = Players.get_input_controller(player_id)
    if not input or input:get_input_owner() ~= nil then return end
    local state = Players.get_debug_state(player_id)
    local locks = state.capture.input_lock.count
    if session.completed_turn then
        -- Keep the exact completed-turn capture in place. Free camera adds
        -- its own reference-counted capture; closing it cannot unlock movement.
        -- Any additional capture (intro, loot, enemy death, etc.) still blocks.
        if locks~=1 or not Players.has_capture(player_id,"liberation:turn")
            or not waiting_for_teammate(mission,session) then return end
    else
        if locks>0 then return end
        if type(Net.is_player_input_locked)=="function" and Net.is_player_input_locked(player_id) then
            return
        end
    end
    local ok,err=M.activate_survey(mission, player_id)
    if not ok and err then
        survey_log=survey_log or require("scripts/logger/logger").register("nebulous-liberations"):register_subsystem("free_camera")
        survey_log:warn_data("Free camera unavailable",{player_id=player_id,error=tostring(err)})
    end
end

-- Reset the old L gesture when a battle/action hands off to waiting. The
-- normal owner-change guard covers the case where a menu still owns focus.
function M.arm_waiting(player_id)
    local input=Players.get_input_controller(player_id)
    if input and input:get_input_owner()==nil then input:require_release("ShoulderL") end
end

-- A movement-locked client may not send tile interactions. Use the same
-- canonical virtual-input controller as the camera/menu, without consuming
-- another owner's input or interpreting held/repeated L as a fresh press.
function M.poll_waiting(mission, session, player_id)
    if not session.completed_turn or not session:is_active() then return end
    local input=Players.get_input_controller(player_id)
    if input and input:get_input_owner()==nil and input:is_action_pressed("ShoulderL") then
        activate(mission,session,player_id)
    end
end

function M.handle(mission, session, player_id, button)
    if button ~= M.BUTTON then return false end
    -- Waiting players use virtual ShoulderL exclusively so a tile packet
    -- cannot bypass their freshly armed edge/release guard.
    if session and session.completed_turn then return true end
    activate(mission,session,player_id)
    return true
end
return M
