local Actor = require("scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_actor")
local RecoverEffect = require("scripts/ezlibs-custom/nebulous-liberations/utils/recover_effect")
local Direction = require("scripts/libs/direction")
local HPIndicators = require("scripts/ezlibs-custom/nebulous-liberations/liberations/hp_indicators")

local EnemyHelpers = {
  guardian_minimap_marker = { r = 230, g = 50, b = 40 },
  boss_minimap_color = { r = 170, g = 50, b = 170 }
}

-- Liberation movement briefly collapses the enemy bot, then restores the
-- scale captured from its template/spawn options after the destination
-- transfer. This also overrides any scale reconciliation caused by the
-- bot's ezbottriggers movement event.
local function animate_enemy_scale(bot_id, scale)
  if bot_id == nil or type(Net.animate_bot_properties) ~= "function" then
    return false
  end

  local config = {
    {
      properties = {
        { property = "ScaleX", value = scale, ease = "Linear" },
        { property = "ScaleY", value = scale, ease = "Linear" }
      },
      duration = 0
    }
  }

  local ok, err = pcall(Net.animate_bot_properties, bot_id, config)
  if not ok then
    print("[nebulous-liberations] Could not set moving enemy scale:", tostring(bot_id), tostring(err))
    return false
  end
  return true
end

local direction_suffix_map = {
  [Direction.DOWN_LEFT] = "DL",
  [Direction.DOWN_RIGHT] = "DR",
  [Direction.UP_LEFT] = "UL",
  [Direction.UP_RIGHT] = "UR",
}

-- Net.animate_bot does not await the sprite animation. Every actively
-- attacking template defines ATTACK_*, HOLD_* and IDLE_* states in its OW
-- animation. The caller waits for its actual ATTACK duration, holds the last
-- frame while the attack effect completes, then explicitly returns to IDLE.
local function animation_suffix_for(enemy)
  if not enemy or not enemy.id then return nil end
  return direction_suffix_map[Actor.direction(enemy)]
end

function EnemyHelpers.play_attack_animation(enemy)
  local suffix = animation_suffix_for(enemy)
  if not suffix or enemy.has_attack_animation == false then return false end
  Actor.animate(enemy, "ATTACK_" .. suffix)
  return true
end

function EnemyHelpers.hold_attack_animation(enemy)
  local suffix = animation_suffix_for(enemy)
  if not suffix or enemy.has_attack_hold ~= true then return false end
  Actor.animate(enemy, "HOLD_" .. suffix)
  return true
end

function EnemyHelpers.finish_attack_animation(enemy)
  local suffix = animation_suffix_for(enemy)
  if not suffix or enemy.has_attack_animation == false then return false end
  Actor.animate(enemy, "IDLE_" .. suffix)
  return true
end

function EnemyHelpers.update_name(enemy)
  if not enemy or enemy.id == nil then return end
  local display_name = enemy.display_name or enemy.battle_name or enemy.name or "Enemy"
  if enemy.player_id then
    if Net.is_player(enemy.player_id) and Net.get_player_area(enemy.player_id)==enemy.instance.area_id then
      require("scripts/ezlibs-custom/nebulous-liberations/liberations/versus_battle").sync_boss(enemy.instance)
    end
  else
    Net.set_bot_name(enemy.id, tostring(display_name) .. ": " .. tostring(enemy.health or 0))
  end
  HPIndicators.update_enemy_hp_for_enemy(enemy)
end

function EnemyHelpers.heal(enemy, amount)
  local previous_health = enemy.health

  enemy.health = math.min(math.ceil(enemy.health + amount), enemy.max_health)

  EnemyHelpers.update_name(enemy)

  if previous_health < enemy.health then
    return RecoverEffect:new(enemy.id):remove()
  else
    return Async.create_promise(function(resolve)
      resolve()
    end)
  end
end

function EnemyHelpers.face_position(enemy, x, y)
  x = x - (enemy.x + .5)
  y = y - (enemy.y + .5)

  Actor.face(enemy, Direction.diagonal_from_offset(x, y))
end

local function is_enemy_team_panel(panel)
  return panel ~= nil and (
    panel.type == "Dark Panel" or
    panel.type == "Item Panel" or
    panel.type == "Trap Panel"
  )
end

