-- Standalone regression for Liberation Mission Selector return tiles.
-- Run from server root: lua scripts/ezlibs-custom/nebulous-liberations/liberations/tests/test_mission_selector_return.lua
local function same(actual, expected, reason)
    assert(actual == expected, tostring(reason) .. " expected " .. tostring(expected)
        .. " got " .. tostring(actual))
end

local LOG = {}
for _, name in ipairs({"info_data", "error_data", "warn_data", "debug_data", "error", "warn", "info", "debug"}) do
    LOG[name] = function() end
end
LOG.register_subsystem = function() return LOG end
package.preload["scripts/logger/logger"] = function()
    return { register = function() return LOG end }
end

local Direction = {
    to_vector = function(dir)
        local vectors = {
            ["Up"] = {x=-0.5,y=-0.5}, ["Down"] = {x=0.5,y=0.5},
            ["Left"] = {x=-0.5,y=0.5}, ["Right"] = {x=0.5,y=-0.5},
            ["Up Left"] = {x=-1,y=0}, ["Up Right"] = {x=0,y=-1},
            ["Down Left"] = {x=0,y=1}, ["Down Right"] = {x=1,y=0},
        }
        return vectors[dir]
    end,
}
package.preload["scripts/ezlibs-scripts/direction"] = function() return Direction end
local registered_event, chosen = nil, "mission:DEBUGLIB"
package.preload["scripts/ezlibs-scripts/eznpcs/eznpcs"] = function()
    return { add_event = function(event) registered_event = event end }
end
package.preload["scripts/net-games/menuAPI/main"] = function()
    return {
        select = function(_, spec)
            same(spec.type, "profile_list", "menu type")
            same(spec.profile.mug_state, "IDLE", "mugshot state")
            same(spec.profile_layout, "inline", "single profile layout")
            same(spec.title, "Liberations", "menu title")
            same(spec.profile.lines, nil, "no details")
            same(spec.on_move, nil, "no profile replacement on selection")
            same(spec.auto_cancel, true, "automatic Cancel")
            same(spec.scrollbar, true, "selection scrollbar")
            return chosen
        end,
    }
end

async = function(callback) return callback() end
await = function(value) return value end
local object = { id=272, x=10.25, y=20.75, z=3,
    custom_properties = {Direction="Down Left"} }
