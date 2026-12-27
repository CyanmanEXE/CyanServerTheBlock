local Results=require("scripts/ezlibs-scripts/ezencounters/results")
local Packages=require("scripts/ezlibs-scripts/ezencounters/registry")
local Life=require("scripts/ezlibs-scripts/ezencounters/lifecycle")
local Snapshot=require("scripts/ezlibs-scripts/ezencounters/snapshot")
local EzLobby = require("scripts/activityAPI/lobby")
local logger = require('scripts/logger/logger').register('ezencounters'):register_subsystem("main")
local ezwarps = require('scripts/ezlibs-scripts/ezwarps/main')
local ezmemory = require('scripts/ezlibs-scripts/ezmemory')
local helpers = require('scripts/ezlibs-scripts/helpers')
local eztriggers = require('scripts/ezlibs-scripts/eztriggers/eztriggers')
local object_registry = require('scripts/ezlibs-scripts/object_registry')
local ezbus = require('scripts/ezlibs-scripts/ezbus')
local ezconfig = require('scripts/ezlibs-scripts/ezconfig')
local RewardProcessor = require('scripts/ezlibs-scripts/ezencounters/rewards')
local ScaleRegistry = require('scripts/ezlibs-scripts/ezencounters/scale_registry')
-- Server boot: scan installed mod archives once before encounter tables are
-- registered and before players can enter any EZEncounters battle.
ScaleRegistry.init()

local ezencounters = {}
ezencounters.results=Results
local player_last_position = {}
local player_steps_since_encounter = {}
-- Keep names isolated per area. Names like Encounter1 occur in many area
-- tables; the legacy global lookup is allowed only for unique names.
local named_encounters = {}
local named_encounters_by_area = {}
local ambiguous_named_encounters = {}
local provided_encounter_assets = {}


local encounter_areas = setmetatable({}, { __mode = "k" })

-- Ensure encounters directory exists
helpers.ensure_directory(ezconfig.ENCOUNTERS_PATH)

local load_encounters_for_areas = function ()
    local areas = Net.list_areas()
    local area_encounter_tables = {}
    for i, area_id in ipairs(areas) do
        local encounter_table_path = ezconfig.ENCOUNTERS_PATH .. area_id
        local status, err = pcall(function () require(encounter_table_path) end)
        if status == true then
            area_encounter_tables[area_id] = require(encounter_table_path)
            -- Only .encounters participates in random selection. Optional
            -- .bosses and .special_encounters are registered for explicit
            -- named starts, but must never enter the random encounter pool.
            local encounter_sections = {
                "encounters",
                "bosses",
                "special_encounters",
            }
            provided_encounter_assets[area_id] = provided_encounter_assets[area_id] or {}
            local area_named = {}
            local area_ambiguous = {}
            named_encounters_by_area[tostring(area_id)] = area_named
            for _, section_name in ipairs(encounter_sections) do
                local section = area_encounter_tables[area_id][section_name]
                if type(section) == "table" then
                    for index, encounter_info in ipairs(section) do
                        encounter_areas[encounter_info] = area_id
                        if encounter_info.path and not provided_encounter_assets[area_id][encounter_info.path] then
                            Packages.known(encounter_info.path)
                            logger:info('[ezencounters] providing mob package '..encounter_info.path..' to '..tostring(area_id))
                            local ok, result = pcall(Net.provide_asset, area_id, encounter_info.path)
                            if ok and result ~= false then
                                provided_encounter_assets[area_id][encounter_info.path] = true
                            else
                                print("[EZDBG][SERVER][EZENCOUNTERS_AREA_PROVISION_FAIL]", tostring(area_id), tostring(encounter_info.path), tostring(result))
                            end
                        end
                        if encounter_info.name then
                            logger:info('[ezencounters] loaded named encounter '..encounter_info.name..' ('..section_name..')')
                            if area_named[encounter_info.name] or area_ambiguous[encounter_info.name] then
                                area_ambiguous[encounter_info.name] = true
                                area_named[encounter_info.name] = nil
                                logger:info('[ezencounters] duplicate name within area: '..tostring(area_id)..' / '..encounter_info.name)
                            else
                                area_named[encounter_info.name] = encounter_info
                            end
                            if named_encounters[encounter_info.name]
                                and named_encounters[encounter_info.name] ~= encounter_info then
                                ambiguous_named_encounters[encounter_info.name] = true
                                named_encounters[encounter_info.name] = nil
                            elseif not ambiguous_named_encounters[encounter_info.name] then
                                named_encounters[encounter_info.name] = encounter_info
                            end
                        end
                    end
                end
            end
            logger:info('[ezencounters] loaded encounter table for '..area_id)
        end
    end
    return area_encounter_tables