function EnemyHelpers.is_occupied_by_enemy(instance, x, y, z, ignored_enemy)
  if not instance or type(instance.enemies) ~= "table" then
    return false
  end

  x = math.floor(x)
  y = math.floor(y)
  z = math.floor(z)

  for _, enemy in ipairs(instance.enemies) do
    if enemy and enemy ~= ignored_enemy and enemy.id ~= nil
      and enemy.x ~= nil and enemy.y ~= nil and enemy.z ~= nil
      and math.floor(enemy.x) == x
      and math.floor(enemy.y) == y
      and math.floor(enemy.z) == z then
      if enemy.player_id and not instance.begin_started then return true end
      local ok, alive = pcall(Actor.live, enemy)
      if ok and alive then
        return true
      end
    end
  end

  return false
end

-- Liberation's enemy-owned territory is represented by the panel types
-- already used by enemy movement. Keep spawning and movement on the same rule.
function EnemyHelpers.can_spawn_on(instance, x, y, z)
  local panel = instance and instance:get_panel_at(x, y, z)
  return is_enemy_team_panel(panel)
    and not EnemyHelpers.is_occupied_by_enemy(instance, x, y, z)
end

local function occupied_by_liberator(instance,x,y,z)
  for _,session in pairs(instance.player_sessions or {}) do
    local p=session.player
    if p and p.x and p.y and p.z and math.floor(p.x)==math.floor(x)
      and math.floor(p.y)==math.floor(y) and math.floor(p.z)==math.floor(z) then return true end
  end
  return false
end

function EnemyHelpers.can_move_to(instance, x, y, z, moving_enemy)
  local panel = instance and instance:get_panel_at(x, y, z)
  return is_enemy_team_panel(panel)
    and not EnemyHelpers.is_occupied_by_enemy(instance, x, y, z, moving_enemy)
    and not occupied_by_liberator(instance,x,y,z)
end

-- takes instance to move player cameras
-- x, y, z should be floored
function EnemyHelpers.move(instance, enemy, x, y, z, direction)
  x = math.floor(x)
  y = math.floor(y)

  local slide_time = .5
  local hold_time = .25
  local startup_time = .25
  local animation_time = .042

  local co = coroutine.create(function()
    Async.await(Async.sleep(hold_time))
    if instance.disposed or not Actor.live(enemy) then return false end
    HPIndicators.hide_enemy(instance, enemy)

    for _, player in ipairs(instance.players) do
      Net.slide_player_camera(player.id, x + .5, y + .5, z, slide_time)
    end

    local area_id = enemy.player_id and instance.area_id or Net.get_bot_area(enemy.id)

    -- create blur
    local created, blur_bot_id = pcall(Net.create_bot,{
      texture_path = "/server/assets/ezlibs-custom/nebulous-liberations/bots/effects/blur.png",
      animation_path = "/server/assets/ezlibs-custom/nebulous-liberations/bots/effects/blur.animation",
      area_id = area_id,
      warp_in = false,solid=false,
      x = enemy.x + .5 + (1 / 32),
      y = enemy.y + .5 + (1 / 32),
      z = enemy.z + 1
    })

    if not created or not blur_bot_id then
      HPIndicators.show_enemy(instance,enemy)
      return false
    end
    -- animate blur
    Net.animate_bot(blur_bot_id, "DISAPPEAR")

    Async.await(Async.sleep(animation_time))
    if instance.disposed or not Actor.live(enemy) then
      pcall(Net.remove_bot,blur_bot_id);return false
    end

    -- Collapse the enemy during the panel transition. Keep its intended
    -- scale on the enemy instance so 1.0 and 1.5-sized enemies both restore
    -- correctly after the destination transfer.
    local restore_scale = tonumber(enemy.scale) or 1.0
    if restore_scale <= 0 or restore_scale ~= restore_scale
        or restore_scale == math.huge or restore_scale == -math.huge then
      restore_scale = 1.0
    end
    if not enemy.player_id then
      animate_enemy_scale(enemy.id, 0)
      -- Bot-only transition: never move the real player off-map or change
      -- their avatar scale. The player snaps between the two blur effects.
      local area_width = Net.get_width(area_id)
      Net.transfer_bot(enemy.id, area_id, false, area_width + 100, 0, 0)
    end

    Async.await(Async.sleep(slide_time + startup_time))
    if instance.disposed or not Actor.live(enemy) then
      pcall(Net.remove_bot,blur_bot_id);return false
    end

    -- animate blur
    Net.transfer_bot(
      blur_bot_id,
      area_id,
      false,
      x + .5 + (1 / 32),
      y + .5 + (1 / 32),
      z + 1
    )
    Net.animate_bot(blur_bot_id, "APPEAR")

    Async.await(Async.sleep(animation_time))

    local moved=false
    if not instance.disposed and Actor.live(enemy) then
      if direction then Actor.face(enemy,direction) end
      if enemy.player_id then
        moved=Actor.warp_player(enemy,x,y,z,direction)
      else
        local ok,result=pcall(Net.transfer_bot,enemy.id,area_id,false,x+.5,y+.5,z)
        moved=ok and result~=false
        if not moved then
          -- Restore the original panel if the destination transfer failed.
          pcall(Net.transfer_bot,enemy.id,area_id,false,enemy.x+.5,enemy.y+.5,enemy.z)
        end
        animate_enemy_scale(enemy.id,restore_scale)
        if moved then enemy.x,enemy.y,enemy.z=x,y,z end
      end
      HPIndicators.show_enemy(instance,enemy)
    end
    pcall(Net.remove_bot,blur_bot_id)
    Async.await(Async.sleep(hold_time))
    return moved
  end)

  return Async.promisify(co)