local player_areas = {P="default"}
local transfer_events = {}
Net = {
    list_areas = function() return {"default", "DEBUGLIB", "LiberationEasyMode", "liberation_clone"} end,
    get_area_name = function(area) return area end,
    list_objects = function(area)
        return area ~= "default" and {"config", "spawn", "boss", "hole"} or {} end,
    get_object_by_id = function(area, id)
        if area == "default" and id == 272 then return object end
        if area ~= "default" and id == "config" then return {
            type="Liberation Config", custom_properties={
                ["Liberation Tileset"] = "test.tsx", ["Target Phase Count"] = "10", ["Target Player Count"] = "3", ["Minimum Target Phase Count"] = "1", ["Max Order Points"] = "40"
            }
        } end
        if area ~= "default" and id == "spawn" then
            return { name="Spawn", type="Spawn Point" }
        end
        if id == "boss" then return {type="Boss Dark Panel"} end
        if id == "hole" then return {type="Dark Hole"} end
        return nil
    end,
    get_player_area = function(id) return player_areas[id] end,
    get_player_position = function() return {x=1,y=2,z=3} end,
    is_player = function() return true end,
    get_spawn_position = function() return {x=90.5,y=91.5,z=0} end,
    transfer_player = function(id, area, warp, x, y, z)
        transfer_events[#transfer_events+1] = {player=id,area=area,x=x,y=y,z=z}
        player_areas[id] = area
        return true
    end,
}

local shared_instances = {}
local EzMapInstance = {
    create = function(base, name)
        local record = {id=name, area_id=name, base_area_id=base}
        shared_instances[name] = record
        return record
    end,
    transfer_player = function(area, id, x,y,z,warp,direction)
        return Net.transfer_player(id,area,warp,x,y,z,direction)
    end,
    remove = function(name) shared_instances[name]=nil; return true end,
    get_for_player = function() return nil end,
}
package.preload["scripts/ezlibs-scripts/ezmapinstance"] = function() return EzMapInstance end
local auto_ready=true
local pending_ready={}
local messages={}
package.preload["scripts/ezlibs-custom/nebulous-liberations/player"] = function()
    return {new = function(_, id) return { id=id, disconnected=false,
       say=function(_,msg) messages[#messages+1]=msg end,
       question_with_mug=function() return {and_then=function(cb)
           if auto_ready then cb(1) else pending_ready[id]=cb end
       end} end,
    } end}
end
local latest_instance
package.preload["scripts/ezlibs-custom/nebulous-liberations/liberations/instance"] = function()
    return {new = function(_, base, area, players)
        latest_instance = {
            area_id = area, base_area_id = base, players=players,
            pending_transfer_players = {},
            get_spawn_position = function() return {id=20,x=5.5,y=6.5,z=0} end,
            get_next_spawn_from_object = function() return {id=21,x=6.5,y=6.5,z=0} end,
            get_players = function(self) return self.players end,
            clean_up = function() return {
                and_then = function(callback) callback() end
            } end,
        }
        return latest_instance
    end}
end
local EzParty=require("scripts/ezlibs-scripts/ezparty")
package.preload["scripts/ezlibs-custom/nebulous-liberations/liberations/validation"] =
    function() return {report=function() end} end
package.preload["scripts/ezlibs-custom/nebulous-liberations/liberations/panel_registry"] =
    function() return {register=function() end} end
package.preload["scripts/ezlibs-custom/nebulous-liberations/liberations/tileset_embedder"] = function()
    return { run = function() return { and_then = function() end } end }
end

local Selector = require("scripts/ezlibs-custom/nebulous-liberations/liberations/mission_selector")
local missions = Selector.available_missions()
same(#missions, 2, "base missions only")
same(missions[1].id, "LiberationEasyMode", "sorted missions")
same(missions[2].max_order_points, 40, "configured OP")
same(missions[2].boss_panels, 1, "boss count")
same(missions[2].dark_holes, 1, "dark hole count")
same(missions[2].configured_phases, 10, "configured phases")
local reference_npc = {placeholder_id=272, x=99, y=99, z=0,
    direction="Up Right", placeholder_custom_properties={Direction="Up Right"}}
local cases = {
    ["Up"] = {-1,-1}, ["Down"] = {1,1},
    ["Left"] = {-1,1}, ["Right"] = {1,-1},
    ["Up Left"] = {-1,0}, ["Up Right"] = {0,-1},
    ["Down Left"] = {0,1}, ["Down Right"] = {1,0},
}
for dir, step in pairs(cases) do
    object.custom_properties.Direction = dir
    local dest, err = Selector.return_destination_for_npc(reference_npc, "default")
    assert(dest, err)
    same(dest.area_id, "default", "return area " .. dir)
    same(dest.x, 10.5 + step[1], "return x " .. dir)
    same(dest.y, 20.5 + step[2], "return y " .. dir)
    same(dest.z, 3, "return z " .. dir)
end
object.custom_properties.Direction = "Invalid"
local no_return = Selector.return_destination_for_npc(reference_npc, "default")
same(no_return, nil, "invalid direction must use fallback")
object.custom_properties.Direction = "Down Left"

local Plugin = require("scripts/ezlibs-custom/nebulous-liberations/main")
same(registered_event.name, "Liberation Mission Selector", "event registration")
Plugin.handle_player_request("P")
chosen = nil
registered_event.action(reference_npc, "P")
same(latest_instance, nil, "cancel must not launch")
local original_list = Net.list_areas
Net.list_areas = function() return {"default"} end
registered_event.action(reference_npc, "P")
same(latest_instance, nil, "empty list must not launch")
Net.list_areas = original_list
chosen = "mission:DEBUGLIB"
registered_event.action(reference_npc, "P")
same(latest_instance.return_destination.area_id, "default", "instance destination")
same(latest_instance.return_destination.x, 10.5, "instance return x")
same(latest_instance.return_destination.y, 21.5, "instance return y")
same(latest_instance.return_destination.z, 3, "instance return z")
-- Inspect only the local cleanup callback to test the existing teardown
-- without introducing a new runtime export/API.
local remove_instance
for idx=1,30 do
    local name, value = debug.getupvalue(Plugin.on_tick,idx)
    if not name then break end
    if name == "remove_instance" then remove_instance=value break end
end
assert(type(remove_instance)=="function", "Could not access cleanup callback")
remove_instance("liberation_P")
local returned = transfer_events[#transfer_events]
same(returned.area,"default","selector return area")
same(returned.x,10.5,"selector return center x")
same(returned.y,21.5,"selector return center y")
same(returned.z,3,"selector return elevated z")

-- Gates and other existing launchers pass no return override, and therefore
-- must keep the original spawn-based return flow.
player_areas.P = "default"
Plugin.start_game_for_player("P", "DEBUGLIB")
same(latest_instance.return_destination, nil, "gate has no override")
remove_instance("liberation_P")
returned = transfer_events[#transfer_events]
same(returned.area,"default","gate return area")
same(returned.x,90.5,"gate fallback x")
same(returned.y,91.5,"gate fallback y")
same(returned.z,0,"gate fallback z")

-- If the selector source area disappears, keep the old configured/fallback
-- respawn logic instead of transferring into an unloaded area.
player_areas.P = "default"
Plugin.start_game_for_player("P", "DEBUGLIB", {
    area_id="missing-source", x=33.5, y=34.5, z=1,
})
remove_instance("liberation_P")
returned = transfer_events[#transfer_events]
same(returned.area,"default","missing source fallback area")
same(returned.x,90.5,"missing source fallback x")

-- Party launches share the selector's captured return tile and all present
-- members return there, without relying on global mutable return settings.
player_areas.P = "default"
player_areas.Q = "default"
Plugin.handle_player_request("Q")
local invite=assert(EzParty.invite("P","Q",{area_id="default"}))
assert(EzParty.accept("Q",invite.id))
registered_event.action(reference_npc,"P")
same(#latest_instance.players,2,"party player count")
remove_instance("liberation_P")
local n = #transfer_events
same(transfer_events[n].player,"Q","party second return player")
same(transfer_events[n].x,10.5,"party second return x")
same(transfer_events[n-1].player,"P","party first return player")
same(transfer_events[n-1].y,21.5,"party first return y")

-- Actual readiness callbacks must not transfer before all accept or after cancellation.
local EzLobby=require("scripts/ezlibs-scripts/ezlobby")
player_areas.P="default"; player_areas.Q="default"
auto_ready=false
local count=#transfer_events
assert(not Plugin.start_game_for_player("Q","DEBUGLIB"),"guest cannot launch")
assert(Plugin.start_game_for_player("P","DEBUGLIB"))
assert(#transfer_events==count and EzLobby.get_for_player("P").state=="open")
pending_ready.Q(0)
assert(#transfer_events==count and not EzLobby.get_for_player("P"))
assert(Plugin.start_game_for_player("P","DEBUGLIB"))
local stale=pending_ready.Q
EzLobby.on_tick(31)
assert(not EzLobby.get_for_player("P"))
stale(1); assert(#transfer_events==count)
assert(Plugin.start_game_for_player("P","DEBUGLIB"))
pending_ready.Q(1); assert(#transfer_events==count+2)
remove_instance("liberation_P")
assert(not EzLobby.get_for_player("P") and EzParty.same_party("P","Q"))
print("Mission Selector return and readiness tests passed (8 directions + solo/party/gate/fallback teardown + decline/timeout/accept)")

-- Solo mission selection with a stale, unrelated party and waiting queue.
player_areas.P="default";player_areas.Q="default"; auto_ready=true
local previous=assert(EzParty.create("P",{activity="tournament",visibility="public"}))
assert(EzParty.join("Q",previous.id))
local board=assert(EzLobby.create("tournament",{persistent=true,require_ready=false}))
assert(EzLobby.join(board.id,"P"))
assert(Plugin.start_game_for_player("P","DEBUGLIB"))
assert(#latest_instance.players==1 and not EzParty.get_for_player("P"))
assert(EzParty.get(previous.id).leader_id=="Q")
assert(#EzLobby.get(board.id).player_ids==0)
remove_instance("liberation_P");EzLobby.finish(board.id)
print("Cross-activity solo Liberation admission passed")