end

local area_encounter_tables = load_encounters_for_areas()
local preload=require("scripts/ezlibs-scripts/ezencounters/preload").new(
    provided_encounter_assets,require("scripts/ezlibs-scripts/ezencounters/preload_config"))
ezencounters.handle_player_request=preload.request
ezencounters.handle_player_join=preload.join
ezencounters.on_tick=preload.tick

-- Public lookup for systems that need the canonical encounter definition but
-- must retain their own battle/session wrapper (for example, NebuLibs terrain
-- and health handling). The returned table is the registered definition itself.
ezencounters.get_encounter_by_name = function(encounter_name, area_id)
    if encounter_name == nil then return nil end
    local name = tostring(encounter_name)
    if area_id ~= nil then
        local area_named = named_encounters_by_area[tostring(area_id)]
        return area_named and area_named[name] or nil
    end
    if ambiguous_named_encounters[name] then
        logger:info('[ezencounters] ambiguous encounter name; provide area_id: '..name)
        return nil
    end
    return named_encounters[name]
end


-- Opt-in bridge for other external game modes that WANT battle rewards.
-- Nebulous Liberations deliberately does not register its battles here:
-- liberation victories yield panel/mission loot, never battle-result drops.
-- A token avoids clearing a newer context after an older promise completes.
ezencounters.register_external_battle = function(pid,data,opts)
    local draft=Snapshot.copy(data or {})
    local c,err=Life.claim(pid,{external=true,encounter_info=draft,encounter_data=draft,
        area_id=opts and opts.area_id,options=opts or {}})
    return c and c.token,err
end

ezencounters.clear_external_battle = function(pid,token)
    local c=Life.current(pid)
    return c~=nil and c.external==true and Life.cancel(pid,"external cleared",token)
end

ezencounters.resolve_encounter = function(encounter_reference, area_id)
    if encounter_reference == nil then return nil end
    local reference = tostring(encounter_reference):match('^%s*(.-)%s*$')
    if reference == '' then return nil end
    local definition = ezencounters.get_encounter_by_name(reference, area_id)
    if definition then return definition end
    -- Only actual package paths fall back to a direct path definition.
    if reference:find('/') or reference:find('\\') or reference:match('%.zip$') then
        return { path = reference }
    end
    return nil
end

local function should_record_step(player_id)
    local player_area = Net.get_player_area(player_id)
    if not player_last_position[player_id] then
        return false
    end
    if Net.is_player_battling(player_id) then
        return false
    end
    if ezwarps.player_is_in_animation(player_id) then
        return false
    end
    local last_pos = player_last_position[player_id]
    local last_tile = Net.get_tile(player_area, last_pos.x, last_pos.y, last_pos.z) -- { gid, flipped_horizontally, flipped_vertically, rotated }
    local tile_tileset_info =  Net.get_tileset_for_tile(player_area, last_tile.gid) -- { path, first_gid }?
    if not tile_tileset_info then
        return false
    end
    if string.find(tile_tileset_info.path,'conveyer') then
        return false
    end
    return true
end

ezencounters.increment_steps_since_encounter = function (player_id)
    if not should_record_step(player_id) then
        return
    end
    local player_area = Net.get_player_area(player_id)
    local encounter_table = area_encounter_tables[player_area]
    if not player_steps_since_encounter[player_id] then
        player_steps_since_encounter[player_id] = 1
    else
        player_steps_since_encounter[player_id] = player_steps_since_encounter[player_id] + 1
    end
    if encounter_table then
        local minimum_steps = tonumber(encounter_table.minimum_steps_before_encounter) or 0
        if player_steps_since_encounter[player_id] >= minimum_steps then
            ezencounters.try_random_encounter(player_id, encounter_table)
        end
    end
end

ezencounters.handle_player_move = function(player_id, x, y, z)
    local floor = math.floor
    local rounded_pos_x = floor(x)
    local rounded_pos_y = floor(y)
    local rounded_pos_z = floor(z)
    local last_tile = player_last_position[player_id]
    if not last_tile then
        -- Initial position is an anchor, not a walked step.
        player_last_position[player_id] = {x=rounded_pos_x,y=rounded_pos_y,z=rounded_pos_z}
        return
    end
    if last_tile.x == rounded_pos_x and last_tile.y == rounded_pos_y
        and last_tile.z == rounded_pos_z then
        return
    end
    -- Check the tile being LEFT (not the destination) for conveyors before
    -- updating the stored position. A movement packet within one tile should
    -- never increase the encounter counter.
    ezencounters.increment_steps_since_encounter(player_id)
    player_last_position[player_id] = {x=rounded_pos_x,y=rounded_pos_y,z=rounded_pos_z}
