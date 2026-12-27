local EzLobby = require("scripts/activityAPI/lobby")
local createLogger = require("scripts/logger/logger").createLogger

local Log = createLogger({  
    filePath = "scripts/_DEBUGGING/Example-PVP/_FULL-log.log",
    minLevel = "debug",      -- log debug and above
    flushInterval = 5.0,
    maxBufferSize = 50,
    logIfChanged = true,  
})

Log:debug("PVP Script executed!")

local requests = {}
local questioned_requests = {}

Net:on("player_connect", function(event)
  requests[event.player_id] = {}
end)

Net:on("tile_interaction", function (event)
  Net.animate_player(event.player_id, "ITEM_GET", false)
end)

Net:on("player_disconnect", function(event)
  local player_id = event.player_id

  requests[player_id] = nil
  questioned_requests[player_id] = nil
end)

Net:on("actor_interaction", function(event)
  local player_id = event.player_id
  local other_id = event.actor_id

  if event.button ~= 0 then return end
  if not requests[player_id] or not EzLobby.can_start_battles({player_id,other_id}) then return end

  if requests[other_id] == nil then
    -- other_id is not a player id, since they're not registered in the request list
    return
  end

  local question

  if requests[player_id][other_id] then
    -- we're responding to the other player's request
    question = "Accept request?"
  else
    -- we're making a request for the other player

    if questioned_requests[player_id] then
      -- we've been asked if we want to request a fight
      -- but have not yet answered
      -- return here to prevent question spam due to interact spam
      return
    end

    local request_status = requests[other_id][player_id]

    if request_status then
      question = "Request again?"
    else
      question = "Request a battle?"
    end
  end

  local mugshot = Net.get_player_mugshot(player_id)

  Net.question_player(
    player_id,
    question,
    mugshot.texture_path,
    mugshot.animation_path
  )

  questioned_requests[player_id] = other_id
end)

Net:on("textbox_response", function(event)
  local player_id = event.player_id

  if event.response == 0 then
    -- response was no, no action needs to be taken
    questioned_requests[player_id] = nil
    return
  end

  local other_id = questioned_requests[player_id]

  if not requests[other_id] or not requests[player_id] or not EzLobby.can_start_battles({player_id,other_id}) then
    questioned_requests[player_id]=nil
    -- the other player disconnected, we were too slow
    return
  end

  if requests[player_id][other_id] then
    -- we're saying yes to the other player's request
    requests[player_id][other_id] = nil
    require("scripts/ezlibs-scripts/ezencounters/dispatch").initiate_pvp(player_id,other_id,{native=true})
  else
    -- we're making a request for the other player
    requests[other_id][player_id] = true
    Net.exclusive_player_emote(other_id, player_id, 7) -- sword emote
  end

  questioned_requests[player_id] = nil
end)
