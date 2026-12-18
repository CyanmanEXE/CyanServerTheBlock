local EzLobby = require("scripts/ezlibs-scripts/ezlobby")
local PlayerControl = require("scripts/player-interface/main")
EzLobby.install()
--[[
* ---------------------------------------------------------- *
             CyberSimon Says (minigame) by Indiana
     (PlayerControl capture, facing/placement, and sprite-safe jitter)
* ---------------------------------------------------------- *
]]--

local createLogger = require("scripts/logger/logger").createLogger

local Log = createLogger({  
    filePath = "scripts/_DEBUGGING/Simon-Says/_FULL-log.log",
    minLevel = "debug",
    flushInterval = 5.0,
    maxBufferSize = 50,
    logIfChanged = true,  
})

local games = require("scripts/net-games/main")

local simon_cache = {}
local simon_players = {}
local pending_questions = {}
local simon_optional_properties = { "NPC", "NPC Mug", "Time", "Limit" }

local defaults = {
  time_limit = 60,
  default_npc = "/server/assets/simon-says/normal-navi-bn4_green",
  default_npc_mug = "/server/assets/simon-says/normal-navi-bn4_green-mug",
  total_answers = 60
}

local function async(p)
  local co = coroutine.create(p)
  return Async.promisify(co)
end
local function await(v) return Async.await(v) end

local function removeValue(array, valueToRemove)
  for i, v in ipairs(array) do
    if v == valueToRemove then
      table.remove(array, i)
      return
    end
  end
end

--=====================================================
-- Input/Indicator mapping (virtual_input -> indicator anim state)
--=====================================================
local INPUT_CHOICES = { "Interact", "Shoulder L","Shoulder R", "Move Down", "Move Left", "Move Right", "Move Up" }

-- Overlay Z band.
--
-- Cosmetic bots ride at player.z + 3 (see net-games set_cosmetic). Overlays
-- must clear that band so cosmetics don't occlude them, but the engine also
-- couples Z with a visual (-Z/2, -Z/2) map-space shift (see
-- net-games convertOffsets). So whenever we raise Z above the original
-- (working) baseline, we must add +lift/2 to map X and Y to keep the sprite
-- in the same visual screen position.
--
-- Both overlays are lifted by the same amount (4 units) to preserve their
-- original 2-unit relative offset (chat was at +0, indicator was at +2).
local OVERLAY_Z_LIFT       = 4
local OVERLAY_XY_COMP        = OVERLAY_Z_LIFT / 2   -- = 2

-- Original (pre-cosmetic) indicator Z relative to simon.z. Keep this so the
-- indicator's vertical spacing relative to the chat is preserved.
local INDICATOR_ORIGINAL_Z_OFFSET = 2

local INDICATOR_STATE = {
  ["Interact"]   = "A",
  ["Confirm"]    = "A",
  ["Shoulder L"] = "LS",
  ["Shoulder R"] = "RS",
  ["Move Down"]  = "D",
  ["Move Left"]  = "L",
  ["Move Right"] = "R",
  ["Move Up"]    = "U",
}

local function is_simon_button(name)
  return name == "Interact" or name == "Confirm" or name == "Shoulder L" or name == "Shoulder R"
      or name == "Move Up" or name == "Move Down" or name == "Move Left" or name == "Move Right"
end

-- Simon's spawned bot always plays IDLE_DR (Down Right); in ONB's map-space
-- coordinates this faces +X. Set the player on that side and have them look
-- back Up Left. Only use player movement/animation APIs already used by the
-- rest of this server; no same-area transfer is needed.
local SIMON_FRONT_X = 1
local SIMON_FRONT_Y = 0
local SIMON_PLAYER_IDLE = "IDLE_UL"

local IDLE_BY_DIRECTION = {
  ["Up Left"] = "IDLE_UL", ["Up Right"] = "IDLE_UR",
  ["Down Left"] = "IDLE_DL", ["Down Right"] = "IDLE_DR",
}

local function move_player_to(player_id, x, y, z)
  for _, method in ipairs({"move_player", "set_player_position"}) do
    local fn = Net[method]
    if type(fn) == "function" then
      local ok, result = pcall(fn, player_id, x, y, z)
      if ok and result ~= false then return true end
    end
  end
  return false
end

