-- Composition root: constructors do not import one another or register events.
local services = {}
services.party = require("scripts/activityAPI/internal/party")(services)
services.map = require("scripts/activityAPI/internal/map")(services)
services.lobby = require("scripts/activityAPI/internal/lobby")(services)
function services.install() services.lobby.install() end
return services
