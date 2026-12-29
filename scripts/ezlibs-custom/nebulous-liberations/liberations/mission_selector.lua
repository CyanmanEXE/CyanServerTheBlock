-- Persistent Gold Prog Liberation Mission selector.
-- The prog is a normal eznpcs NPC in default.tmx, not a destructible gate.
-- A Dialogue event opens the shared controller-driven MenuAPI 9-slice
-- menu. Mission discovery uses the active areas' Liberation Config objects
-- so new, correctly configured missions appear without editing this module.

local EzNPCs = require("scripts/ezlibs-scripts/eznpcs/eznpcs")
local MenuAPI = require("scripts/net-games/menuAPI/main")
local Constants = require("scripts/ezlibs-custom/nebulous-liberations/liberations/constants")
local Direction = require("scripts/ezlibs-scripts/direction")
local SharedLogger = require("scripts/logger/logger")
local log = SharedLogger.register("nebulous-liberations"):register_subsystem("mission-selector")

local PartyMenu = require("scripts/ezlibs-scripts/ezparty-menu")
local Lobby = require("scripts/activityAPI/lobby")
local ACTIVITY = "nebulous-liberations"
local Selector = {}
local EVENT_NAME = "Liberation Mission Selector"
local MENU_TITLE = "Liberations"
local MUG_ROOT = "/server/assets/ezlibs-assets/eznpcs/mug/"

-- One centered profile panel contains both the mugshot and mission rows.
local MENU_LAYOUT = {
    slice_scale = 1.5,
    row_scale = 1.5,
    fixed_width = 180,
}

local function mission_profile()
    return {
        mug_texture = MUG_ROOT .. "prog-gold.png",
        mug_anim = MUG_ROOT .. "prog-gold.animation",
        mug_state = "IDLE",
        mug_width = 40,
        mug_height = 48,
        mug_scale = 1.5,
        mug_backdrop_scale = 1.5,
    }
end

-- Friendly names for the imported cyan missions. These are labels only;
-- the actual mission IDs are looked up from Net.list_areas(), and additional
-- maps with valid Liberation Config + Spawn objects are included by name.
local KNOWN_MISSIONS = {
    LiberationEasyMode = { label = "Easy Liberation", order = 1 },
    LiberationNormalMode = { label = "Normal Liberation", order = 2 },
    LiberationHardMode = { label = "Hard Liberation", order = 3 },
    NewLiberation1 = { label = "Beta Liberation", order = 4 },
    DEBUGLIB = { label = "Debug Liberation", order = 5 },
    testlib = { label = "Practice Liberation", order = 6 },
    LibEasy = { label = "Easy Liberation", order = 1 },
    LibNorm = { label = "Normal Liberation", order = 2 },
    LibHard = { label = "Hard Liberation", order = 3 },
    BetaLiberation = { label = "Beta Liberation", order = 4 },
    DEBUGIN = { label = "Debug Liberation", order = 5 },
    PracticeArea = { label = "Practice Liberation", order = 6 },
}