end


local function clear_destination(instance,enemy,x,y,z,special)
  if instance.disposed or not Actor.live(enemy) then return false end
  if special then
    local ok,tile=pcall(Net.get_tile,instance.area_id,x,y,z)
    if not ok or type(tile)~="table" or (tonumber(tile.gid) or 0)<=0
      or EnemyHelpers.is_occupied_by_enemy(instance,x,y,z,enemy) then return false end
  elseif not EnemyHelpers.can_move_to(instance,x,y,z,enemy) then return false end
  return not occupied_by_liberator(instance,x,y,z)
end

function EnemyHelpers.movement_style(enemy)
  return enemy.movement_style=="warp" and "warp" or "smooth"
end

-- All active template AI and manual move orders enter here. Special
-- attack/return movement can use any free solid panel; normal orders may
-- only enter existing enemy territory. The explicit move() remains a warp
-- primitive used for the Dark Hole respawn animation.
function EnemyHelpers.reposition(instance,enemy,x,y,z,direction,options)
  options=options or {}
  x,y,z=math.floor(x),math.floor(y),math.floor(z)
  if x==enemy.x and y==enemy.y and z==enemy.z then
    return Async.create_promise(function(resolve) resolve(true) end)
  end
  if not clear_destination(instance,enemy,x,y,z,options.special) then
    return Async.create_promise(function(resolve) resolve(false) end)
  end
  if EnemyHelpers.movement_style(enemy)=="warp" then
    return EnemyHelpers.move(instance,enemy,x,y,z,direction)
  end
  return EnemyHelpers.move_smooth(instance,enemy,x,y,z,direction,options.seconds_per_tile,options.special)
end

-- Smooth reposition for patterned OW bots. Unlike the legacy move() used by
-- boss/ambush attacks, this never transfers the bot away/offscreen. The
-- existing PlayerSession HP digits are hidden during movement as usual.
function EnemyHelpers.move_smooth(instance, enemy, x, y, z, direction, seconds_per_tile, special)
  local co = coroutine.create(function()
    x, y = math.floor(x), math.floor(y)
    if x == enemy.x and y == enemy.y and z == enemy.z then return true end
    if not clear_destination(instance,enemy,x,y,z,special) then
      print("[NL_AI][SMOOTH_MOVE_BLOCKED]", tostring(enemy.id),x,y,z)
      return
    end
    if enemy.player_id then
      HPIndicators.hide_enemy(instance,enemy)
      local moved=Actor.move_player(enemy,x,y,z,direction,.38)
      if Actor.live(enemy) and not instance.disposed then HPIndicators.show_enemy(instance,enemy) end
      return moved
    end
    if type(Net.animate_bot_properties) ~= "function" then
      print("[NL_AI][SMOOTH_MOVE_UNAVAILABLE]", tostring(enemy.id))
      return
    end
    local steps = math.abs(x - enemy.x) + math.abs(y - enemy.y)
    local per_tile = tonumber(seconds_per_tile) or 0.38
    if per_tile <= 0 or per_tile ~= per_tile or per_tile == math.huge then per_tile=0.38 end
    per_tile = math.max(0.30, math.min(0.70, per_tile))
    local duration = steps * per_tile
    if direction then Actor.face(enemy, direction) end
    HPIndicators.hide_enemy(instance, enemy)
    local frames = {{
      properties = {
        { property = "X", value = x + 0.5, ease = "Linear" },
        { property = "Y", value = y + 0.5, ease = "Linear" },
        { property = "Z", value = z, ease = "Linear" },
      },
      duration = duration,
    }}
    local ok, result = pcall(Net.animate_bot_properties, enemy.id, frames)
    if not ok or result == false then
      HPIndicators.show_enemy(instance, enemy)
      print("[NL_AI][SMOOTH_MOVE_FAILED]", tostring(enemy.id), tostring(result))
      return
    end
    Async.await(Async.sleep(duration))
    if instance.disposed or not Actor.live(enemy) then return false end
    enemy.x,enemy.y,enemy.z = x,y,z
    HPIndicators.show_enemy(instance, enemy)
    return true
  end)
  return Async.promisify(co)
