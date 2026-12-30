-- Standalone configuration template; adapt to the existing liberation registry.
local M = {
  name = "ShadowMan",
  texture = "shadowman.png",
  animation = "shadowman.animation",
  attack_kind = "slash",
  directions = {}
}
local timings = { DOWN_RIGHT = 0.360, UP_RIGHT = 0.420, DOWN_LEFT = 0.360, UP_LEFT = 0.420 }
for direction, duration in pairs(timings) do
  M.directions[direction] = {
    idle = "IDLE_" .. direction,
    walk = "WALK_" .. direction,
    prepare = "ATTACK_PREPARE_" .. direction,
    attack = "ATTACK_" .. direction,
    hold = "ATTACK_HOLD_" .. direction,
    recover = "ATTACK_RECOVER_" .. direction,
    attack_seconds = duration,
    impact_seconds = 0.16
  }
end
function M.get_animation(direction, phase)
  local entry = assert(M.directions[direction], "Unsupported direction: " .. tostring(direction))
  return assert(entry[phase], "Unsupported phase: " .. tostring(phase))
end
return M