local function is_base_area(area_id)
    return type(area_id) == "string"
        and area_id:sub(1, #"liberation_") ~= "liberation_"
end

local function liberation_metadata(area_id)
    if require("scripts/ezlibs-custom/nebulous-liberations/liberations/linked_rooms").room_only(area_id) then return end
    local objects = Net.list_objects(area_id) or {}
    local has_config = false
    local has_spawn = false
    local metadata = {boss_panels = 0, dark_holes = 0}
    local P = Constants.CustomProperties
    for _, object_id in ipairs(objects) do
        local object = Net.get_object_by_id(area_id, object_id)
        if object then
            if object.type == "Liberation Config" then
                local properties = object.custom_properties or {}
                local tileset = properties[Constants.CustomProperties.LiberationTileset]
                if type(tileset) == "string" and tileset ~= "" then
                    has_config = true
                end
                metadata.configured_phases = tonumber(properties[P.TargetPhaseCount]) or metadata.configured_phases
                metadata.configured_players = tonumber(properties[P.TargetPlayerCount]) or metadata.configured_players
                metadata.configured_minimum = tonumber(properties[P.MinimumTargetPhaseCount]) or metadata.configured_minimum
                metadata.max_order_points = tonumber(properties[P.MaxOrderPoints]) or metadata.max_order_points
            elseif object.name == "Spawn" and object.type == "Spawn Point" then
                has_spawn = true
            elseif object.type == "Boss Dark Panel" then
                metadata.boss_panels = metadata.boss_panels + 1
            elseif object.type == Constants.PanelTypes.DarkHole then
                metadata.dark_holes = metadata.dark_holes + 1
            end
        end
    end
    if not (has_config and has_spawn) then return nil end
    metadata.max_order_points = math.max(1, math.floor(metadata.max_order_points or Constants.Defaults.MaxOrderPoints))
    return metadata
end

function Selector.available_missions()
    local missions = {}
    for _, area_id in ipairs(Net.list_areas() or {}) do
        local metadata = is_base_area(area_id) and liberation_metadata(area_id)
        if metadata then
            local area_name = Net.get_area_name(area_id)
            local info = KNOWN_MISSIONS[tostring(area_id)]
                or KNOWN_MISSIONS[tostring(area_name)]
            metadata.id = area_id
            metadata.label = (info and info.label) or area_name or tostring(area_id)
            metadata.order = (info and info.order) or 100
            missions[#missions + 1] = metadata
        end
    end
    table.sort(missions, function(a, b)
        if a.order ~= b.order then return a.order < b.order end
        if a.label ~= b.label then return a.label < b.label end
        return tostring(a.id) < tostring(b.id)
    end)
    return missions
end

-- The NPC bot can temporarily face the player while talking. For the
-- return tile, use the fixed Direction on the original Tiled placeholder.
-- Net.get_object_by_id returns world/tile coordinates, NOT raw TMX pixels.
-- The same tile-center convention (floor + 0.5) is used by Endless Runner.
local function direction_step(direction)
    if type(direction) ~= "string" or type(Direction.to_vector) ~= "function" then
        return nil, nil
    end
    local known = {
        ["Up"] = true, ["Down"] = true,
        ["Left"] = true, ["Right"] = true,
        ["Up Left"] = true, ["Up Right"] = true,
        ["Down Left"] = true, ["Down Right"] = true,
    }
    if not known[direction] then return nil, nil end
    local vec = Direction.to_vector(direction)
    if type(vec) ~= "table" then return nil, nil end
    -- to_vector uses +/-0.5 for the four screen-cardinal directions.
    -- Normalize each nonzero component to one map tile, so every target
    -- remains at a tile center for all eight possible directions.
    local function tile_step(value)
        if type(value) ~= "number" then return nil end
        if value > 0 then return 1 end
        if value < 0 then return -1 end
        return 0
    end
    return tile_step(vec.x), tile_step(vec.y)
end

-- Returns an optional *instance-specific* destination to be used by mission
-- cleanup. Never changes the configured Respawn Area of the mission map.
function Selector.return_destination_for_npc(npc, area_id)
    if type(npc) ~= "table" or type(area_id) ~= "string" or area_id == "" then
        return nil, "missing_npc_or_area"
    end

    local object
    if npc.placeholder_id ~= nil then
        local ok, result = pcall(Net.get_object_by_id, area_id, npc.placeholder_id)
        if ok then object = result end
    end
    local props = (object and object.custom_properties)
        or npc.placeholder_custom_properties or {}
    local direction = props.Direction or npc.direction
    local step_x, step_y = direction_step(direction)
    if step_x == nil or step_y == nil then
        return nil, "invalid_tiled_direction"
    end

    local x = tonumber(object and object.x or npc.x)
    local y = tonumber(object and object.y or npc.y)
    local z = tonumber(object and object.z or npc.z)
    if not x or not y or not z then
        return nil, "missing_npc_position"
    end

    return {
        area_id = area_id,
        x = math.floor(x) + step_x + 0.5,
        y = math.floor(y) + step_y + 0.5,
        z = z,
        npc_id = object and object.id or npc.placeholder_id,
        direction = direction,
    }
end

function Selector.register(plugin)
    assert(plugin and type(plugin.start_game_for_player) == "function",
        "Mission Selector requires the Nebulous Liberations plugin")

    EzNPCs.add_event({
        name = EVENT_NAME,
        action = function(npc, player_id, dialogue, relay_object)
            return async(function()
                local area_id = Net.get_player_area(player_id)
                local function valid()
                    return Net.is_player(player_id) and Net.get_player_area(player_id)==area_id
                        and Lobby.is_available(player_id,{area_id=area_id,switch_activity=ACTIVITY})
                end
                local function current_party()
                    return Lobby.get_compatible_party(player_id,ACTIVITY)
                end
                local function manage_parties()
                    -- Same live, scoped recruitment service as the 3x3 tile
                    -- around this NPC. No second membership/lobby registry.
                    local Recruit=require("scripts/ezlibs-scripts/ezparty-interactions")
                    local promise=Recruit.browse(player_id,{
                        activity=ACTIVITY,selector=true,npc_dialogue=true,
                        max_members=Constants.TeamLimits.Total,
                    })
                    if promise then await(promise) end
                end
                local function party_rows()
                    local party=current_party()
                    local out=PartyMenu.roster_rows(party,player_id)
                    local host=party and party.leader_id==player_id
                    out.title=party and ("Your party "..#party.members.."/"..party.max_members
                        ..(host and " - Host" or " - Member")) or "Liberations - Solo"
                    if party and party.mission_area_id then
                        out[#out+1]={id="mission_scope",text="Mission: "..party.mission_area_id,selectable=false}
                    end
                    out[#out+1]={id="missions",text=(party and not host) and "Host selects mission" or "Select mission",
                        enabled=not party or host}
                    if host and PartyMenu.can_kick(player_id,{id=party.id,valid=valid}) then
                        out[#out+1]={id="kick_member",text="Kick member"}
                    end
                    out[#out+1]={id="parties",text="Browse / manage parties"}
                    return out
                end
                -- Bookmarks belong to this Prog interaction and current party
                -- identity. Changing party/scope deliberately starts fresh.
                local menu_party_id,menu_mission_scope,overview_memory,mission_memory
                local function sync_memory(party)
                    local key=party and party.id or false
                    local scope=party and party.mission_area_id or false
                    if key~=menu_party_id or scope~=menu_mission_scope then
                        menu_party_id,menu_mission_scope=key,scope
                        overview_memory,mission_memory={},{}
                    end
                end
                local function select_mission(party,solo)
                    sync_memory(party)
                    local rows,by_id={},{}
                    for _,entry in ipairs(Selector.available_missions()) do
                        if not party or not party.mission_area_id or party.mission_area_id==entry.id then
                            local id="mission:"..entry.id
                            rows[#rows+1]={id=id,text=entry.label};by_id[id]=entry
                        end
                    end
                    if #rows==0 then rows[1]={id="empty",text="No missions available",enabled=false} end
                    if solo then rows[#rows+1]={id="parties",text="Browse / manage parties"} end
                    local choice=await(MenuAPI.select(player_id,{
                        type="profile_list",profile_layout="inline",anchor="center",
                        title=solo and "Liberations - Solo" or MENU_TITLE,
                        visible_rows=5,scrollbar=true,counter=false,auto_cancel=true,layout=MENU_LAYOUT,
                        rows=rows,selection_memory=mission_memory,profile=mission_profile(),vertical_navigation_priority=true,replace_changed_glyphs=true,
                    }))
                    return choice,by_id[choice]
                end
                local mission
                while valid() do
                    local party=current_party()
                    sync_memory(party)
                    local action
                    if party then
                        action=await(PartyMenu.overview(player_id,party_rows,valid,{selection_memory=overview_memory}))
                        if not valid() or not action then return end
                    end
                    if action=="parties" then
                        manage_parties()
                    elseif action=="kick_member" and party then
                        await(PartyMenu.kick_menu(player_id,{id=party.id,valid=valid}))
                    elseif not party or action=="missions" then
                        -- Re-read just before opening. Never turn a stale
                        -- host selection into a launch for another roster.
                        local selected_party=current_party()
                        if selected_party and selected_party.leader_id~=player_id then
                            -- Return to the live overview for the new role.
                        else
                            local choice,entry=select_mission(selected_party,not selected_party)
                            if not valid() then return end
                            if choice=="parties" then manage_parties()
                            elseif entry then
                                local actual=current_party()
                                if (not selected_party and not actual)
                                    or (selected_party and actual and actual.id==selected_party.id
                                        and actual.revision==selected_party.revision and actual.leader_id==player_id) then
                                    mission=entry;break
                                end
                            elseif not selected_party then return end
                            -- Back or membership change returns to the overview.
                        end
                    else return end
                end
                if not mission or not valid() then return end

                log:info_data("Golden Prog mission selected", {
                    player_id = player_id,
                    mission_area = mission.id,
                    label = mission.label,
                })
                local return_destination, return_error =
                    Selector.return_destination_for_npc(npc, area_id)
                if return_destination then
                    log:info_data("Golden Prog mission return destination", {
                        player_id = player_id,
                        mission_area = mission.id,
                        return_area = return_destination.area_id,
                        return_x = return_destination.x,
                        return_y = return_destination.y,
                        return_z = return_destination.z,
                        npc_id = return_destination.npc_id,
                        tiled_direction = return_destination.direction,
                    })
                else
                    log:warn_data("Golden Prog return tile unavailable; using mission respawn", {
                        player_id = player_id,
                        mission_area = mission.id,
                        reason = return_error,
                        npc_id = npc and npc.placeholder_id,
                    })
                end
                -- Keep the same party-aware launcher used by Liberation Gates.
                -- Only the Mission Selector passes a source-NPC return point.
                local launch=plugin.choose_mode_for_player or plugin.start_game_for_player
                launch(player_id, mission.id, return_destination)
            end)
        end,
    })
end

return Selector
