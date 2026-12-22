-- Liberation Gate and NPC recruitment policy. No private party registry or mission state.
local Recruit = require("scripts/ezlibs-scripts/ezparty-interactions")
local Cache = require("scripts/ezlibs-scripts/ezcache")
local G = {}
local Limits = require("scripts/ezlibs-custom/nebulous-liberations/liberations/constants").TeamLimits

local function truthy(v)
    return v == true or v == 1 or v == "1" or (type(v) == "string" and v:lower() == "true")
end

-- Returns the selected mode ("region", "area", "none") and optional error.
-- A nonzero reference takes precedence; invalid references fail closed rather
-- than accidentally enabling actor recruitment throughout a map.
function G.configure(area, gate, mission_area_id)
    local npc = gate.type == "NPC" or gate.class == "NPC"
    local opts={activity="nebulous-liberations",mission_area_id=mission_area_id,selector=mission_area_id==nil,max_members=Limits.Total,actor=not npc}
    local p = gate.custom_properties or {}
    local ref = p["Party Area Trigger"]
    if ref ~= nil and ref ~= "" and tostring(ref) ~= "0" then
        local id = tonumber(ref)
        if not id or id <= 0 or id % 1 ~= 0 then return "none", "Invalid Party Area Trigger object reference." end
        -- Preload may already have removed the metadata rectangle from Net.
        -- Prefer the cache, but do not cache/remove an unrelated object on a
        -- malformed reference before its own object-registry handler runs.
        local object = (Cache.cache[tostring(area)] or {})[tostring(id)]
        if not object then
            local ok, found = pcall(Net.get_object_by_id, area, id)
            if ok then object = found end
        end
        if not object then return "none", "Party Area Trigger reference could not be resolved." end
        local registered, err = Recruit.register_party_area(area, object, opts)
        if not registered then return "none", err end
        return "region"
    end
    if truthy(p["Party Area"]) then
        opts.tile=true; opts.block_actor=npc
        Recruit.enable_area(area, opts)
        return "area"
    end
    return "none"
end

return G