end

ezencounters.pick_encounter_from_table = function (encounter_table)
    local options = type(encounter_table) == "table" and encounter_table.encounters or nil
    if type(options) ~= "table" or #options == 0 then
        return nil
    end

    local total_weight = 0
    for _, option in ipairs(options) do
        total_weight = total_weight + (tonumber(option.weight) or 0)
    end
    if total_weight <= 0 then
        return options[math.random(#options)]
    end

    local crawler = math.random() * total_weight
    for i, option in ipairs(options) do
        crawler = crawler - (tonumber(option.weight) or 0)
        if crawler <= 0 then
            return options[i]
        end
    end
    return options[1]
end

ezencounters.try_random_encounter = function (player_id,encounter_table)
    if not EzLobby.is_available(player_id) then return end
    -- Bosses and special_encounters are deliberately never part of random
    -- selection. An area containing only explicit encounters simply has no
    -- random encounter roll.
    if type(encounter_table.encounters) ~= "table" or #encounter_table.encounters == 0 then
        return
    end
    if math.random() <= (tonumber(encounter_table.encounter_chance_per_step) or 0) then
        local encounter_info = ezencounters.pick_encounter_from_table(encounter_table)
        if encounter_info then
            ezencounters.begin_encounter(player_id, encounter_info)
        end
    end
end

-- FIXED: Now returns the stats
ezencounters.begin_encounter_by_name = function(player_id,encounter_name,trigger_object,runtime_data)
    return async(function ()
        local area_id = Net.get_player_area(player_id)
        local encounter_info = ezencounters.get_encounter_by_name(encounter_name, area_id)
        -- Cloned areas may not have their own encounter table. A globally
        -- unique name is safe there; an ambiguous name is not.
        if not encounter_info and not named_encounters_by_area[tostring(area_id)] then
            encounter_info = ezencounters.get_encounter_by_name(encounter_name)
        end
        if encounter_info then
            local stats = await(ezencounters.begin_encounter(player_id,encounter_info,trigger_object,runtime_data))
            return stats
        else
            logger:info('[ezencounters] no encounter with name ',encounter_name,' has been added to any encounter tables!')
            return nil
        end
    end)
end

local function launch(pid,info,trigger,runtime,session,request)
    return async(function()
        if type(info)~="table" or type(info.path)~="string" or info.path=="" then
            return Results.failure("missing encounter package")
        end
        local allowed,reason=EzLobby.can_start_battle(pid,session)
        if not allowed then return Results.failure(reason) end
        local draft=Snapshot.merge(info,runtime)
        local selected_path=info.path
        local context,why=Life.claim(pid,{
            area_id=draft._base_area_id or encounter_areas[info] or Net.get_player_area(pid),
            encounter_info=Snapshot.copy(info),encounter_data=draft,session=session,
        })
        if not context then return Results.failure(why) end
        ezencounters.clear_tiles_since_encounter(pid)
        local payload={}
        local started,promise,_,ticket=require("scripts/ezlibs-scripts/ezencounters/dispatch").initiate_encounter(pid,info.path,payload,{
            session=session,fight_id=context.token,mode=request and request.mode or draft.parser or "standard",
            prepare=function()
                local event={player_id=pid,fight_id=context.token,encounter_info=context.encounter_info,
                    encounter_data=draft,trigger_object=trigger,area_id=context.area_id}
                ezbus:emit("encounter_preparing",event)
                ezbus:emit("encounter_started",event)
                if Life.current(pid)~=context then return false,"encounter interrupted during preparation" end
                if request and request.mode=="liberation" then
                    draft.no_battle_rewards=true
                    context.options={disable_rewards=true}
                end
                local enriched
                if request and request.mode=="custom" then
                    enriched=Snapshot.copy(request.data or {})
                else
                    enriched=ScaleRegistry.enrich(Snapshot.payload(draft),selected_path)
                    if request or Packages.known(selected_path) then
                        require("scripts/ezlibs-scripts/ezencounters/api").validate(enriched,selected_path)
                    end
                end
                for k,v in pairs(enriched) do payload[k]=v end
                return true
            end
        })
        if not started then
            Life.detach(pid,context.token)
            ezbus:emit("encounter_cancelled",{player_id=pid,fight_id=context.token,reason=promise})
            return Results.failure(promise)
        end
        if request and request.timeout_seconds and request.timeout_seconds>0 and Async.sleep then
            Async.sleep(request.timeout_seconds).and_then(function()
                if Life.current(pid)==context then Life.cancel(pid,"timeout",context.token) end
            end)
        end
        local ok,stats=pcall(Life.wait,context,promise)
        if not ok or type(stats)~="table" or stats.missing_battle_results or stats.cancelled then
            Life.cancel(pid,"missing results",context.token)
            if not ok or type(stats)~="table" then return context.interrupted or Results.normalize(context.result) end
        end
        if not request then
            -- Legacy dialogue waits on its own exit barrier. Return a copy
            -- so its exit-field merge cannot modify the native event.
            return Snapshot.copy(stats)
        end
        if not stats.cancelled and not stats.missing_battle_results then
            require("scripts/ezlibs-scripts/ezencounters/dispatch").drain(ticket,20)
            if Life.current(pid)==context then Life.detach(pid,context.token) end
        end
        local result=Results.normalize(context.result or stats,context.token)
        result.player_id,result.mode,result.package=pid,request.mode,info.path
        result.source=request.source or {name=info.name,area_id=context.area_id}
        result.rewards,result.reward_totals=context.packets,context.totals
        return result
    end)
end

ezencounters.begin_encounter=function(pid,info,trigger,runtime,session)
    return launch(pid,info,trigger,runtime,session)
end
require("scripts/ezlibs-scripts/ezencounters/api").install(ezencounters,launch)

ezencounters.clear_tiles_since_encounter = function (player_id)
    player_steps_since_encounter[player_id] = nil
end

ezencounters.clear_last_position = function (player_id)
    logger:info('[ezencounters] clearing last position')
    player_last_position[player_id] = nil
    ezencounters.clear_tiles_since_encounter(player_id)
end

Net:on("battle_results", function(event)
    local player_id = event.player_id
    local context = Life.detach(player_id)
    local packets, totals, reward_source = nil, nil, nil
    if context then
        -- Remove context first: even an unexpected duplicate event/callback
        -- cannot grant these rewards twice.
        context.result=event
        if context.session and not EzLobby.owns(player_id,context.session.lobby_id,
                context.session.activity,"player","active") then
            context.options={disable_rewards=true}
        end

        local encounter_info = context.encounter_info or {}
        local encounter_data = context.encounter_data or encounter_info
        local area_id = context.area_id or encounter_areas[encounter_info]
        local area_table = area_id and area_encounter_tables[tostring(area_id)] or nil
        local options = context.options or {}
        local no_results = encounter_data.no_results == true
            or encounter_info.no_results == true

        -- External battle health remains owned by its calling game mode.
        -- Regular encounters only allow persistent HP rewards when explicitly
        -- opted in via persistent_health=true.
        local persistent_health = not context.external
            and (encounter_data.persistent_health == true
                or encounter_info.persistent_health == true
                or (area_table and area_table.persistent_health == true))
        -- External callers can bind a reward to their exact active activity.
        -- A late native result after departure/rollback cannot mint prizes.
        local deny_external = false
        if context.external then
            if options.activity_session then
                local session = options.activity_session
                deny_external = not EzLobby.owns(player_id, session.lobby_id,
                    session.activity, "player", "active")
            end
            if options.require_native_victory == true then
                deny_external = deny_external or tonumber(event.reason) ~= 1
                    or event.cancelled == true or event.fled == true or event.escape == true
            end
        end
        local reward_options = {
            disable_rewards = no_results or options.disable_rewards == true or deny_external,
            disable_health_rewards = options.disable_health_rewards == true
                or not persistent_health,
            persistent_health = persistent_health,
        }
        local callbacks, seen = {}, {}
        local function append_callback(callback, info)
            if type(callback) == 'function' and not seen[callback] then
                seen[callback] = true
                callbacks[#callbacks + 1] = {fn = callback, info = info}
            end
        end
        append_callback(encounter_info.results_callback, encounter_info)
        append_callback(encounter_data.results_callback, encounter_data)
        if area_table then append_callback(area_table.results_callback, encounter_info) end

        local ok, result1, result2, result3 = pcall(
            RewardProcessor.finish, player_id, area_table, encounter_info,
            encounter_data, event, reward_options, callbacks)
        if ok then
            packets, totals, reward_source = result1, result2, result3
        else
            print('[ezencounters] WARNING: battle reward processing failed: '
                .. tostring(result1))
        end
    end

    if context then
        context.packets,context.totals=packets,totals
        ezbus:emit("encounter_results",{player_id=player_id,fight_id=context.token,
            result=Results.normalize(event,context.token)})
        ezbus:emit("encounter_rewards",{player_id=player_id,fight_id=context.token,
            rewards=packets,reward_totals=totals,reward_source=reward_source})
    end
    -- Keep the existing event fields; additional metadata is optional and
    -- only populated for battles registered with ezencounters.
    ezbus:emit("encounter_finished", {
        player_id = player_id,
        managed = context ~= nil, fight_id=context and context.token, outcome=Results.outcome(event),
        area_id = context and context.area_id,
        encounter_info = context and context.encounter_info,
        rewards = packets,
        reward_totals = totals,
        reward_source = reward_source,
        stats = {
            health = event.health,
            reason = event.reason,
            time = event.time,
            ran = event.ran,
            emotion = event.emotion,
            turns = event.turns,
            enemies = event.enemies,
            score = event.score
        }
    })
    -- In some builds resolve() resumes Runner synchronously. Publish its
    -- reward totals before allowing the next floor to advance.
    if context and context.finish then context.finish(event) end
end)

-- The native result arrives before battle_exit. If a battle exits without
-- results, discard its opt-in context so the next encounter cannot use it.
-- In PvP this happens independently for each participant.
local function interrupt(pid,why)
    local c=Life.current(pid)
    if c and Life.cancel(pid,why,c.token) then
        ezbus:emit("encounter_cancelled",{player_id=pid,fight_id=c.token,reason=why})
    end
end
Net:on("battle_exit",function(event)
    interrupt(event.player_id,"exit without results")
end)
ezencounters.handle_player_transfer=function(pid)
    preload.transfer(pid)
    interrupt(pid,"transfer")
    ezencounters.clear_last_position(pid)
end
ezencounters.handle_player_disconnect=function(pid)
    preload.leave(pid)
    interrupt(pid,"disconnect")
    ezencounters.clear_last_position(pid)
end

local function on_radius_encounter_triggered(event)
    return async(function ()
        logger:info('[ezencounters] radius encounter triggered ',event.object.custom_properties)
        local player_area = Net.get_player_area(event.player_id)
        local is_hidden_already = ezmemory.object_is_hidden_from_player(event.player_id,player_area,event.object.id)
        if is_hidden_already then
            return
        end
        local encounter_name = tostring(event.object.custom_properties["Name"] or ""):match("^%s*(.-)%s*$")
        local stats = false
        local props=event.object.custom_properties
        if (tonumber(props["Encounter Config"]) or 0)>0 or (tonumber(props.Chain) or 0)>0 then
            local requests,final=ezencounters.resolve_trigger(event.player_id,player_area,event.object)
            if not requests then
                logger:info("[ezencounters] trigger rejected ",final)
                return
            end
            local results=await(ezencounters.chain(requests,final))
            stats=results[#requests]
        elseif encounter_name and encounter_name:match("%S") then
            stats = await(ezencounters.begin_encounter_by_name(event.player_id,encounter_name,event.object))
        else
            local path=tostring(props.Path or ""):match("^%s*(.-)%s*$")
            if path=="" then return end
            local encounter_info = {path=path}
            stats = await(ezencounters.begin_encounter(event.player_id,encounter_info,event.object))
        end
        if not Results.won(stats) or Net.get_player_area(event.player_id)~=player_area then return stats end
        if tostring(event.object.custom_properties["Once"])=="true" then
            ezmemory.hide_object_from_player(event.player_id,player_area,event.object.id)
        end
        ezmemory.hide_object_from_player_till_disconnect(event.player_id,player_area,event.object.id)
        return stats
    end)
end

-- Register handler for Radius Encounter objects
ezencounters.resolve_trigger=function(pid,area,obj)
    return require("scripts/ezlibs-scripts/ezencounters/tiled").resolve(ezencounters,pid,area,obj,area_encounter_tables)
end
local function add_radius(area_id, object)
    local radius = tonumber(object.custom_properties["Radius"] or 1)
    local emitter = eztriggers.add_radius_trigger(area_id, object, radius, radius, 0, 0)
    emitter:on('entered', function(event)
        return on_radius_encounter_triggered(event)
    end)
end
object_registry.register_handler("Radius Encounter",add_radius)
object_registry.register_handler("Encounter Trigger",add_radius)

return ezencounters