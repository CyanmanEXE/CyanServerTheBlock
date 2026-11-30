-- Net Games owns BN-style nameplate state, asset lifecycle and animations.
-- Displayer is used for font primitives and textbox keep-alive only.
local Displayer = require("scripts/displayer/displayer")
local FontSystem = require("scripts/displayer/font-system")
local NameplateClass = require("scripts/net-games/ui/nameplate")
local instance = NameplateClass:new(FontSystem)
instance:setTextAPI(Displayer.Text)
local Service = {}
-- The textbox renderer is authoritative for its lifetime, including forced
-- teardown and same-ID replacement. No dialogue caller can bypass cleanup.
local TextDisplay = require("scripts/displayer/text-display")
TextDisplay:onTextboxClose(function(player_id, box_id)
    instance:erase(player_id, nil, {_box_id = box_id}, true)
end)
function Service.is_attached(player_id, box_id)
    return instance:is_attached(player_id, box_id)
end
function Service.attach(player_id, player_data, box_id, box_data, cfg)
    return instance:attach(player_id, player_data, box_id, box_data, cfg)
end
function Service.begin_close(player_id, player_data, box_data, cfg)
    return instance:begin_close(player_id, player_data, box_data, cfg)
end
function Service.erase(player_id, player_data, box_data)
    return instance:erase(player_id, player_data, box_data)
end
function Service.cleanup_player(player_id)
    return instance:cleanupPlayer(player_id)
end
return Service