end

function EnemyHelpers.offset_position_with_direction(position, direction)
  position = {
    x = position.x,
    y = position.y,
    z = position.z
  }

  if direction == Direction.DOWN_LEFT then
    position.y = position.y + 1
  elseif direction == Direction.DOWN_RIGHT then
    position.x = position.x + 1
  elseif direction == Direction.UP_LEFT then
    position.x = position.x - 1
  elseif direction == Direction.UP_RIGHT then
    position.y = position.y - 1
  end

  return position
end

function EnemyHelpers.chebyshev_tile_distance(enemy, x, y)
  local xdiff = math.abs(enemy.x - math.floor(x))
  local ydiff = math.abs(enemy.y - math.floor(y))
  return math.max(xdiff, ydiff)
end

-- uses chebyshev_tile_distance
function EnemyHelpers.find_closest_player_session(instance, enemy)
  local closest_session
  local closest_distance = math.huge

  for _, player_session in pairs(instance.player_sessions) do
    local player = player_session.player

    if player_session.health == 0 or player.z ~= enemy.z then
      goto continue
    end

    local distance = EnemyHelpers.chebyshev_tile_distance(enemy, player.x, player.y)

    if distance < closest_distance then
      closest_distance = distance
      closest_session = player_session
    end

    ::continue::
  end

  return closest_session
end

local function normalize_enemy_name(value)
  if value == nil then return nil end
  local name = tostring(value)
  -- Some battle packages expose the visible bot name (e.g. "BigBrute: 80")
  -- instead of the registered enemy alias.
  name = name:gsub("%s*:%s*%-?%d+%s*$", "")
  return string.lower(name)
end

function EnemyHelpers.sync_health(enemy, results, encounter_data)
  if not enemy or type(results) ~= "table" then return false end
  local reported_enemies = results.enemies or results.Enemies
  if type(reported_enemies) ~= "table" or #reported_enemies == 0 then
    return false
  end

  local expected_names = {}
  local template_name = normalize_enemy_name(enemy.template_name)
  local battle_name = normalize_enemy_name(enemy.battle_name or enemy.name)
  if template_name then expected_names[#expected_names + 1] = template_name end
  if battle_name and battle_name ~= template_name then
    expected_names[#expected_names + 1] = battle_name
  end
  if #expected_names == 0 then return false end

  for _, data in ipairs(reported_enemies) do
    if type(data) == "table" then
      local reported_names = {}
      -- Lua's ipairs stops at the first nil, so append the fields explicitly.
      for _, field_name in ipairs({"ID", "id", "name", "Name", "bot_name", "enemy_name", "EnemyName"}) do
        local normalized = normalize_enemy_name(data[field_name])
        if normalized then
          reported_names[#reported_names + 1] = normalized
        end
      end
      local reported_health = tonumber(data.Health)
      if reported_health == nil then reported_health = tonumber(data.health) end
      for _, reported_name in ipairs(reported_names) do
        for _, expected_name in ipairs(expected_names) do
          if reported_name == expected_name and reported_health ~= nil then
            enemy.health = math.max(0, reported_health)
            EnemyHelpers.update_name(enemy)
            return true
          end
        end
      end
    end
  end

  -- Engine IDs are not always the template alias. A single surviving enemy
  -- from a MULTI-enemy battle is NOT necessarily the persistent world bot.
  -- Only allow the ID fallback when the encounter definition confirms that
  -- exactly one enemy was spawned in the first place.
  local configured_enemies = encounter_data and encounter_data.enemies
  if type(configured_enemies) == "table" and #configured_enemies == 1
      and #reported_enemies == 1 and type(reported_enemies[1]) == "table" then
    local reported_health = tonumber(reported_enemies[1].Health)
    if reported_health == nil then
      reported_health = tonumber(reported_enemies[1].health)
    end
    if reported_health ~= nil then
      enemy.health = math.max(0, reported_health)
      EnemyHelpers.update_name(enemy)
      return true
    end
  end

  return false
end

return EnemyHelpers
