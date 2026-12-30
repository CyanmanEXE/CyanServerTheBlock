-- A room owns a single temporary weather slot. A later cast replaces it.
local M={}
local function service()
    return rawget(_G,"__real_weather_initialized") or require("scripts/real_weather/main")
end
function M.trigger(enemy,event)
    local cfg=enemy and enemy.weather
    local room=enemy and enemy.instance
    if not cfg or cfg.trigger~=event or not room or room.disposed or not room.area_id then return end
    local ok,applied=pcall(function()
        return service().set_temporary(room.area_id,cfg.condition,cfg.intensity)
    end)
    if ok and applied then
        room.weather_turns=cfg.turns
    else
        print("[NL_WEATHER] Could not apply",room.area_id,cfg.condition,tostring(applied))
    end
end
function M.clear(room)
    if not room.weather_turns then return end
    room.weather_turns=nil
    service().clear_temporary(room.area_id)
end
-- Run before the Darkloid phase, including rooms with no present players.
function M.end_player_phase(room)
    if not room.weather_turns then return end
    room.weather_turns=room.weather_turns-1
    if room.weather_turns<=0 then M.clear(room) end
end
return M