local function position_player_for_simon(player_id, simon, p)
  local x = simon.x + SIMON_FRONT_X
  local y = simon.y + SIMON_FRONT_Y
  local z = simon.z
  if not move_player_to(player_id, x, y, z) then
    Log:warn("Unable to position player in front of Simon", {player_id=player_id, area=p.area})
    return false
  end
  p.positioned = true
  -- This sets the visible facing even while native movement is locked.
  Net.animate_player(player_id, SIMON_PLAYER_IDLE, true)
  Log:debug("Placed player in front of Simon", {player_id=player_id, x=x, y=y, z=z, facing=SIMON_PLAYER_IDLE})
  return true
end

local function restore_player_placement(player_id, p)
  if not p or not p.positioned or not p["return"] then return end
  local pos = p["return"]
  if move_player_to(player_id, pos.x, pos.y, pos.z) then
    local idle = IDLE_BY_DIRECTION[p.return_direction]
    if idle then Net.animate_player(player_id, idle, true) end
  else
    Log:warn("Could not restore Simon Says entry position", {player_id=player_id})
  end
end

-- Net.move_bot changes a bot's walking state; this indicator's WALK states
-- deliberately have no frames. Jitter its world X/Y *sprite properties*
-- instead, explicitly pinning the chosen frame on every keyframe. This avoids
-- revealing the full indicators.png sheet after a wrong answer.
local function jiggle_indicator(player_id, simon, indicator_state)
  local bot_id = player_id .. "-map-indicator"
  local base_x = simon.x - 0.1 + OVERLAY_XY_COMP
  local base_y = simon.y - 0.9 + OVERLAY_XY_COMP
  local offsets = {
    {-0.025, 0.025}, {0, 0}, {0.025, -0.05}, {0, 0},
  }
  local keyframes = {}
  for _, off in ipairs(offsets) do
    keyframes[#keyframes + 1] = {
      properties = {
        {property="Animation", value=indicator_state},
        {property="X", value=base_x + off[1]},
        {property="Y", value=base_y + off[2]},
      },
      duration = 0.1,
    }
  end
  Net.animate_bot_properties(bot_id, keyframes)
end

--=====================================================
-- SPAWN SIMON NPCS
--=====================================================
local function spawn_simon()
  local areas = Net.list_areas()
  for _, area_id in next, areas do
    area_id = tostring(area_id)
    simon_cache[area_id] = simon_cache[area_id] or {}

    local objects = Net.list_objects(area_id)
    for _, object_id in next, objects do
      local object = Net.get_object_by_id(area_id, object_id)
      object_id = tostring(object_id)

      if object.type == "Simon Says" then
        local simon_id = object.name .. "-simon-" .. area_id
        simon_cache[area_id][simon_id] = object
        local simon_obj = simon_cache[area_id][simon_id]

        Net.remove_object(area_id, object_id)
        print("[simonsays] Found '" .. simon_obj.name .. "' playing Simon Says in " .. area_id .. ".tmx")

        for _, prop_name in pairs(simon_optional_properties) do
          if not simon_obj.custom_properties[prop_name] then
            print("   " .. prop_name .. " not set (default was used)")
          else
            print("   " .. prop_name .. " = " .. tostring(simon_obj.custom_properties[prop_name]))
          end
        end

        if not simon_obj.custom_properties["NPC"] then
          simon_obj.custom_properties["NPC Animation"] = defaults.default_npc .. ".animation"
          simon_obj.custom_properties["NPC Texture"]   = defaults.default_npc .. ".png"
        else
          simon_obj.custom_properties["NPC Animation"] = simon_obj.custom_properties["NPC"] .. ".animation"
          simon_obj.custom_properties["NPC Texture"]   = simon_obj.custom_properties["NPC"] .. ".png"
        end

        if not simon_obj.custom_properties["NPC Mug"] then
          simon_obj.custom_properties["NPC Mug Animation"] = defaults.default_npc_mug .. ".animation"
          simon_obj.custom_properties["NPC Mug Texture"]   = defaults.default_npc_mug .. ".png"
        else
          simon_obj.custom_properties["NPC Mug Animation"] = simon_obj.custom_properties["NPC Mug"] .. ".animation"
          simon_obj.custom_properties["NPC Mug Texture"]   = simon_obj.custom_properties["NPC Mug"] .. ".png"
        end

        if not simon_obj.custom_properties["Time"] then
          simon_obj.custom_properties["Time"] = defaults.time_limit
        end
        if not simon_obj.custom_properties["Limit"] then
          simon_obj.custom_properties["Limit"] = defaults.total_answers
        end

        Net.create_bot(simon_id, {
          name="",
          area_id=area_id,
          texture_path=simon_obj.custom_properties["NPC Texture"],
          animation_path=simon_obj.custom_properties["NPC Animation"],
          animation="IDLE_DR",
          x=simon_obj.x, y=simon_obj.y, z=simon_obj.z,
          solid=true,
          warp_in=false
        })
        Log:debug("Server booted")
        Log:debug("Created Simon Bot")
      end
    end
  end
