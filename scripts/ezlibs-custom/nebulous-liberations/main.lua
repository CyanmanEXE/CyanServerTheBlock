-- main.lua
-- Nebulous Liberations ezlibs custom plugin entry point.
--
-- This module follows scripts/ezlibs-scripts/main.lua's plugin contract:
-- it returns a table of handle_* functions and does not register its own Net
-- event listeners. The ezlibs dispatcher passes event fields to these methods.

math.randomseed(os.time())

local SharedLogger = require("scripts/logger/logger")
local EzMapInstance = require("scripts/activityAPI/map")
local log = SharedLogger.register("nebulous-liberations"):register_subsystem("main")

-- Fallback for the liberation order-points cap. A Liberation Config object
-- can override this with its Max Order Points custom property. The resolved
-- value is stored on each mission as MAX_ORDER_POINTS and sizes the point gauge.
local MAX_ORDER_POINTS = 9

local LibPlugin = {}

-- Exposed for debug tooling and any future modules that need to know the cap.
LibPlugin.MAX_ORDER_POINTS = MAX_ORDER_POINTS

local Player = require("scripts/ezlibs-custom/nebulous-liberations/player")
local Instance = require("scripts/ezlibs-custom/nebulous-liberations/liberations/instance")
local EzLobby = require("scripts/activityAPI/lobby")
local GateParty = require("scripts/ezlibs-custom/nebulous-liberations/liberations/gate_party")
local Constants = require("scripts/ezlibs-custom/nebulous-liberations/liberations/constants")
local LIBERATION_LIMIT = Constants.TeamLimits.Liberators
local VERSUS_LIMIT = Constants.TeamLimits.Total
local SpawnPlan = require("scripts/ezlibs-custom/nebulous-liberations/liberations/spawn_plan")
local Validation = require("scripts/ezlibs-custom/nebulous-liberations/liberations/validation")
local PanelRegistry = require("scripts/ezlibs-custom/nebulous-liberations/liberations/panel_registry")

-- The startup coroutine below awaits this pass before registering panel GIDs
-- and Liberation Gates, so the area scan sees the completed TMX asset updates.
local TilesetEmbedder = require("scripts/ezlibs-custom/nebulous-liberations/liberations/tileset_embedder")

local waiting_area_map = {}
local respawn_table = {}
local gate_to_area_map = {}
local Preloader=require("scripts/ezlibs-custom/nebulous-liberations/liberations/preloader")
local Linked=require("scripts/ezlibs-custom/nebulous-liberations/liberations/linked_rooms")
local instances = {}
local players = {}

local SPAWN_DIRECTIONS = {
    ["Up"] = true,
    ["Down"] = true,
    ["Left"] = true,
    ["Right"] = true,
    ["Up Left"] = true,
    ["Up Right"] = true,
    ["Down Left"] = true,
    ["Down Right"] = true,
}

local function get_spawn_direction(spawn)
    local custom_properties = spawn and spawn.custom_properties
    local direction = custom_properties
        and custom_properties[Constants.CustomProperties.FacingDirection]

    if type(direction) == "string" and SPAWN_DIRECTIONS[direction] then
        return direction
    end

    return "Down"
end

local remove_instance