end

spawn_simon()

Net:on("player_disconnect", function(event)
  local pid = event.player_id
  local pending=pending_questions[pid]
  if pending then pending.simon.occupied=false; pending_questions[pid]=nil end
  local p = simon_players[pid]
  if not p then return end

  local area_id = p.area or Net.get_player_area(pid)
  local actor_id = p.actor
  if simon_cache[area_id] and simon_cache[area_id][actor_id] then
    simon_cache[area_id][actor_id].occupied = false
  end

  simon_players[pid] = nil
  if p.lobby_id then EzLobby.finish(p.lobby_id,"disconnect") end
end)

--=====================================================
-- GAME LOGIC
--=====================================================
local function simon_says_press(player_id)
  return async(function()
    local p = simon_players[player_id]
    if not p or p.cleaning_up or not EzLobby.owns(player_id,p.lobby_id,"simon-says","player","active") then return end

    local simon = simon_cache[p.area] and simon_cache[p.area][p.actor]
    if not simon then return end

    games.remove_map_element("indicator", player_id)
    await(Async.sleep(0.1))
    if simon_players[player_id]~=p or p.cleaning_up
        or not EzLobby.owns(player_id,p.lobby_id,"simon-says","player","active") then return end

    math.randomseed(os.time())

    local possibilities = {}
    for _, v in ipairs(INPUT_CHOICES) do possibilities[#possibilities+1] = v end
    removeValue(possibilities, p.current)

    local random_index = math.random(1, #possibilities)
    p.current = possibilities[random_index]
    p.active = true

    local indicator_state = INDICATOR_STATE[p.current] or "A"

    games.add_map_element(
      "indicator",
      player_id,
      "/server/assets/simon-says/indicators.png",
      "/server/assets/simon-says/indicators.animation",
      indicator_state,
      simon.x - 0.1 + OVERLAY_XY_COMP,
      simon.y - 0.9 + OVERLAY_XY_COMP,
      simon.z + INDICATOR_ORIGINAL_Z_OFFSET + OVERLAY_Z_LIFT
    )
  end)
end

local function end_game_cleanup(player_id, reason, simon)
  return async(function()
    local p = simon_players[player_id]
    Log:debug(tostring(player_id) .. " " .. reason, {score = p and p.score or 0})
    
    if not p or p.cleaning_up then return end
    p.cleaning_up=true
    p.active=false

    Net.fade_player_camera(player_id, {r=0,g=0,b=0,a=255}, 0.5)
    await(Async.sleep(0.75))
    if simon_players[player_id]~=p or not Net.is_player(player_id) then return end

    games.remove_ui_element("board", player_id)
    games.remove_map_element("chat", player_id)
    games.remove_map_element("indicator", player_id)
    games.remove_countdown("simon_says", player_id)
    games.remove_text("simon_says_answers", player_id)

    if Net.get_player_area(player_id)==p.area then restore_player_placement(player_id, p) end
    PlayerControl.restore_hud(player_id, "simon-says")

    Net.fade_player_camera(player_id, {r=0,g=0,b=0,a=0}, 0.5)
    await(Async.sleep(0.75))
    if simon_players[player_id]~=p or not Net.is_player(player_id) then return end

    if simon then simon.occupied = false end
    simon_players[player_id] = nil

    PlayerControl.release_capture(player_id, "simon-says")
    if p.lobby_id then EzLobby.finish(p.lobby_id,"simon_finished") end
  end)
end

local function greet_simon(actor_id, player_id)
  return async(function()
    local area_id = Net.get_player_area(player_id)
    local simon = simon_cache[area_id] and simon_cache[area_id][actor_id]
    if not simon or simon_players[player_id] or pending_questions[player_id] then return end
    if not EzLobby.can_enter(player_id,"simon-says",{area_id=area_id}) then return end

    if simon.occupied == true then
      Net.message_player(
        player_id,
        "CyberSimon Says... give me a minute to finish this game.",
        simon.custom_properties["NPC Mug Texture"],
        simon.custom_properties["NPC Mug Animation"]
      )
      return
    end

    simon.occupied = true
    local question={simon=simon}
    pending_questions[player_id]=question

    local decision = await(Async.question_player(
      player_id,
      "Hey, you! Wanna play a little game?",
      simon.custom_properties["NPC Mug Texture"],
      simon.custom_properties["NPC Mug Animation"]
    ))

    if pending_questions[player_id]~=question then return end
    pending_questions[player_id]=nil
    if not Net.is_player(player_id) then simon.occupied=false; return end
    if decision ~= 1 then
      simon.occupied = false
      Net.message_player(
        player_id,
        "Aw, c'mon. Are you sure? Oh well.",
        simon.custom_properties["NPC Mug Texture"],
        simon.custom_properties["NPC Mug Animation"]
      )
      return
    end

    -- The consent textbox yields; reserve the activity only after checking
    -- the player's current area, identity and availability again.
    if Net.get_player_area(player_id)~=area_id or simon_players[player_id] then
      simon.occupied=false; return
    end
    local lobby=EzLobby.start_solo("simon-says",player_id,{lobby={area_id=area_id}})
    if not lobby then simon.occupied=false; return end
    if not EzLobby.commit(lobby.id) then
      EzLobby.finish(lobby.id,"entry_failed"); simon.occupied=false; return
    end
    PlayerControl.acquire_capture(player_id,"simon-says")
    Log:debug(player_id.." Played with simon")
    simon_players[player_id]={}
    local p = simon_players[player_id]
    p.lobby_id = lobby.id
    p.actor = actor_id
    p.area = area_id
    p.score = 0
    p.active = false
    p.current = nil
    p["return"] = Net.get_player_position(player_id)
    p.return_direction = Net.get_player_direction(player_id)
    p.positioned = false
    local function current()
      return simon_players[player_id]==p and not p.cleaning_up and Net.is_player(player_id)
        and EzLobby.owns(player_id,p.lobby_id,"simon-says","player","active")
    end

    Net.fade_player_camera(player_id, {r=0,g=0,b=0,a=255}, 0.5)
    await(Async.sleep(0.75))
    if not current() then return end

    PlayerControl.suppress_hud(player_id, "simon-says")
    position_player_for_simon(player_id, simon, p)

    games.add_ui_element(
      "board",
      player_id,
      "/server/assets/simon-says/board.png",
      "/server/assets/simon-says/board.animation",
      "UI",
      2, 2, 100
    )

    games.spawn_countdown("simon_says", player_id, 22, 15, tonumber(simon.custom_properties["Time"]), false)
    await(Async.sleep(0.1))
    if not current() then return end
    games.pause_countdown("simon_says", player_id)

    games.draw_text("simon_says_answers", player_id, "00", 32, 39, 100, "THICK", 2.0)

    Net.fade_player_camera(player_id, {r=0,g=0,b=0,a=0}, 0.5)
    await(Async.sleep(0.75))
    if not current() then return end

    -- Keep native movement locked while the board and instructions are
    -- visible. Textboxes still receive native Confirm, just as the existing
    -- winning/losing dialogs do while this capture is active.
    Net.message_player(player_id, "Now it's time for... \"CyberSimon Says\"! Yeahh! Whoo! Whoo!",
      simon.custom_properties["NPC Mug Texture"], simon.custom_properties["NPC Mug Animation"])
    Net.message_player(player_id, "All you have to do is push the button that I tell you to!",
      simon.custom_properties["NPC Mug Texture"], simon.custom_properties["NPC Mug Animation"])
    Net.message_player(player_id, "The time limit is... " .. tostring(simon.custom_properties["Time"]) .. " seconds!",
      simon.custom_properties["NPC Mug Texture"], simon.custom_properties["NPC Mug Animation"])
    Net.message_player(player_id, "You win if you can press the correct button " .. tostring(simon.custom_properties["Limit"]) .. " times!",
      simon.custom_properties["NPC Mug Texture"], simon.custom_properties["NPC Mug Animation"])
    await(Async.message_player(player_id, "Good luck!",
      simon.custom_properties["NPC Mug Texture"], simon.custom_properties["NPC Mug Animation"]))

    await(Async.sleep(1)); if not current() then return end; Net.play_sound_for_player(player_id, "/server/assets/simon-says/count.ogg")
    await(Async.sleep(1)); if not current() then return end; Net.play_sound_for_player(player_id, "/server/assets/simon-says/count.ogg")
    await(Async.sleep(1)); if not current() then return end; Net.play_sound_for_player(player_id, "/server/assets/simon-says/count.ogg")
    await(Async.sleep(1)); if not current() then return end; Net.play_sound_for_player(player_id, "/server/assets/simon-says/game_start.ogg")

    games.add_map_element(
      "chat",
      player_id,
      "/server/assets/simon-says/chat.png",
      "/server/assets/simon-says/chat.animation",
      "UI",
      simon.x - 0.8 + OVERLAY_XY_COMP,
      simon.y - 1.1 + OVERLAY_XY_COMP,
      simon.z + OVERLAY_Z_LIFT
    )

    -- The capture acquired before showing the UI remains active throughout
    -- the countdown, game, and end sequence; don't duplicate/release it here.
    games.resume_countdown("simon_says", player_id)

    await(Async.sleep(0.05))
    if current() then simon_says_press(player_id) end
  end)
end

Net:on("player_area_transfer", function(event)
  local pid=event.player_id
  local p=simon_players[pid]
  if p and Net.get_player_area(pid)~=p.area then
    end_game_cleanup(pid,"area_changed",simon_cache[p.area] and simon_cache[p.area][p.actor])
  end
end)

Net:on("actor_interaction", function(event)
  if event.button == 0 and string.find(event.actor_id, "-simon-") then
    greet_simon(event.actor_id, event.player_id)
  end
end)

Net:on("virtual_input", function(event)
  return async(function()
    local pid = event.player_id
    local p = simon_players[pid]
    if not p or p.active ~= true or p.cleaning_up
        or not EzLobby.owns(pid,p.lobby_id,"simon-says","player","active") then return end

    for _, btn in next, event.events do
      local pressed = (btn.state == 1 or btn.state == 4)
      if pressed and is_simon_button(btn.name) then
        local name = btn.name
        if name == "Confirm" then name = "Interact" end

        p.active = false

        if name == p.current then
          Net.play_sound_for_player(pid, "/server/assets/simon-says/correct.ogg")
          p.score = (p.score or 0) + 1

          if p.score < 10 then
            games.update_text("simon_says_answers", pid, "0" .. tostring(p.score))
          else
            games.update_text("simon_says_answers", pid, tostring(p.score))
          end

          local simon = simon_cache[p.area] and simon_cache[p.area][p.actor]
          if not simon then return end

          if p.score < tonumber(simon.custom_properties["Limit"]) then
            await(Async.sleep(0.08))
            simon_says_press(pid)
            return
          end

          games.pause_countdown("simon_says", pid)
          Net.play_sound_for_player(pid, "/server/assets/simon-says/succeed.ogg")

          await(Async.message_player(pid, "Wonderful!! Congratulations!!",
            simon.custom_properties["NPC Mug Texture"], simon.custom_properties["NPC Mug Animation"]))

          await(end_game_cleanup(pid, "Won", simon))
          return

        else
          Net.play_sound_for_player(pid, "/server/assets/simon-says/wrong_answer.ogg")

          local simon = simon_cache[p.area] and simon_cache[p.area][p.actor]
          if simon then
            -- Explicit world-property keyframes preserve the button's chosen
            -- animation; moving the bot via Net.move_bot can trigger its
            -- empty WALK states and display the entire atlas.
            jiggle_indicator(pid, simon, INDICATOR_STATE[p.current] or "A")
            await(Async.sleep(0.4))
          end

          await(Async.sleep(0.08))
          simon_says_press(pid)
          return
        end
      end
    end
  end)
end)

Net:on("countdown_ended", function(event)
  if event.countdown_id~="simon_says" then return end
  return async(function()
    local pid = event.player_id
    local p = simon_players[pid]
    if not p or p.cleaning_up or not EzLobby.owns(pid,p.lobby_id,"simon-says","player","active") then return end
    p.active = false

    local simon = simon_cache[p.area] and simon_cache[p.area][p.actor]

    if simon then
      Net.play_sound_for_player(pid, "/server/assets/simon-says/time_up.ogg")
      await(Async.message_player(pid,
        "Too bad!! And you were so close, too. Please play again soon!",
        simon.custom_properties["NPC Mug Texture"],
        simon.custom_properties["NPC Mug Animation"]
      ))
    end

    await(end_game_cleanup(pid, "Lost", simon))
  end)
end)