local function transfer_players_to_new_instance(base_area, roster, return_destination)
    local player_ids = roster.player_ids
    if type(base_area) ~= "string" or base_area == "" then
        log:error("Cannot start mission: missing liberation area name.")
        return false
    end
    if type(player_ids) ~= "table" or #player_ids == 0 then
        return false
    end

    local instance_players = {}
    local instance_player_ids = {}
    for _, player_id in ipairs(player_ids) do
        local player = players[player_id]
        if player and not player.disconnected then
            instance_players[#instance_players + 1] = player
            instance_player_ids[#instance_player_ids + 1] = player_id
        end
    end
    if #instance_players ~= #player_ids then
        log:warn_data("Cannot start mission: no connected players", {
            base_area = base_area,
            requested_player_ids = player_ids,
        })
        return false
    end

    local commander_id = roster.settings and roster.settings.commander_id
    local commander_player, liberators = nil, {}
    for _,p in ipairs(instance_players) do
        if p.id==commander_id then commander_player=p else liberators[#liberators+1]=p end
    end
    if (commander_id and not commander_player) or #liberators<1 or #liberators>LIBERATION_LIMIT
        or (#instance_players>VERSUS_LIMIT) then return false,"Invalid Liberation team sizes." end
    if roster.settings and roster.settings.mode=="versus" and not commander_player then
        return false,"Versus requires one boss player."
    end
    local valid,plan=pcall(Linked.plan,base_area,commander_id)
    if not valid then
        log:error_data("Invalid linked Liberation mission",{area=base_area,error=tostring(plan)})
        return false,tostring(plan)
    end
    local preferred_instance_id = "liberation_" .. tostring(instance_player_ids[1])
    local shared_instance, create_error = EzMapInstance.create(
        base_area,
        preferred_instance_id,
        {
            host_id = roster.host_id,
            party_id = roster.party_id,
            lobby_id = roster.id,
            player_ids = instance_player_ids,
            metadata = { game = "nebulous-liberations", mode=commander_id and "versus" or "cooperative", commander_id=commander_id },
        }
    )
    if not shared_instance then
        log:error_data("Cannot create shared Liberation instance", {
            base_area_id = base_area,
            preferred_instance_id = preferred_instance_id,
            error = tostring(create_error),
        })
        return false
    end

    local instance_id = shared_instance.id
    log:info_data("Starting liberation mission", {
        base_area = base_area,
        base_area_name = Net.get_area_name(base_area),
        instance_area_id = instance_id,
        player_count = #instance_players,
        player_ids = instance_player_ids,
    })

    local constructor_ok, instance_or_error = pcall(
        Instance.new,
        Instance,
        base_area,
        instance_id,
        liberators,
        MAX_ORDER_POINTS,
        shared_instance,
        commander_player, roster.settings
    )
    if not constructor_ok then
        log:error_data("Cannot initialize Liberation mission", {
            base_area_id = base_area,
            instance_area_id = instance_id,
            error = tostring(instance_or_error),
        })
        EzMapInstance.remove(instance_id)
        return false
    end
    local instance = instance_or_error
    instance.lobby_id=roster.id
    instances[instance_id]=instance
    -- This return point belongs to this particular mission instance, not the
    -- shared map template. Other gates keep their existing Respawn Area flow.
    if type(return_destination) == "table"
        and type(return_destination.area_id) == "string"
        and tonumber(return_destination.x)
        and tonumber(return_destination.y)
        and tonumber(return_destination.z) then
        instance.return_destination = {
            area_id = return_destination.area_id,
            x = tonumber(return_destination.x),
            y = tonumber(return_destination.y),
            z = tonumber(return_destination.z),
        }
    end
    if plan then
        local ok,err=pcall(Linked.attach,instance,plan,function(base,id)
            local rosterCopy={}
            for i,player in ipairs(liberators) do rosterCopy[i]=player end
            return Instance:new(base,id,rosterCopy,MAX_ORDER_POINTS,{area_id=id},nil,roster.settings)
        end)
        if not ok then
            log:error_data("Linked area startup failed",{area=base_area,error=tostring(err)})
            instance.players={}
            remove_instance(instance_id)
            return false,tostring(err)
        end
    end
    if commander_id and (#(instance.boss_definitions or {})~=1 or not instance.boss or not instance.boss.player_id) then
        log:warn_data("Versus mission requires an authored boss",{base_area=base_area})
        remove_instance(instance_id)
        return false
    end
    local spawns,spawn_error=SpawnPlan.plan(instance,instance_players,commander_id)
    if not spawns then
        log:error_data("Cannot start mission: insufficient or invalid spawn points",{
            base_area=base_area,instance_area_id=instance_id,requested_players=#instance_players,error=spawn_error,
        })
        remove_instance(instance_id)
        return false,spawn_error
    end

    instance.lobby_id = roster.id
    instances[instance_id] = instance
    if not EzLobby.commit(roster.id, instance_id) then
        remove_instance(instance_id)
        return false
    end

    -- Preserve Liberation's transfer barrier: register the entire pending set
    -- and player activity before requesting any transfer event can arrive.
    if commander_id then
        local versus=require("scripts/ezlibs-custom/nebulous-liberations/liberations/versus_battle")
        for _,player in ipairs(instance_players) do
            if not versus.snapshot(instance,player) then remove_instance(instance_id);return false end
        end
    end
    for _, player in ipairs(instance_players) do
        instance.pending_transfer_players[player.id] = true
        player.activity = instance
    end

    log:info_data("Liberation mission transfers starting", {
        base_area_id = base_area,
        instance_area_id = instance_id,
        player_count = #instance_players,
        player_ids = instance_player_ids,
    })

    for i, player in ipairs(instance_players) do
        local spawn=spawns[i]
        log:info_data("Liberation mission transfer requested", {
            player_id = player.id,
            instance_area_id = instance_id,
        })
        local spawn_direction = get_spawn_direction(spawn)
        Preloader.prepare_player(instance.area_id,player.id)
        local transferred, transfer_error = EzMapInstance.transfer_player(
            instance_id,
            player.id,
            spawn.x,
            spawn.y,
            spawn.z,
            true,
            spawn_direction
        )
        if not transferred then
            log:error_data("Liberation player transfer request failed", {
                player_id = player.id,
                instance_area_id = instance_id,
                error = tostring(transfer_error),
            })
            -- Reuse the normal mission teardown/return path for a partial setup.
            remove_instance(instance_id)
            return false
        end
    end
    return true
end

-- Spawn a boss configured with Spawn Mode = Manual (or force a dormant
-- boss definition) in an active Liberation instance. boss_id accepts the
-- configured Boss ID or the Tiled object ID when Boss ID is blank.
function LibPlugin.spawn_boss(instance_area_id, boss_id)
    local instance = instances[instance_area_id] or Linked.rooms[instance_area_id]
    if not instance then
        log:warn_data("Cannot spawn boss: Liberation instance was not found", {
            instance_area_id = instance_area_id,
            boss_id = boss_id,
        })
        return false
    end
    return instance:spawn_boss(boss_id, true)
end

-- Both the mission selector and legacy gates call the same real API.
-- Cooperative: leader consents and recruits confirm. Versus: the normal
-- UI opens a team-selection lobby where everyone, including the host, readies.
-- Authored script callers can supply an explicit commander with individual consent.
function LibPlugin.start_game_for_player(player_id, liberation_id, return_destination, options)
    local player = players[player_id]
    if not player or player.disconnected then return false,"Player unavailable." end
    local function fail(reason) player:say(tostring(reason)); return false,reason end
    local party=EzLobby.get_compatible_party(player_id,"nebulous-liberations")
    if party and party.mission_area_id and party.mission_area_id~=liberation_id then return fail("Your party is recruiting for "..party.mission_area_id..".") end
    if party and party.leader_id ~= player_id then return fail("Ask your party leader to select the mission.") end
    local area = Net.get_player_area(player_id)
    local ids = {player_id}
    if party then
        ids = {}
        for _,m in ipairs(party.members) do
            if not m.online then return fail("A party member is offline. Wait for them or remove them first.") end
            ids[#ids+1] = m.player_id
        end
    end
    options=options or {}
    local commander_id=options.commander_id
    if options.mode~=nil and options.mode~="cooperative" and options.mode~="versus" then return fail("Invalid Liberation mode.") end
    if options.mode=="cooperative" and commander_id then return fail("Cooperative missions cannot have a player boss.") end
    local versus=options.mode=="versus" or commander_id~=nil
    local choosing_teams=versus and commander_id==nil
    local using_ready_menu=not versus or choosing_teams
    local max_players=versus and VERSUS_LIMIT or LIBERATION_LIMIT
    if Linked.room_only(liberation_id) then return fail("Select the entrance to this mission.") end
    if versus then
        if Linked.enabled(liberation_id) then return fail("Linked missions are cooperative.") end
        local found=commander_id==nil
        for _,id in ipairs(ids) do if id==commander_id then found=true end end
        if not party or not found or #ids<2 then return fail("Versus needs at least two party members: one boss and one liberator.") end
        if liberation_id=="DEBUGLIB" then return fail("Versus is unavailable on the streamed debug map.") end
        local bosses=0
        for _,id in ipairs(Net.list_objects(liberation_id) or {}) do
            local obj=Net.get_object_by_id(liberation_id,id)
            local props=obj and obj.custom_properties or {}
            if obj and (obj.type=="Boss Dark Panel" or (props.Boss and props.Boss~="")) then bosses=bosses+1 end
        end
        if bosses~=1 then return fail("Versus needs a map with exactly one authored boss.") end
        local V=require("scripts/ezlibs-custom/nebulous-liberations/liberations/versus_battle")
        if (options.boss_hp~=nil and not V.valid_hp(options.boss_hp)) or (options.liberator_hp~=nil and not V.valid_hp(options.liberator_hp)) then
            return fail("Versus HP must be a whole number from 1 to 9999.")
        end
    end
    if #ids > max_players then
        return fail(versus and "Versus supports eight liberators and one boss (nine total)."
            or "Cooperative missions support up to eight players.")
    end
    for _,pid in ipairs(ids) do
        local p = players[pid]
        -- This is a required Liberation player wrapper, not an activity index.
        if not p or p.disconnected then return fail("A party member is unavailable.") end
    end
    -- Keep the leader first for host/mission spawn order even after migration.
    for i,pid in ipairs(ids) do if pid==player_id then table.remove(ids,i); table.insert(ids,1,pid); break end end
    local lobby,err = EzLobby.open("nebulous-liberations",ids,{
        party_id=party and party.id,party_revision=party and party.revision,
        area_id=area,max_players=max_players,min_players=#ids,timeout_seconds=using_ready_menu and 120 or 30,cancel_on_leave=true,
        settings={mission=liberation_id,return_destination=return_destination,mode=versus and "versus" or "cooperative",commander_id=commander_id,boss_hp=options.boss_hp,liberator_hp=options.liberator_hp},
    },{switch_activity=#ids==1,check_widget=true,widget_exempt_player=player_id})
    if not lobby then return fail(err) end
    local function launch_if_ready()
        local current=EzLobby.get(lobby.id)
        if current and current.state=="active" then return true end
        if not current or current.state~="open" then return false end
        if #current.player_ids~=#ids then EzLobby.finish(lobby.id,"roster_changed"); return fail("Party roster changed. Select the mission again.") end
        for _,pid in ipairs(ids) do if not current.ready[pid] then return true end end
        if current.settings and current.settings.mode=="versus" then
            local selected=current.settings.commander_id
            local found=false
            for _,id in ipairs(current.player_ids) do if id==selected then found=true end end
            if not found or #current.player_ids<2 or #current.player_ids>VERSUS_LIMIT then
                EzLobby.finish(lobby.id,"start_rejected")
                return fail("Versus requires exactly one selected boss and up to eight liberators.")
            end
        end
        local roster,launch_error=EzLobby.begin(lobby.id,player_id)
        if not roster then EzLobby.finish(lobby.id,"start_rejected"); return fail(launch_error) end
        local ok,result,reason=pcall(transfer_players_to_new_instance,liberation_id,roster,return_destination)
        if not ok or not result then
            local active=EzLobby.get(lobby.id)
            local instance_id=active and active.instance_id
            if not instance_id then
                for id,mission in pairs(instances) do if mission.lobby_id==lobby.id then instance_id=id; break end end
            end
            if instance_id then remove_instance(instance_id) else EzLobby.finish(lobby.id,"launch_failed") end
            return fail(reason or "Unable to start the mission. Please try again.")
        end
        return true
    end
    if using_ready_menu then
        local Teams=require("scripts/ezlibs-custom/nebulous-liberations/liberations/team_selection")
        local ok,opened,open_error=pcall(Teams.open,lobby,launch_if_ready)
        if not ok or not opened then
            log:error_data("Mission ready menu setup failed",{
                lobby_id=lobby.id,host_id=player_id,mission=liberation_id,
                error=tostring((not ok and opened) or open_error or "Unknown menu error"),
            })
            EzLobby.finish(lobby.id,"team_selection_failed")
            -- The opening path owns the single host-facing message. The
            -- lobby closed observer handles later cancellations instead.
            return fail(versus and "Unable to open team selection. Please try again."
                or "Unable to open ready check. Please try again.")
        end
        return true
    end
    EzLobby.set_ready(lobby.id,player_id,true)
    for _,pid in ipairs(ids) do
        if pid~=player_id then
            local recruit=players[pid]
            local target=pid
            local role=commander_id and (target==commander_id and " as Dark Commander" or " as a liberator") or ""
            recruit:question_with_mug("Ready for "..tostring(liberation_id)..role.."?").and_then(function(response)
                local current=EzLobby.get(lobby.id)
                if not current or current.state~="open" or players[target]~=recruit then return end
                if response~=1 then
                    EzLobby.finish(lobby.id,"declined")
                    player:say("A party member declined the mission.")
                    return
                end
                EzLobby.set_ready(lobby.id,target,true)
                launch_if_ready()
            end)
        end
    end
    return launch_if_ready()
end

-- The party-aware launch menu is offered only when there is a possible
-- opposing player. Solo and DEBUGLIB bypass mode selection but still ready up.
function LibPlugin.choose_mode_for_player(player_id, liberation_id, return_destination)
    local party=EzLobby.get_compatible_party(player_id,"nebulous-liberations")
    if Linked.enabled(liberation_id) or liberation_id=="DEBUGLIB" or not party or #party.members<2 or party.leader_id~=player_id then
        return LibPlugin.start_game_for_player(player_id,liberation_id,return_destination)
    end
    local area=Net.get_player_area(player_id)
    local function valid()
        local current=EzLobby.get_compatible_party(player_id,"nebulous-liberations")
        return Net.is_player(player_id) and Net.get_player_area(player_id)==area
            and current and current.id==party.id and current.revision==party.revision
    end
    local Settings=require("scripts/ezlibs-custom/nebulous-liberations/liberations/host_settings")
    local opened,err=Settings.open(player_id,{
        mission=liberation_id,allow_pve=#party.members<=LIBERATION_LIMIT,
        allow_pvp=#party.members<=VERSUS_LIMIT,is_current=valid,
    },function(settings)
        if settings and valid() then
            LibPlugin.start_game_for_player(player_id,liberation_id,return_destination,settings)
        end
    end)
    if not opened then
        log:warn_data("Unable to open Liberation setup",{player_id=player_id,mission=liberation_id,error=tostring(err)})
        return false,err
    end
    return true
end

EzLobby.events:on("closed",function(_,lobby,reason)
    if lobby.activity=="nebulous-liberations" and (reason=="timeout" or reason=="roster_changed" or reason=="team_selection_cancelled"
        or reason=="team_selection_render_failed") then
        local host=players[lobby.host_id]
        if host and not host.disconnected then
            if reason=="team_selection_render_failed" then
                host:say(lobby.settings and lobby.settings.mode=="cooperative"
                    and "Ready check failed. Select the mission again." or "Team menu failed. Select the mission again.")
            else
                host:say("Mission setup cancelled. Select the mission again.")
            end
        end
    end
end)

local function detect_door_interaction(area_id, player_id, object_id, button)
    if button ~= 0 then return end
    local area_gates = gate_to_area_map[area_id]
    if not area_gates then return end
    local mission_area = area_gates[object_id]
    local player = players[player_id]
    if mission_area ~= nil and player then
        if not EzLobby.is_available(player_id,{area_id=area_id,check_widget=true,switch_activity="nebulous-liberations"})
            or (player.textbox_promise_resolvers and #player.textbox_promise_resolvers>0) then return end
        log:debug_data("Gate interaction", {
            waiting_area_id = area_id,
            object_id = object_id,
            mission_area = mission_area,
            player_id = player_id,
        })
        player:question_with_mug("Start mission?").and_then(function(response)
            if response == 1 and players[player_id] == player and not player.disconnected
                and Net.get_player_area(player_id) == area_id then
                LibPlugin.choose_mode_for_player(player_id, mission_area)
            end
        end)
    end
end

-- Resolve cleanup destinations against the currently loaded areas. Map-configured
-- destinations can be missing (for example, undernet1), and Net object lookups
-- raise native errors for unknown area ids.
local function loaded_area_id(reference)
    if type(reference) ~= "string" or reference == "" then return nil end
    local area_ids = Net.list_areas() or {}
    for _, candidate in ipairs(area_ids) do
        if candidate == reference then return candidate end
    end
    for _, candidate in ipairs(area_ids) do
        if Net.get_area_name(candidate) == reference then return candidate end
    end
    return nil
end

local function safe_respawn_position(area_id)
    if not area_id then return nil end
    local ok, spawn = pcall(Net.get_object_by_name, area_id, "Liberation Respawn")
    if ok and spawn then return spawn end
    -- A valid area may have a configured spawn instead of a named object.
    local spawn_ok, default_spawn = pcall(Net.get_spawn_position, area_id)
    if spawn_ok then return default_spawn end
    return nil
end

remove_instance = function(area_id)
    local instance = instances[area_id]
    if not instance or instance.party_cleanup_requested and not instance.party_cleanup_retry then return end
    instance.party_cleanup_requested=true
    instance.party_cleanup_retry=false
    if instance.commander_id then instance:prepare_versus_cleanup() end

    local area_name = Net.get_area_name(area_id)
    local configured_area = respawn_table[area_name]
    local respawn_area
    local spawn
    local return_source = "mission_config"

    -- Mission Selector launches save the source NPC's front tile on this
    -- particular instance. Validate the area is still loaded at cleanup.
    -- A missing/invalid override falls back to the original mission config.
    local return_destination = instance.return_destination
    if return_destination then
        local resolved_area = loaded_area_id(return_destination.area_id)
        if resolved_area
            and type(return_destination.x) == "number"
            and type(return_destination.y) == "number"
            and type(return_destination.z) == "number" then
            respawn_area = resolved_area
            spawn = return_destination
            return_source = "mission_selector"
        else
            log:warn_data("Mission Selector return destination unavailable; using mission respawn", {
                instance_area_id = area_id,
                requested_return_area = return_destination.area_id,
            })
        end
    end

    if not spawn then
        respawn_area = loaded_area_id(configured_area)
        spawn = safe_respawn_position(respawn_area)
    end

    if configured_area and not respawn_area then
        log:warn_data("Liberation respawn area not loaded; using fallback", {
            instance_area_id = area_id,
            base_area_id = instance.base_area_id,
            configured_respawn_area = configured_area,
        })
    end

    if not spawn then
        local fallback = loaded_area_id("default")
        if fallback then
            respawn_area = fallback
            spawn = safe_respawn_position(fallback)
        end
    end

    log:info_data("Removing liberation instance", {
        instance_area_id = area_id,
        area_name = area_name,
        base_area_id = instance.base_area_id,
        configured_respawn_area = configured_area,
        respawn_area = respawn_area,
        spawn_found = spawn ~= nil,
        return_source = return_source,
        return_x = spawn and spawn.x,
        return_y = spawn and spawn.y,
        return_z = spawn and spawn.z,
    })

    if not spawn then
        log:error_data("No valid respawn point found; continuing instance cleanup", {
            instance_area_id = area_id,
            area_name = area_name,
            configured_respawn_area = configured_area,
        })
    end

    local waiting=false
    -- Clear activity before requesting an abort return: native transfer
    -- callbacks may run synchronously and must not mutate this iteration.
    for _, player in ipairs(Linked.members(instance)) do
        if player then
            if player.activity==instance or (instance.linked and player.activity and player.activity.linked==instance.linked) then player.activity=nil end
            local ok_area,current_area=pcall(Net.get_player_area,player.id)
            if spawn and ok_area and Linked.contains(instance,current_area) then
                local ok, err = pcall(Net.transfer_player,
                    player.id, respawn_area, true, spawn.x, spawn.y, spawn.z)
                if not ok or err==false then
                    log:error_data("Liberation respawn transfer failed", {
                        player_id = player.id,
                        respawn_area = respawn_area,
                        error = tostring(err),
                    })
                end
            end
            local still_ok,still_area=pcall(Net.get_player_area,player.id)
            if still_ok and Linked.contains(instance,still_area) then waiting=true end
        end
    end
    if instance.linked then
        for _,r in ipairs(instance.linked.list) do
            if r.updating or (not r.disposed and #(Net.list_players(r.area_id) or {})>0) then waiting=true end
        end
    end
    if waiting then
        instance.party_cleanup_retry=true
        instance.party_cleanup_retry_time=1
        return
    end

    instance:clean_up().and_then(function()
        instances[area_id] = nil
        if instance.lobby_id then EzLobby.finish(instance.lobby_id,"mission_cleaned") end
    end)
end

-- Versus outcomes are match results, not permanent PvE gate unlocks.
-- Readiness/battle sessions are detached only after their active battle ends.
local function versus_result_ready(instance,elapsed)
    local V=require("scripts/ezlibs-custom/nebulous-liberations/liberations/versus_battle")
    V.tick(instance,elapsed)
    if instance.versus_duel then return false end
    for _,p in ipairs(Linked.members(instance)) do
        if Net.is_player(p.id) and Net.is_player_battling(p.id) then return false end
    end
    -- Do not wait forever on a stale textbox/command coroutine after an abort.
    instance.versus_finish_wait=(instance.versus_finish_wait or 0)+elapsed
    if instance.updating or (instance.versus_actions or 0)>0 then
        if instance.versus_finish_wait<15 then return false end
        instance.updating=false
    end
    for _,p in ipairs(Linked.members(instance)) do
        if not p.disconnected and p:is_battling() then return false end
    end
    if not instance.versus_notice then
        local notice={pending={},time=0}
        instance.versus_notice=notice
        local control=require("scripts/player-interface/main")
        local menu=require("scripts/net-games/menuAPI/main")
        for _,p in ipairs(Linked.members(instance)) do
            local id=p.id
            if Net.is_player(id) and Net.get_player_area(id)==instance.area_id then
                notice.pending[id]=true
                control.acquire_capture(id,"liberation:versus-end")
                menu.close_all(id,{reason="versus_finished"})
                local result=instance.versus_result
                local text=result=="aborted" and "Versus mission cancelled."
                    or result=="liberators" and "Liberators win!"
                    or "Dark Commander wins!"
                p:message(text).and_then(function() notice.pending[id]=nil end)
            end
        end
    end
    local notice=instance.versus_notice
    notice.time=notice.time+elapsed
    return not next(notice.pending) or notice.time>=15
end

function LibPlugin.on_tick(delta_time)
    local elapsed = tonumber(delta_time) or 0
    local dead_instances = {}
    for area_id, instance in pairs(instances) do
        -- Once all players have left, the instance is only waiting for
        -- outgoing transfers/cleanup. Do not advance enemy turns on an
        -- empty mission (ready_count == #players can otherwise be 0 == 0).
        if instance.party_cleanup_requested then
            if instance.party_cleanup_retry then
                instance.party_cleanup_retry_time=(instance.party_cleanup_retry_time or 0)-elapsed
                if instance.party_cleanup_retry_time<=0 then dead_instances[#dead_instances+1]=area_id end
            end
        elseif instance.versus_result then
            if versus_result_ready(instance,elapsed) then dead_instances[#dead_instances+1]=area_id end
        elseif next(instance.pending_transfer_players or {}) then
            instance.transfer_wait=(instance.transfer_wait or 0)+elapsed
            if instance.transfer_wait>=60 then
                dead_instances[#dead_instances+1]=area_id
            end
        elseif #Linked.members(instance)>0 then
            if instance.linked then instance:tick_rooms(elapsed) else instance:on_tick(elapsed) end
        end
        if not instance.versus_result and not instance.party_cleanup_requested and #Linked.members(instance) == 0 and not instance:cleaning_up() then
            -- Normal returns may still be in flight even though the player
            -- session is already detached. Do not remove the instance's area
            -- until the engine reports its outgoing players outside it.
            local pending = instance.pending_exit_transfers
            local waiting = 0
            if type(pending) == "table" then
                for player_id, transfer in pairs(pending) do
                    local ok, current_area = pcall(Net.get_player_area, player_id)
                    if ok and Linked.contains(instance,current_area) then
                        waiting = waiting + 1
                        transfer.elapsed = (transfer.elapsed or 0) + elapsed
                        if transfer.elapsed >= 10 and not transfer.warned then
                            transfer.warned = true
                            log:warn_data("Liberation exit transfer has not reached target area", {
                                player_id = player_id,
                                instance_area_id = area_id,
                                requested_return_area = transfer.requested_area,
                                wait_seconds = transfer.elapsed,
                            })
                        end
                    else
                        pending[player_id] = nil
                    end
                end
            end
            if waiting == 0 then
                dead_instances[#dead_instances + 1] = area_id
            elseif not instance.return_cleanup_wait_logged then
                instance.return_cleanup_wait_logged = true
                log:info_data("Delaying liberation cleanup until return transfer completes", {
                    instance_area_id = area_id,
                    pending_return_players = waiting,
                })
            end
        end
    end
    for _, area_id in ipairs(dead_instances) do
        remove_instance(area_id)
    end
    for _, player in pairs(players) do
        player.moved = false
    end
end

function LibPlugin.handle_tile_interaction(player_id, x, y, z, button)
    local area_id = Net.get_player_area(player_id)
    local room=Linked.rooms[area_id] or instances[area_id]
    if room then
        room:handle_tile_interaction(player_id, x, y, z, button)
    end
end

function LibPlugin.handle_object_interaction(player_id, object_id, button)
    local area_id = Net.get_player_area(player_id)
    local area_gates = gate_to_area_map[area_id]

    -- Liberation Gate objects are registered by object id. Check them directly
    -- instead of requiring the area to also be marked as a waiting area.
    if area_gates and area_gates[object_id] ~= nil then
        detect_door_interaction(area_id, player_id, object_id, button)
        return
    end

    if waiting_area_map[area_id] ~= nil then
        detect_door_interaction(area_id, player_id, object_id, button)
    elseif Linked.rooms[area_id] then
        local room=Linked.rooms[area_id]
        if button==0 and Linked.use(room,player_id,object_id,"Interact Warp") then return end
        room:handle_object_interaction(player_id,object_id,button)
    elseif instances[area_id] ~= nil then
        instances[area_id]:handle_object_interaction(player_id, object_id, button)
    end
end

function LibPlugin.handle_actor_interaction(player_id,actor_id,button)
    local instance=instances[Net.get_player_area(player_id)]
    if instance and instance.commander_id then
        instance:handle_actor_interaction(player_id,actor_id,button)
    end
end

function LibPlugin.handle_textbox_response(player_id, response)
    local player = players[player_id]
    if player then
        player:handle_textbox_response(response)
    end
end

function LibPlugin.handle_battle_results(...)
    local arg_count = select('#', ...)
    local first = select(1, ...)
    local second = select(2, ...)
    log:info_data("plugin handle_battle_results invoked", {
        arg_count = arg_count,
        arg1_type = type(first),
        arg2_type = type(second),
    })
    local player_id, stats
    if arg_count == 1 and type(first) == "table" then
        player_id = first.player_id
        stats = first
    else
        player_id = first
        stats = second
    end
    local player = players[player_id]
    if player then
        player:handle_battle_results(stats)
    else
        log:warn_data("handle_battle_results: player not found", {
            player_id = tostring(player_id),
        })
    end
end

function LibPlugin.handle_battle_exit(...)
    local arg_count = select('#', ...)
    local first = select(1, ...)
    local second = select(2, ...)
    log:info_data("plugin handle_battle_exit invoked", {
        arg_count = arg_count,
        arg1_type = type(first),
        arg2_type = type(second),
    })
    local player_id, stats
    if arg_count == 1 and type(first) == "table" then
        player_id = first.player_id
        stats = first
    else
        player_id = first
        stats = second
    end
    local player = players[player_id]
    if player then
        player:handle_battle_exit(stats)
    else
        log:warn_data("handle_battle_exit: player not found", {
            player_id = tostring(player_id),
        })
    end
end

function LibPlugin.handle_player_avatar_change(player_id, details)
    local player = players[player_id]
    if not player then return end
    player.avatar_details = details
    if player.activity then
        player.activity:handle_player_avatar_change(player_id)
    end
end

function LibPlugin.handle_player_transfer(player_id)
    local player = players[player_id]
    if not player then return end

    local current_area_id = Net.get_player_area(player_id)
    local shared_instance = EzMapInstance.get_for_player(player_id)
    if shared_instance and shared_instance.metadata and shared_instance.metadata.game == "nebulous-liberations"
        and current_area_id ~= shared_instance.area_id
        and not (player.activity and player.activity.linked and Linked.contains(player.activity,current_area_id)) then
        local activity=player.activity
        if not activity or not (activity.pending_transfer_players and activity.pending_transfer_players[player_id]) then
            EzMapInstance.unregister_player(shared_instance.id, player_id)
            if activity and not player.pending_return_verification then
                activity:handle_player_disconnect(player_id)
                player.activity=nil
            end
        end
    end

    local player_pos = Net.get_player_position(player_id)
    if player_pos then
        player.x = player_pos.x
        player.y = player_pos.y
        player.z = player_pos.z
        if player.activity and player.activity.linked then Linked.arrived(player.activity,player,player_pos) end
    end

    -- Normal mission exits are requested by Player:boot_to_lobby(), before
    -- the final player is detached and the instance becomes cleanup-eligible.
    -- Compare the actual post-transfer area/position with the selector target;
    -- this also reveals later spawn/warp overrides in live server logs.
    local expected_return = player.pending_return_verification
    if expected_return and current_area_id ~= expected_return.source_area_id then
        local position_matches = player_pos
            and type(player_pos.x) == "number"
            and type(player_pos.y) == "number"
            and type(player_pos.z) == "number"
            and math.abs(player_pos.x - expected_return.x) <= 0.1
            and math.abs(player_pos.y - expected_return.y) <= 0.1
            and math.abs(player_pos.z - expected_return.z) <= 0.1
        local details = {
            player_id = player_id,
            return_source = expected_return.return_source,
            requested_area = expected_return.area_id,
            actual_area = current_area_id,
            requested_x = expected_return.x,
            requested_y = expected_return.y,
            requested_z = expected_return.z,
            actual_x = player_pos and player_pos.x,
            actual_y = player_pos and player_pos.y,
            actual_z = player_pos and player_pos.z,
            area_matches = current_area_id == expected_return.area_id,
            position_matches = not not position_matches,
        }
        if details.area_matches and position_matches then
            log:info_data("Liberation exit transfer verified", details)
        else
            log:warn_data("Liberation exit destination differs from request", details)
        end
        player.pending_return_verification = nil
        if player.heal_after_return then player:heal_after_return() end
    end

    if player.pending_battle_stats and player.resolve_battle then
        local area_id = Net.get_player_area(player_id)
        if player.activity and area_id == player.activity.area_id then
            log:info_data("handle_player_transfer: battle exit detected", {
                player_id = player_id,
                area_id = area_id,
                base_area_id = player.activity.base_area_id,
            })
            player:handle_battle_exit(player.pending_battle_stats)
        end
    end

    if player.activity then
        player.activity:handle_player_transfer(player_id)
    end
end

function LibPlugin.handle_player_request(player_id, data)
    if not players[player_id] then
        players[player_id] = Player:new(player_id)
    end
end

function LibPlugin.handle_player_disconnect(player_id)
    local player = players[player_id]
    if not player then return end
    player:handle_disconnect()
    local shared_instance = EzMapInstance.get_for_player(player_id)
    if shared_instance and shared_instance.metadata and shared_instance.metadata.game == "nebulous-liberations" then
        EzMapInstance.unregister_player(shared_instance.id, player_id)
    end
    players[player_id] = nil
end

function LibPlugin.handle_player_move(player_id, x, y, z)
    local player = players[player_id]
    if not player then return end
    if player.pending_battle_stats and player.resolve_battle then
        log:info_data("handle_player_move: battle exit detected via movement", {
            player_id = player_id,
            new_x = x,
            new_y = y,
            new_z = z,
        })
        player:handle_battle_exit(player.pending_battle_stats)
    end
    player.moved = true
    player.x = x
    player.y = y
    player.z = z
    if player.activity and player.activity.linked and Net.get_player_area(player_id)==player.activity.area_id then
        Linked.move(player.activity,player_id,x,y,z)
    end
end

local function resolve_area_reference(area_reference, area_ids)
    if type(area_reference) ~= "string" or area_reference == "" then
        return nil
    end

    -- Area custom properties and Tiled object properties may contain either
    -- the runtime area ID or the human-readable area name. Interaction
    -- callbacks use the runtime ID returned by Net.get_player_area().
    for _, candidate_id in ipairs(area_ids) do
        if tostring(candidate_id) == area_reference then
            return candidate_id
        end
    end

    for _, candidate_id in ipairs(area_ids) do
        if Net.get_area_name(candidate_id) == area_reference then
            return candidate_id
        end
    end

    return nil
end

local function register_waiting_area(source_area_id, source_area_name, waiting_area, respawn_area, area_ids)
    if type(waiting_area) ~= "string" or waiting_area == "" then
        return
    end

    local waiting_area_id = resolve_area_reference(waiting_area, area_ids)
    if waiting_area_id then
        waiting_area_map[waiting_area_id] = true
        -- A waiting/respawn destination is not a recruitment-area declaration.
        -- Gates and explicit map properties now own recruitment scope.
        log:debug_data("Registered Liberation waiting area", {
            source_area_id = source_area_id,
            source_area_name = source_area_name,
            configured_waiting_area = waiting_area,
            resolved_waiting_area_id = waiting_area_id,
            respawn_area = respawn_area,
        })
    else
        log:warn_data("Could not resolve Liberation Waiting Area", {
            source_area_id = source_area_id,
            source_area_name = source_area_name,
            configured_waiting_area = waiting_area,
            respawn_area = respawn_area,
        })
    end
end

local function initialize_areas()
    local areas = Net.list_areas() or {}
    for _, area_id in ipairs(areas) do
        local area_name = Net.get_area_name(area_id)
        local custom_parameters = Net.get_area_custom_properties(area_id) or {}
        local area_respawn = custom_parameters[Constants.CustomProperties.RespawnArea]
        local area_waiting = custom_parameters[Constants.CustomProperties.WaitingArea]

        -- Keep support for legacy map-level properties, but Liberation Config
        -- object properties are the current source for mission map settings.
        if area_respawn and area_respawn ~= "" then
            respawn_table[area_name] = area_respawn
        end
        if area_waiting and area_waiting ~= "" then
            register_waiting_area(area_id, area_name, area_waiting, area_respawn, areas)
        elseif area_respawn and area_respawn ~= "" then
            register_waiting_area(area_id, area_name, area_respawn, area_respawn, areas)
        end

        local objects = Net.list_objects(area_id) or {}
        for _, obj_id in ipairs(objects) do
            local obj = Net.get_object_by_id(area_id, obj_id)
            if obj and obj.data and obj.data.gid and obj.type then
                local panel_type = obj.type
                if panel_type == Constants.PanelTypes.ItemPanel or
                   panel_type == Constants.PanelTypes.DarkHole or
                   panel_type == Constants.PanelTypes.IndestructiblePanel or
                   panel_type == Constants.PanelTypes.BonusPanel or
                   panel_type == Constants.PanelTypes.TrapPanel or
                   panel_type == Constants.PanelTypes.PanelGate or
                   panel_type == Constants.PanelTypes.DarkPanel then
                    PanelRegistry.register(panel_type, { gids = { obj.data.gid } })
                end
            end
        end

        -- Liberation Tileset belongs to the Tiled "Liberation Config" object,
        -- not to the map/area custom properties.
        local config_tileset_path
        for _, obj_id in ipairs(objects) do
            local obj = Net.get_object_by_id(area_id, obj_id)
            if obj and obj.type == "Liberation Config" then
                local properties = obj.custom_properties or {}
                local configured_path = properties[Constants.CustomProperties.LiberationTileset]
                local config_respawn = properties[Constants.CustomProperties.RespawnArea]
                local config_waiting = properties[Constants.CustomProperties.WaitingArea]

                -- Waiting Area is authored on each Liberation Config object in
                -- the mission map. It points back to the lobby/waiting map;
                -- recruitment scope is configured separately on the gate.
                if config_respawn and config_respawn ~= "" then
                    respawn_table[area_name] = config_respawn
                end
                if config_waiting and config_waiting ~= "" then
                    register_waiting_area(
                        area_id,
                        area_name,
                        config_waiting,
                        config_respawn,
                        areas
                    )
                elseif config_respawn and config_respawn ~= "" then
                    register_waiting_area(
                        area_id,
                        area_name,
                        config_respawn,
                        config_respawn,
                        areas
                    )
                end

                if type(configured_path) == "string" and configured_path ~= "" then
                    config_tileset_path = configured_path
                end
            end
        end

        if config_tileset_path then
            local tileset_ok, tileset = pcall(function()
                return Net.get_tileset(area_id, config_tileset_path)
            end)
            if tileset_ok and tileset and tileset.first_gid and tileset.tilecount then
                for gid = tileset.first_gid, tileset.first_gid + tileset.tilecount - 1 do
                    if PanelRegistry.get_type_by_gid(gid) == nil then
                        PanelRegistry.register(Constants.PanelTypes.DarkPanel, { gids = { gid } })
                    end
                end
            else
                log:warn_data("Could not register Liberation Tileset panels from Liberation Config", {
                    area_id = area_id,
                    tileset_path = config_tileset_path,
                    lookup_succeeded = tileset_ok,
                    error = tileset_ok and nil or tostring(tileset),
                })
            end
        end
        -- Validate even when the optional tileset lookup fails.
        Validation.report(area_id)

        -- NPC placeholders may already have been removed by EZNPC preload.
        -- Read both cached and live NPCs; identical region registration is safe.
        local Cache = require("scripts/ezlibs-scripts/ezcache")
        local function configure_npc(obj)
            if not obj or (obj.type ~= "NPC" and obj.class ~= "NPC") then return end
            local p = obj.custom_properties or {}
            if p["Party Area"] == nil and p["Party Area Trigger"] == nil then return end
            local _, err = GateParty.configure(area_id, obj)
            if err then log:warn_data("NPC recruitment configuration invalid", {
                area_id=area_id, object_id=obj.id, error=err,
            }) end
        end
        for _, obj in pairs(Cache.cache[tostring(area_id)] or {}) do configure_npc(obj) end
        for _, id in ipairs(objects) do configure_npc(Net.get_object_by_id(area_id, id)) end

        gate_to_area_map[area_id] = gate_to_area_map[area_id] or {}
        for _, obj_id in ipairs(objects) do
            local obj = Net.get_object_by_id(area_id, obj_id)
            if obj and obj.custom_properties then
                local properties = obj.custom_properties
                local mission_area = properties[Constants.CustomProperties.LiberationMapFileName]
                if not mission_area or mission_area == "" then
                    mission_area = properties[Constants.CustomProperties.LiberationMapName]
                end
                if mission_area == "" then mission_area = nil end
                local is_gate = obj.type == "Liberation Gate" or obj.class == "Liberation Gate"

                -- The class/type check makes the intended Tiled object explicit,
                -- while the property check preserves compatibility with maps whose
                -- gate objects were authored before the type was registered.
                if mission_area and (is_gate
                    or properties[Constants.CustomProperties.LiberationMapFileName]
                    or properties[Constants.CustomProperties.LiberationMapName]) then
                    gate_to_area_map[area_id][obj_id] = mission_area
                    local party_mode, party_error = GateParty.configure(area_id, obj, mission_area)
                    if party_error then
                        log:warn_data("Liberation Gate recruitment configuration invalid", {
                            area_id=area_id, object_id=obj_id, error=party_error,
                        })
                    end
                    log:debug_data("Registered Liberation Gate", {
                        area_id = area_id,
                        object_id = obj_id,
                        object_type = obj.type,
                        mission_area = mission_area,
                        party_mode = party_mode,
                    })
                elseif is_gate then
                    log:warn_data("Liberation Gate has no mission destination property", {
                        area_id = area_id,
                        object_id = obj_id,
                        property_name = Constants.CustomProperties.LiberationMapFileName,
                    })
                end
            end
        end
    end
end

-- The persistent Gold Prog is spawned by eznpcs from the default-map NPC
-- placeholder. Its Dialogue event reuses this plugin's party-aware launcher.
local MissionSelector = require(
    "scripts/ezlibs-custom/nebulous-liberations/liberations/mission_selector")
MissionSelector.register(LibPlugin)

-- TilesetEmbedder.run() already returns the promise created by
-- Async.promisify(). Chain initialization directly to that promise instead of
-- wrapping it in another coroutine and awaiting it again.
TilesetEmbedder.run().and_then(function()
    initialize_areas()
end)

return LibPlugin