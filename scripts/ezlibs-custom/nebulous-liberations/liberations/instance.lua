local Phase=require("scripts/ezlibs-custom/nebulous-liberations/liberations/phase_banner")
local Flicker=require("scripts/ezlibs-custom/nebulous-liberations/liberations/panel_flicker")
local Darkloid=require("scripts/ezlibs-custom/nebulous-liberations/liberations/darkloid")
local PlayerControl = require("scripts/player-interface/main")
local FreeCamera = require("scripts/ezlibs-custom/nebulous-liberations/liberations/free_camera")
-- Lazy load for ordinary PvE and legacy test harnesses; no additional
-- startup dependency chain or global listener is needed.
local function versus_api()
    return require("scripts/ezlibs-custom/nebulous-liberations/liberations/versus_battle")
end
local function commander_api()
    return require("scripts/ezlibs-custom/nebulous-liberations/liberations/commander")
end
-- instance.lua
local SharedLogger = require("scripts/logger/logger")
local log = SharedLogger.register("nebulous-liberations"):register_subsystem("instance")

local Direction = require("scripts/libs/direction")
local PlayerSession = require("scripts/ezlibs-custom/nebulous-liberations/liberations/player_session")
local Enemy = require("scripts/ezlibs-custom/nebulous-liberations/liberations/enemy")
local EnemyHelpers = require("scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_helpers")
local DarkHoleSpawns = require("scripts/ezlibs-custom/nebulous-liberations/liberations/dark_hole_spawns")
local PanelEncounters = require("scripts/ezlibs-custom/nebulous-liberations/liberations/panel_encounters")
local Loot = require("scripts/ezlibs-custom/nebulous-liberations/liberations/loot")
local Preloader = require("scripts/ezlibs-custom/nebulous-liberations/liberations/preloader")
local Constants = require("scripts/ezlibs-custom/nebulous-liberations/liberations/constants")
local EnemyConfig = require("scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_config")
local BattleScale = require("scripts/ezlibs-custom/nebulous-liberations/liberations/battle_scale")
local Numbered = require("scripts/ezlibs-custom/nebulous-liberations/liberations/numbered_properties")
local EnemyTemplates = require("scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_templates")
local SubsystemLogger = require("scripts/ezlibs-custom/nebulous-liberations/liberations/logger")
local spawn_log = SubsystemLogger.spawning
local encounter_log = SubsystemLogger.encounters
local PanelRegistry = require("scripts/ezlibs-custom/nebulous-liberations/liberations/panel_registry")
local CameraSequence = require("scripts/ezlibs-custom/nebulous-liberations/liberations/camera_sequence")
local PointsGauge = require("scripts/ezlibs-custom/nebulous-liberations/liberations/points_gauge")
local HPIndicators = require("scripts/ezlibs-custom/nebulous-liberations/liberations/hp_indicators")
local Emotes = require("scripts/libs/emotes")
local ezmemory = require("scripts/ezlibs-scripts/ezmemory")
local helpers = require('scripts/ezlibs-scripts/helpers')

local function includes(table, value)
    for _, v in ipairs(table) do
        if value == v then
            return true
        end
    end
    return false
end

-- Build a per-battle copy of an encounter definition. Enemy entries are copied
-- individually because persistent liberation enemies may override `health`;
-- mutating the cached area encounter definition would leak that HP into later
-- encounters that use the same definition.
local function normalize_enemy_name(value)
    if value == nil then return nil end
    return string.lower(tostring(value):gsub("%s*:%s*%-?%d+%s*$", ""))
end

-- A Dark Hole's Minion Health Override controls the battle HP of the enemy
-- spawned by that Dark Hole (for example, its BigBrute). It intentionally
-- does not change the other entries in the shared encounter definition.
-- Apply a Dark Hole's Minion Health Override to its own persistent world bot.
-- EnemyHelpers.update_name also refreshes the viewer-specific HP indicators,
-- so the map bot, its displayed name, and its associated encounter stay aligned.
local function apply_panel_enemy_config(panel, enemy)
    if not panel or not enemy then return end
    local cfg = panel.enemy_config
    if cfg then
        EnemyConfig.apply(enemy, cfg)
        enemy.configured_max_hp = cfg.max_hp ~= nil
        EnemyHelpers.update_name(enemy)
    end
end

local function apply_dark_hole_minion_health_to_bot(dark_hole, enemy)
    if not dark_hole or not enemy then return 0 end

    local properties = dark_hole.custom_properties or {}
    local health_override = tonumber(
        properties[Constants.CustomProperties.MinionHealthOverride]) or 0
    if health_override <= 0 or enemy.configured_max_hp then return 0 end

    enemy.health = health_override
    enemy.max_health = health_override
    EnemyHelpers.update_name(enemy)

    log:info_data("Dark Hole Minion Health Override applied to world bot", {
        dark_hole_x = dark_hole.x,
        dark_hole_y = dark_hole.y,
        enemy_id = enemy.id,
        enemy_template = enemy.template_name,
        enemy_name = enemy.battle_name or enemy.name,
        health = enemy.health,
        max_health = enemy.max_health,
    })

    return health_override
end

-- A Dark Hole's bot has its own named encounter, independent of the set
-- offered when liberating its source panel. Keep the name attached to the
-- persistent bot so moving and respawning it do not lose that association.
local function assign_dark_hole_bot_encounter(dark_hole, enemy)
    if enemy then enemy.source_dark_hole = dark_hole end
    if not dark_hole or not enemy then return end
    local cfg = dark_hole.enemy_config or {}
    local props = dark_hole.custom_properties or {}
    enemy.ow_bot_encounter_name = cfg.encounter_name
        or (props[Constants.CustomProperties.OWBotEncounter] ~= "" and props[Constants.CustomProperties.OWBotEncounter])
        or (props[Constants.CustomProperties.LegacyBossEncounter] ~= "" and props[Constants.CustomProperties.LegacyBossEncounter])
        or enemy.ow_bot_encounter_name or enemy.default_ow_bot_encounter_name
end

local function apply_dark_hole_minion_health_override(encounter_data, dark_hole, enemy)
    local properties = dark_hole and dark_hole.custom_properties or {}
    local health_override = tonumber(
        properties[Constants.CustomProperties.MinionHealthOverride]) or 0
    if health_override <= 0 or (enemy and enemy.configured_max_hp) then
        return 0, nil
    end

    -- Legacy custom encounter packages (for example, the NebuLibs BigBrute
    -- package) consume a top-level data.health value rather than
    -- data.enemies[].health. Keep both payload shapes synchronized.
    if type(encounter_data) == "table" then
        encounter_data.health = health_override
    end

    local expected_alias = enemy and normalize_enemy_name(enemy.template_name)
    local expected_display_name = enemy
        and normalize_enemy_name(enemy.battle_name or enemy.name)

    for _, enemy_info in ipairs(encounter_data and encounter_data.enemies or {}) do
        if type(enemy_info) == "table" then
            local encounter_alias = normalize_enemy_name(enemy_info.name)
            if (expected_alias and encounter_alias == expected_alias)
                or (expected_display_name and encounter_alias == expected_display_name) then
                enemy_info.health = health_override
                enemy_info.max_hp = health_override
                return 1, enemy_info.name
            end
        end
    end

    -- A one-entry encounter has only one possible enemy. This also supports
    -- encounter aliases that intentionally differ from the world-bot template.
    local entries = encounter_data and encounter_data.enemies
    if type(entries) == "table" and #entries == 1 and type(entries[1]) == "table" then
        entries[1].health = health_override
        entries[1].max_hp = health_override
        return 1, entries[1].name
    end

    return 0, nil
end


local function copy_music_definition(music)
    if type(music) ~= "table" then return nil end
    return {
        path = type(music.path) == "string" and music.path or "",
        loop_start = tonumber(music.loop_start) or 0,
        loop_end = tonumber(music.loop_end) or 0,
    }
end

-- A player can turn around only when the battle formation places their
-- territory between enemy territory on both sides. Inspect authored teams
-- rather than relying exclusively on the overworld's panel-derived terrain.
-- When no teams were authored, ezencounters constructs them from `terrain`.
local function is_surrounded_battle_formation(teams, terrain)
    if type(teams) ~= "table" then
        return terrain == "surrounded"
    end

    -- Match the actual left -> player -> right layout on at least one row.
    -- A row must have an enemy tile on either side of a player tile; merely
    -- having enemy tiles elsewhere on the battlefield is not sufficient.
    for _, row in ipairs(teams) do
        if type(row) == "table" then
            local enemy_on_left = false
            local player_in_middle = false
            for x = 1, 6 do
                local team = tonumber(row[x])
                if team == 1 then
                    if player_in_middle then
                        return true
                    end
                    enemy_on_left = true
                elseif team == 2 and enemy_on_left then
                    player_in_middle = true
                end
            end
        end
    end
    return false
end

local function build_encounter_data(encounter_definition, overrides, persistent_enemy)
    local data = {}

    for key, value in pairs(encounter_definition or {}) do
        if key ~= "path" and key ~= "weight" then
            if key == "enemies" and type(value) == "table" then
                data.enemies = {}
                for index, enemy_info in ipairs(value) do
                    local enemy_copy = {}
                    for enemy_key, enemy_value in pairs(enemy_info) do
                        enemy_copy[enemy_key] = enemy_value
                    end
                    data.enemies[index] = enemy_copy
                end
            elseif key == "freedom_mission" and type(value) == "table" then
                data.freedom_mission = {}
                for mission_key, mission_value in pairs(value) do
                    data.freedom_mission[mission_key] = mission_value
                end
            elseif key == "music" then
                data.music = copy_music_definition(value)
            else
                data[key] = value
            end
        end
    end

    for key, value in pairs(overrides or {}) do
        if key == "music" then
            data.music = copy_music_definition(value)
        elseif key == "freedom_mission" and type(value) == "table" then
            local mission = {}
            for mission_key, mission_value in pairs(data.freedom_mission or {}) do
                mission[mission_key] = mission_value
            end
            for mission_key, mission_value in pairs(value) do
                mission[mission_key] = mission_value
            end
            data.freedom_mission = mission
        elseif key ~= "enemies" then
            data[key] = value
        end
    end

    -- Liberation missions award loot through panels, never battle result drops.
    -- Do not mutate the cached encounter definition or regular EZEncounters.
    data.no_battle_rewards = true
    data.parser = data.parser or "liberation"

    -- The actual battle teams determine whether players are surrounded.
    -- When there is no authored teams matrix, ezencounters derives it from
    -- the overworld terrain. Override the encounter's authored flip flag for
    -- Liberation only; regular encounters and Endless Runner stay unchanged.
    local surrounded = is_surrounded_battle_formation(data.teams, data.terrain)
    if type(data.freedom_mission) == "table" then
        data.freedom_mission.player_can_flip = surrounded
    end
    if surrounded and type(data.enemies)=="table" then
        local balance=require("scripts/ezlibs-custom/nebulous-liberations/liberations/surrounded_formation")
        if not balance(data) then
            log:warn_data("Insufficient safe surrounded spawn tiles",{terrain=data.terrain})
        end
    end

    local health_applied = false
    local matched_enemy_alias = nil

    -- Legacy custom encounter packages receive their associated enemy's
    -- current HP through the top-level `health` field. The shared ezencounters
    -- package receives the same value on the matching data.enemies entry below.
    if persistent_enemy and persistent_enemy.health ~= nil then
        data.health = persistent_enemy.health
    end

    local expected_alias = persistent_enemy
        and normalize_enemy_name(persistent_enemy.template_name)
    local expected_display_name = persistent_enemy
        and normalize_enemy_name(persistent_enemy.battle_name or persistent_enemy.name)

    if persistent_enemy and type(data.enemies) == "table" then
        -- ezencounters resolves data.enemies[index].name through its
        -- enemy_packages table. Prefer the exact template registry key, which
        -- is that package alias; only fall back to the display name for older
        -- enemy objects that do not carry template_name.
        for _, enemy_info in ipairs(data.enemies) do
            if type(enemy_info) == "table" then
                local encounter_alias = normalize_enemy_name(enemy_info.name)
                local alias_matches = expected_alias and encounter_alias == expected_alias
                local display_name_matches = expected_display_name
                    and encounter_alias == expected_display_name
                if alias_matches or display_name_matches then
                    if persistent_enemy.health ~= nil then
                        enemy_info.health = persistent_enemy.health
                    end
                    if persistent_enemy.battle_rank ~= nil then
                        enemy_info.rank_override = persistent_enemy.battle_rank
                    end
                    -- Deferred-native HP: EZEncounters' spawn mutator
                    -- establishes maximum HP on the first positive set_health().
                    -- Starting/current HP is applied separately afterward.
                    local maximum = tonumber(persistent_enemy.max_health)
                    if maximum and maximum > 0 and maximum < math.huge then
                        enemy_info.max_hp = maximum
                        if #data.enemies == 1 then data.max_hp = maximum end
                    end
                    health_applied = true
                    matched_enemy_alias = enemy_info.name
                    break
                end
            end
        end
    end

    -- A single-entry encounter has only one possible target. This fallback
    -- handles package aliases that intentionally differ from the world-bot
    -- template without risking HP being assigned to an unrelated enemy in a
    -- multi-enemy encounter.
    if persistent_enemy and not health_applied
        and type(data.enemies) == "table"
        and #data.enemies == 1
        and type(data.enemies[1]) == "table" then
        if persistent_enemy.health ~= nil then
            data.enemies[1].health = persistent_enemy.health
        end
        if persistent_enemy.battle_rank ~= nil then
            data.enemies[1].rank_override = persistent_enemy.battle_rank
        end
        local maximum = tonumber(persistent_enemy.max_health)
        if maximum and maximum > 0 and maximum < math.huge then
            data.enemies[1].max_hp = maximum
            data.max_hp = maximum
        end
        health_applied = true
        matched_enemy_alias = data.enemies[1].name
    end

    local entry_summary = {}
    for index, enemy_info in ipairs(data.enemies or {}) do
        if type(enemy_info) == "table" then
            entry_summary[#entry_summary + 1] = string.format(
                "%d:%s health=%s max_hp=%s starting_hp=%s rank=%s scale=%s",
                index,
                tostring(enemy_info.name),
                tostring(enemy_info.health),
                tostring(enemy_info.max_hp),
                tostring(enemy_info.starting_hp),
                tostring(enemy_info.rank),
                tostring(enemy_info.scale)
            )
        end
    end

    -- Battle scaling is applied after this builder by BattleScale.apply().
    -- HP synchronization and visual scale must remain independent because
    -- Dark Hole liberation-list battles do not inherit the source bot's HP.

    -- Bot Config effects target only the same matched persistent enemy.
    -- Copy the existing authored array before appending runtime data.
    if persistent_enemy and health_applied and type(persistent_enemy.battle_effects) == "table"
        and #persistent_enemy.battle_effects > 0 then
        for _, entry in ipairs(data.enemies or {}) do
            if entry.name == matched_enemy_alias then
                local effects = {}
                if type(entry.effects) == "table" then
                    for _, effect in ipairs(entry.effects) do effects[#effects+1] = effect end
                elseif entry.effects ~= nil then
                    print("[EZFX][INVALID]", "effects", "target", tostring(entry.name), "expected array")
                end
                for _, name in ipairs(persistent_enemy.battle_effects) do effects[#effects+1] = name end
                entry.effects = effects
                break
            end
        end
    end

    -- Battle modifiers are metadata for compatible encounter/character packages.
    -- These are intentionally not applied as unverified global damage hooks.
    if persistent_enemy and type(data.enemies) == "table" then
        for _, entry in ipairs(data.enemies) do
            local alias = normalize_enemy_name(entry.name)
            if (expected_alias and alias == expected_alias) or
                (expected_display_name and alias == expected_display_name) or #data.enemies == 1 then
                entry.attack_multiplier = persistent_enemy.battle_attack_multiplier or 1
                entry.defense_multiplier = persistent_enemy.battle_defense_multiplier or 1
                break
            end
        end
    end

    if persistent_enemy and not health_applied then
        log:warn_data("Persistent enemy did not match an ezencounters enemy entry", {
            template_name = tostring(persistent_enemy.template_name),
            battle_name = tostring(persistent_enemy.battle_name or persistent_enemy.name),
            persistent_health = persistent_enemy.health,
            expected_alias = tostring(expected_alias),
            expected_display_name = tostring(expected_display_name),
            encounter_entries = table.concat(entry_summary, " | "),
        })
    end

    if persistent_enemy then
        print('[EZHP][SERVER][BATTLE_HANDOFF]',
            'template', tostring(persistent_enemy.template_name),
            'ow_health', tostring(persistent_enemy.health),
            'ow_max', tostring(persistent_enemy.max_health),
            'top_max', tostring(data.max_hp),
            'matched', tostring(health_applied),
            'alias', tostring(matched_enemy_alias),
            'entries', table.concat(entry_summary, ' | '))
    end

    return data, health_applied, matched_enemy_alias
end

-- Preserve HP independence: list encounters build without a persistent bot,
-- but may still inherit visual scale from the Dark Hole's Tiled configuration.
local function apply_battle_visuals(data, source, mission, panel, encounter_definition, encounter_source)
    return BattleScale.apply(data, source, {
        base_area_id = mission.base_area_id,
        source_object_id = panel and panel.visual_object_id,
        encounter_name = encounter_definition and encounter_definition.name,
        encounter_source = encounter_source,
        scope = source and source.battle_scale_scope
            or panel and panel.enemy_config and panel.enemy_config.battle_scale_scope,
    })
end

local debug = false

-- Tiled object classes are authoritative when they identify a known panel.
-- GID lookup remains the fallback for tile-based panel objects and legacy maps.
local function resolve_panel_type(object)
    if type(object) ~= "table" then
        return nil
    end

    local object_type = object.type
    local panel_types = Constants.PanelTypes

    if object_type == panel_types.DarkPanel
        or object_type == panel_types.DarkHole
        or object_type == panel_types.IndestructiblePanel
        or object_type == panel_types.ItemPanel
        or object_type == panel_types.PanelGate
        or object_type == panel_types.BonusPanel
        or object_type == panel_types.TrapPanel then
        return object_type
    end

    if object_type == panel_types.DarkHoleBuffedVirus then
        return panel_types.DarkHole
    end

    local gid = object.data and object.data.gid
    if gid ~= nil then
        return PanelRegistry.get_type_by_gid(gid)
    end

    return nil
end

local function is_panel(self, object)
    return resolve_panel_type(object) ~= nil
end

-- DEBUGLIB is a catalog test map. Unlike normal Liberation maps, its
-- hundreds of test panels are not intended to attack at the same time.
-- Keep the authored encounters/panels available while limiting active bots,
-- HP digits, camera sequences and network packets to the player's vicinity.
local DEBUGLIB_CATALOG_WAKE_RADIUS = 9
local DEBUGLIB_CATALOG_SLEEP_RADIUS = 16
local DEBUGLIB_CATALOG_TURN_RADIUS = 12
local DEBUGLIB_CATALOG_REFRESH_SECONDS = 0.4
local DEBUGLIB_CATALOG_SPAWN_BUDGET = 3
local DEBUGLIB_CATALOG_DESPAWN_BUDGET = 6

-- Cache the active players' current coordinates once per refresh/turn.
-- Reading Net.get_player_position hundreds of times per tick caused avoidable
-- server work on DEBUGLIB's long testing corridor.
local function get_active_mission_player_positions(mission)
    local positions = {}
    for _, player in ipairs(mission.players or {}) do
        local area_ok, area = pcall(Net.get_player_area, player.id)
        if area_ok and area == mission.area_id then
            local position_ok, position = pcall(Net.get_player_position, player.id)
            local px = position_ok and type(position) == "table" and tonumber(position.x)
                or tonumber(player.x)
            local py = position_ok and type(position) == "table" and tonumber(position.y)
                or tonumber(player.y)
            local pz = position_ok and type(position) == "table" and tonumber(position.z)
                or tonumber(player.z)
            if px and py and pz then
                positions[#positions + 1] = {x = px, y = py, z = pz}
            end
        end
    end
    return positions
end

local function distance_to_player_positions(positions, position)
    local closest = math.huge
    for _, player in ipairs(positions) do
        if math.floor(player.z) == math.floor(position.z) then
            local distance = math.max(math.abs(math.floor(player.x) - math.floor(position.x)),
                math.abs(math.floor(player.y) - math.floor(position.y)))
            if distance < closest then closest = distance end
        end
    end
    return closest
end

-- Only labeled DEBUGLIB testing viruses are streamed. All mission panels,
-- encounter configs, and regular mission enemy behavior remain intact.
local function is_debuglib_catalog_test(mission, object, object_type)
    return mission.base_area_id == "DEBUGLIB"
        and object_type == Constants.PanelTypes.DarkHoleBuffedVirus
        and type(object.name) == "string"
        and object.name:sub(1, 7) == "TEST - "
end

local function is_adjacent(position_a, position_b)
    if position_a.z ~= position_b.z then
        return false
    end
    local x_diff = math.abs(math.floor(position_a.x) - math.floor(position_b.x))
    local y_diff = math.abs(math.floor(position_a.y) - math.floor(position_b.y))
    return x_diff + y_diff == 1
end

local function boot_player(player, isVictory, mapName)
    Net.set_player_emote(player.id, Emotes.BLANK)
    PlayerControl.release_capture(player.id, "liberation:turn")
    player:boot_to_lobby(isVictory, mapName)
end

local function liberate(self)
    FreeCamera.finish(self)
    if self.commander_id then
        self:set_versus_result("liberators")
        return
    end
    HPIndicators.destroy(self)
    for _, layer in pairs(self.panels) do
        for _, row in pairs(layer) do
            for _, panel in pairs(row) do
                if panel then
                    self:remove_panel(panel)
                end
            end
        end
    end
    self.panels = {}
    for _, enemy in ipairs(self.enemies) do
        Net.remove_bot(enemy.id, false)
    end
    self.enemies = {}

    log:info_data("Liberation victory", {
        base_area_id = self.base_area_id,
        instance_area_id = self.area_id,
        area_name = self.area_name,
        target_phase = self.target_phase,
        actual_phase = self.phase,
    })

    Net.set_background(
        self.area_id,
        Net.get_area_custom_properties(self.area_id)[Constants.CustomProperties.BackgroundTexture],
        Net.get_area_custom_properties(self.area_id)[Constants.CustomProperties.BackgroundAnimation],
        Net.get_area_custom_properties(self.area_id)[Constants.CustomProperties.BackgroundVelX],
        Net.get_area_custom_properties(self.area_id)[Constants.CustomProperties.BackgroundVelY]
    )
    Net.set_song(self.area_id, Net.get_area_custom_properties(self.area_id)[Constants.CustomProperties.Song])

    local victory_message = self.area_name .. " Liberated\nTarget: " .. self.target_phase .. "\nActual: " .. self.phase
    for _, player in ipairs(self.players) do
        player:message(victory_message).and_then(function()
            boot_player(player, true, self.area_name)
        end)
    end
end

local function normalized_reference(value)
    if value == nil or value == "" then return nil end
    return tostring(value)
end

local function boss_group_ids_from_properties(properties)
    local ids = {}
    local seen = {}
    properties = properties or {}

    for _, boss_id in ipairs(Numbered.boss_ids(properties)) do
        if not seen[boss_id] then
            seen[boss_id] = true
            ids[#ids + 1] = boss_id
        end
    end

    return ids
end

local function object_is_associated_with_boss(properties, boss_group_id)
    for _, boss_id in ipairs(boss_group_ids_from_properties(properties)) do
        if boss_id == tostring(boss_group_id) then
            return true
        end
    end
    return false
end

local function count_dark_holes_for_boss(self, boss_definition)
    local count = 0
    for _, dark_hole in ipairs(self.dark_holes or {}) do
        if object_is_associated_with_boss(dark_hole.custom_properties, boss_definition.group_id) then
            count = count + 1
        end
    end
    return count
end

local function convert_indestructible_panels(self)
    local slide_time = .5
    local hold_time = 2
    local converting = {}
    local remaining = {}
    local camera_bosses = {}
    local camera_boss_seen = {}

    local function add_camera_focus(definition)
        if definition and not camera_boss_seen[definition.group_id] then
            camera_boss_seen[definition.group_id] = true
            -- Camera focuses on this group's Boss Dark Panel, even if its
            -- overworld bot has not spawned or another boss spawned afterward.
            camera_bosses[#camera_bosses + 1] = definition
        end
    end

    for _, panel in ipairs(self.indestructible_panels or {}) do
        local properties = panel.custom_properties or {}
        local shared = properties[Constants.CustomProperties.Shared] == true
            or properties[Constants.CustomProperties.Shared] == "true"
        local panel_boss_ids = boss_group_ids_from_properties(properties)
        local should_convert = false
        local satisfied_bosses = {}
        if shared then
            should_convert = #self.dark_holes == 0
        elseif #panel_boss_ids > 0 then
            local requirement_type = properties[Constants.CustomProperties.Type] or "All"
            if requirement_type ~= "Any" then requirement_type = "All" end
            local cleared_count = 0
            for _, panel_boss_id in ipairs(panel_boss_ids) do
                for _, definition in ipairs(self.boss_definitions or {}) do
                    if definition.group_id == panel_boss_id then
                        if count_dark_holes_for_boss(self, definition) == 0 then
                            cleared_count = cleared_count + 1
                            satisfied_bosses[#satisfied_bosses + 1] = definition
                        end
                        break
                    end
                end
            end
            if requirement_type == "Any" then
                should_convert = cleared_count > 0
            else
                should_convert = cleared_count == #panel_boss_ids
            end
        else
            -- Unassociated panels retain mission-wide behavior.
            should_convert = #self.dark_holes == 0
        end
        if should_convert then
            converting[#converting + 1] = panel
            if shared then
                -- A shared panel may also name a specific boss group. Prefer
                -- that group over the last spawned boss or unrelated bosses.
                for _, definition in ipairs(self.boss_definitions or {}) do
                    if count_dark_holes_for_boss(self, definition) == 0 then
                        if #panel_boss_ids == 0
                            or object_is_associated_with_boss(properties, definition.group_id) then
                            add_camera_focus(definition)
                        end
                    end
                end
            else
                for _, definition in ipairs(satisfied_bosses) do
                    add_camera_focus(definition)
                end
            end
        else
            remaining[#remaining + 1] = panel
        end
    end

    if #converting == 0 then return end
    local resume_free_camera = FreeCamera.suspend(self)

    local sessions = {}
    for _, session in pairs(self.player_sessions) do
        sessions[#sessions + 1] = session
        if Net.get_area_custom_properties(self.area_id)[Constants.CustomProperties.VictoryLapSong] then
            Net.set_song(self.area_id, Net.get_area_custom_properties(self.area_id)[Constants.CustomProperties.VictoryLapSong])
        end
        PlayerControl.acquire_capture(session.player.id, "liberation:turn")
    end

    -- Visit every distinct associated boss once. With multiple boss groups,
    -- using `self.boss` points to whichever one spawned last, which can be
    -- unrelated to the panels just converted.
    for _, definition in ipairs(camera_bosses) do
        local x, y, z = definition.x + .5, definition.y + .5, definition.z
        for _, session in ipairs(sessions) do
            Net.slide_player_camera(session.player.id, x, y, z, slide_time)
            Net.move_player_camera(session.player.id, x, y, z, hold_time)
        end
        Async.await(Async.sleep(slide_time + hold_time))
    end

    log:info_data("Converting indestructible panels", {
        base_area_id = self.base_area_id,
        instance_area_id = self.area_id,
        panel_count = #converting,
        remaining_count = #remaining,
        boss_camera_focus_count = #camera_bosses,
    })

    local converted = {}
    for _, panel in ipairs(converting) do
        local actual_panel = Net.get_object_by_id(self.area_id, panel.visual_object_id)
        if actual_panel then
            actual_panel.data.gid = self.BASIC_PANEL_GID_LIST[#self.BASIC_PANEL_GID_LIST]
            actual_panel.type = Constants.PanelTypes.DarkPanel
            panel.type = Constants.PanelTypes.DarkPanel
            panel.visual_gid = self.BASIC_PANEL_GID_LIST[#self.BASIC_PANEL_GID_LIST]
            Net.set_object_data(self.area_id, actual_panel.id, actual_panel.data)
            Net.set_object_data(self.area_id, panel.id, panel.data)
            converted[#converted+1] = panel
        end
    end
    self.indestructible_panels = remaining
    local unlock_wave = Flicker.play(self,"indestructible-panel",converted)

    -- Hold on the associated boss long enough to display the unlock.
    if #camera_bosses > 0 then
        for _, session in ipairs(sessions) do
            local definition = camera_bosses[#camera_bosses]
            Net.move_player_camera(session.player.id,
                definition.x + .5, definition.y + .5, definition.z, Flicker.duration)
        end
        if not unlock_wave then Async.await(Async.sleep(Flicker.duration)) end
    end
    Flicker.await_wave(self,unlock_wave)
    if self.disposed then return end

    for _, session in ipairs(sessions) do
        local player = session.player
        Net.slide_player_camera(player.id, player.x, player.y, player.z, slide_time)
    end
    Async.await(Async.sleep(slide_time))
    for _, session in ipairs(sessions) do
        local player = session.player
        Net.unlock_player_camera(player.id)
        if not session.completed_turn then
            PlayerControl.release_capture(player.id, "liberation:turn")
        end
        player:say("Indestructible Panels have been unlocked!")
    end
    resume_free_camera()
end

local DARK_HOLE_SHAPE = {
    {1, 1, 1},
    {1, 1, 1},
    {1, 1, 1},
}

local function liberate_panel(self, player_session)
    if not player_session:is_active() then return end
    local player = player_session.player
    local selection = player_session.selection
    local panel = selection.root_panel

    local co = coroutine.create(function()
        log:info_data("Player liberating panel", {
            base_area_id = self.base_area_id,
            instance_area_id = self.area_id,
            player_id = player.id,
            panel_type = panel.type,
            panel_x = panel.x,
            panel_y = panel.y,
            panel_z = panel.z,
            ability = player_session.ability and player_session.ability.name,
            order_points = self.order_points,
            phase = self.phase,
        })

        local boss=self.commander_id and self:get_enemy_at(panel.x,panel.y,panel.z)
        if boss and boss.player_id then
            local won,reason=versus_api().challenge(self,player_session,boss)
            if not player_session:is_active() then return end
            if won then
                selection:clear()
                HPIndicators.remove_enemy(self,boss)
                self:remove_panel(panel)
                self:handle_boss_defeated(boss)
            elseif reason=="resolved" then
                player_session:complete_turn()
            else
                selection:clear()
                PlayerControl.release_capture(player.id,"liberation:turn")
                if reason=="busy" then player:say_with_mug("The boss is already being challenged. Try again.") end
            end
            return
        end
        if panel.type == Constants.PanelTypes.BonusPanel then
            if panel.custom_properties[Constants.CustomProperties.Message] then
                Async.await(player:message_with_mug(panel.custom_properties[Constants.CustomProperties.Message]))
            else
                Async.await(player:message_with_mug("A BonusPanel! What's it hiding?"))
            end
            if not player_session:is_active() then return end
            self:remove_panel(panel)
            selection:clear()
            Async.await(Loot.loot_bonus_panel(self, player_session, panel))
            PlayerControl.release_capture(player.id, "liberation:turn")
        elseif panel.type == Constants.PanelTypes.DarkHole then
            if panel.custom_properties[Constants.CustomProperties.Message] then
                Async.await(player:message_with_mug(panel.custom_properties[Constants.CustomProperties.Message]))
            else
                Async.await(player:message_with_mug("A Dark Hole! Begin liberation!"))
            end
            if not player_session:is_active() then return end
            local enemy = panel.enemy
            -- Initialize the transient Dark Hole battle from its associated
            -- persistent world bot. Battle results are deliberately not written
            -- back to that bot after this encounter.
            local data = {
                terrain = PanelEncounters.resolve_terrain(self, player)
            }
            local encounter_category = enemy and enemy.is_boss and "bosses"
                or enemy and enemy.is_special_encounter and "special_encounters"
                or "encounters"
            local properties = panel.custom_properties or {}
            local liberation_candidates = PanelEncounters.resolve_dark_hole_liberation_encounters(
                self.base_area_id, properties[Constants.CustomProperties.LiberationEncounterConfig]
                    or properties[Constants.CustomProperties.DarkHoleLiberationEncounters])
            -- An empty/disabled/invalid weighted list falls back to the OW
            -- encounter instead of leaving the liberation action unplayable.
            local encounter_definition = PanelEncounters.pick_weighted(liberation_candidates)
            local uses_liberation_list = encounter_definition ~= nil
            if not uses_liberation_list then
                encounter_definition = PanelEncounters.resolve_enemy_encounter(
                    self.base_area_id, encounter_category, enemy, properties, panel.enemy_config)
            end
            log:info_data("Initiating dark hole encounter", {
                encounter_source = uses_liberation_list and "liberation_list" or "bot_encounter",
                liberation_candidate_count = #liberation_candidates,
                selected_encounter_name = encounter_definition and encounter_definition.name,
                ow_bot_encounter_name = enemy and enemy.ow_bot_encounter_name
                    or properties[Constants.CustomProperties.OWBotEncounter]
                    or properties[Constants.CustomProperties.LegacyBossEncounter],
                base_area_id = self.base_area_id,
                instance_area_id = self.area_id,
                area_name = self.area_name,
                player_id = player.id,
                enemy_name = enemy and enemy.battle_name,
                enemy_health = enemy and enemy.health,
                encounter_path = encounter_definition and encounter_definition.path,
                terrain = data.terrain,
                phase = self.phase,
            })
            if not encounter_definition or not encounter_definition.path then
                log:error_data("Missing encounter definition for dark hole", {
                    base_area_id = self.base_area_id,
                    player_id = player.id,
                })
                player_session:complete_turn()
                return
            end
            if self.encounter_music then
                data.music = self.encounter_music
            end
            -- The dedicated liberation list is a separate battle; its
            -- enemies must retain their authored HP rather than inherit HP
            -- from the Dark Hole's persistent overworld bot.
            local battle_bot = nil
            if not uses_liberation_list then
                battle_bot = enemy
            end
            local encounter_data, persistent_health_applied, persistent_health_alias =
                build_encounter_data(encounter_definition, data, battle_bot)
            local scale_result = apply_battle_visuals(encounter_data,
                enemy or panel.enemy_config, self, panel, encounter_definition,
                uses_liberation_list and "liberation_list" or "bot_encounter")
            local minion_health_applied_count, minion_health_matched_alias = 0, nil
            if battle_bot then
                minion_health_applied_count, minion_health_matched_alias =
                    apply_dark_hole_minion_health_override(encounter_data, panel, battle_bot)
            end
            local minion_health_override = tonumber(
                (panel.custom_properties or {})[Constants.CustomProperties.MinionHealthOverride]) or 0
            log:info_data("Prepared dark hole encounter data", {
                encounter_name = encounter_definition.name,
                persistent_enemy = enemy and (enemy.battle_name or enemy.name),
                persistent_health = enemy and enemy.health,
                persistent_scale = enemy and enemy.scale,
                resolved_battle_scale = scale_result.scale,
                battle_scale_scope = scale_result.scope,
                battle_scale_target = scale_result.target,
                battle_scale_updated_count = scale_result.count,
                persistent_health_applied = persistent_health_applied,
                persistent_health_matched_alias = persistent_health_alias,
                minion_health_override = minion_health_override,
                minion_health_applied_count = minion_health_applied_count,
                minion_health_matched_alias = minion_health_matched_alias,
                encounter_enemy_entries = (function()
                    local entries = {}
                    for index, enemy_info in ipairs(encounter_data.enemies or {}) do
                        if type(enemy_info) == "table" then
                            entries[#entries + 1] = {
                                index = index,
                                name = enemy_info.name,
                                health = enemy_info.health,
                                max_hp = enemy_info.max_hp,
                                starting_hp = enemy_info.starting_hp,
                                rank = enemy_info.rank,
                                scale = enemy_info.scale,
                            }
                        end
                    end
                    return entries
                end)(),
                freedom_mission = encounter_data.freedom_mission ~= nil,
                resolved_terrain = encounter_data.terrain,
                player_can_flip = encounter_data.freedom_mission
                    and encounter_data.freedom_mission.player_can_flip or false,
            })
            if battle_bot and minion_health_override > 0 and minion_health_applied_count == 0 then
                log:warn_data("Dark Hole Minion Health Override did not match an encounter enemy", {
                    dark_hole_x = panel.x,
                    dark_hole_y = panel.y,
                    spawned_enemy_template = enemy and enemy.template_name,
                    spawned_enemy_name = enemy and (enemy.battle_name or enemy.name),
                    encounter_name = encounter_definition.name,
                    minion_health_override = minion_health_override,
                })
            end
            -- Always check the chosen package on the actual cloned area. This
            -- also handles Encounter Path overrides not in the base table.
            if not PanelEncounters.ensure_encounter_asset(self.area_id, encounter_definition.path) then
                log:error_data("Liberation encounter aborted: battle package unavailable", {
                    base_area_id = self.base_area_id,
                    instance_area_id = self.area_id,
                    encounter_name = encounter_definition.name,
                    package_path = encounter_definition.path,
                    player_id = player.id,
                })
                player_session:complete_turn()
                return
            end
            local encounter_valid, encounter_problem =
                PanelEncounters.validate_encounter_data(encounter_data, encounter_definition.path)
            if not encounter_valid then
                log:error_data("Blocked invalid Liberation battle payload", {
                    base_area_id = self.base_area_id,
                    instance_area_id = self.area_id,
                    encounter_name = encounter_definition.name,
                    problem = encounter_problem,
                })
                player_session:complete_turn()
                return
            end
            log:info_data("Dispatching liberation encounter to client", {
                base_area_id = self.base_area_id,
                instance_area_id = self.area_id,
                encounter_name = encounter_definition.name,
                package_path = encounter_definition.path,
                enemy_count = type(encounter_data.enemies) == "table" and #encounter_data.enemies or 0,
                has_positions = type(encounter_data.positions) == "table",
                has_player_positions = type(encounter_data.player_positions) == "table",
                terrain = encounter_data.terrain,
                player_id = player.id,
            })
            if not player_session:is_active() then return end
            local results = Async.await(player_session:initiate_encounter(encounter_definition.path, encounter_data))
            if not player_session:is_active() then return end
            -- Deliberately do not synchronize Dark Hole battle results to the
            -- persistent bot. Only a battle started directly on an active bot
            -- panel may change that bot's saved HP.
            log:info_data("Dark hole encounter results", {
                base_area_id = self.base_area_id,
                instance_area_id = self.area_id,
                player_id = player.id,
                success = results.success,
                turns = results.turns,
                ran = tostring(results.ran),
                reason = tostring(results.reason),
                escape = tostring(results.escape),
                fled = tostring(results.fled),
                health = results.health,
                enemy_count = #(results.enemies or results.Enemies or {}),
                persistent_health_synced = false,
                retained_enemy_health = enemy and enemy.health,
            })
            if not results.success then
                player_session:complete_turn()
                return
            end
            -- On a successful Dark Hole battle, liberate every adjacent
            -- liberatable panel, except panels occupied by any bot. The
            -- selection filter is broadened only for this operation.
            selection:set_include_all_liberatable_panels(true)
            selection:set_shape(DARK_HOLE_SHAPE, 0, -1)
            local panels = selection:get_panels()
            selection:set_include_all_liberatable_panels(false)
            Async.await(player_session:liberate_panels(panels, results))
            if self.disposed then return end
            Async.await(Enemy.destroy(self, panel.enemy))
            if self.disposed then return end
            Async.await(player_session:loot_panels(panels, false, false))
            if self.disposed then return end
            self:spawn_bosses_for_cleared_dark_holes()
            -- Evaluate every Indestructible Panel against its configured Boss
            -- ID 1/2 requirements after each successful Dark Hole liberation.
            convert_indestructible_panels(self)
            player_session:complete_turn()
        else
            if panel.custom_properties[Constants.CustomProperties.Message] then
                Async.await(player:message_with_mug(panel.custom_properties[Constants.CustomProperties.Message]))
            else
                Async.await(player:message_with_mug("Let's do it! Liberate panels!"))
            end
            if not player_session:is_active() then return end
            local enemy = self:get_enemy_at(panel.x, panel.y, panel.z)
            local data = { terrain = PanelEncounters.resolve_terrain(self, player) }
            local encounter_definition
            if panel.custom_properties[Constants.CustomProperties.EncounterPath] then
                encounter_definition = PanelEncounters.resolve_encounter_value(
                    panel.custom_properties[Constants.CustomProperties.EncounterPath], self.base_area_id)
            else
                local encounter_category = enemy and enemy.is_boss and "bosses"
                    or enemy and enemy.is_special_encounter and "special_encounters"
                    or "encounters"
                encounter_definition = PanelEncounters.resolve_enemy_encounter(
                    self.base_area_id, encounter_category, enemy, panel.custom_properties, panel.enemy_config)
            end
            if enemy then
                data.health = enemy.health
            end
            log:info_data("Initiating panel encounter", {
                base_area_id = self.base_area_id,
                instance_area_id = self.area_id,
                area_name = self.area_name,
                player_id = player.id,
                panel_type = panel.type,
                panel_x = panel.x,
                panel_y = panel.y,
                panel_z = panel.z,
                enemy_name = enemy and enemy.battle_name,
                enemy_health = enemy and enemy.health,
                source = enemy and "enemy_on_panel" or "panel",
                encounter_path = encounter_definition and encounter_definition.path,
                terrain = data.terrain,
                phase = self.phase,
            })
            if not encounter_definition or not encounter_definition.path then
                log:error_data("Missing encounter definition for panel", {
                    base_area_id = self.base_area_id,
                    player_id = player.id,
                    panel_x = panel.x,
                    panel_y = panel.y,
                })
                player_session:complete_turn()
                return
            end
            if self.encounter_music then
                data.music = self.encounter_music
            end
            local encounter_data, encounter_health_applied, matched_enemy_alias = build_encounter_data(
                encounter_definition, data, enemy)
            -- A normal panel has no Dark Hole scale source unless it holds a
            -- configured enemy. Avoid leaking Dark Hole category defaults to
            -- unrelated generic panel encounters.
            local scale_result = apply_battle_visuals(encounter_data,
                enemy, self, panel, encounter_definition, "panel")
            local encounter_enemy_entries = {}
            for index, enemy_info in ipairs(encounter_data.enemies or {}) do
                if type(enemy_info) == "table" then
                    encounter_enemy_entries[#encounter_enemy_entries + 1] = {
                        index = index,
                        name = enemy_info.name,
                        health = enemy_info.health,
                        max_hp = enemy_info.max_hp,
                        starting_hp = enemy_info.starting_hp,
                        rank = enemy_info.rank,
                        scale = enemy_info.scale,
                    }
                end
            end
            log:info_data("Prepared panel encounter data", {
                encounter_name = encounter_definition.name,
                persistent_enemy = enemy and (enemy.battle_name or enemy.name),
                persistent_enemy_template = enemy and enemy.template_name,
                persistent_health = enemy and enemy.health,
                matched_enemy_alias = matched_enemy_alias,
                enemy_entry_health_applied = encounter_health_applied,
                resolved_battle_scale = scale_result.scale,
                battle_scale_scope = scale_result.scope,
                battle_scale_target = scale_result.target,
                battle_scale_updated_count = scale_result.count,
                encounter_enemy_entries = encounter_enemy_entries,
                freedom_mission = encounter_data.freedom_mission ~= nil,
                resolved_terrain = encounter_data.terrain,
                player_can_flip = encounter_data.freedom_mission
                    and encounter_data.freedom_mission.player_can_flip or false,
            })
            -- Always check the chosen package on the actual cloned area. This
            -- also handles Encounter Path overrides not in the base table.
            if not PanelEncounters.ensure_encounter_asset(self.area_id, encounter_definition.path) then
                log:error_data("Liberation encounter aborted: battle package unavailable", {
                    base_area_id = self.base_area_id,
                    instance_area_id = self.area_id,
                    encounter_name = encounter_definition.name,
                    package_path = encounter_definition.path,
                    player_id = player.id,
                })
                player_session:complete_turn()
                return
            end
            local encounter_valid, encounter_problem =
                PanelEncounters.validate_encounter_data(encounter_data, encounter_definition.path)
            if not encounter_valid then
                log:error_data("Blocked invalid Liberation battle payload", {
                    base_area_id = self.base_area_id,
                    instance_area_id = self.area_id,
                    encounter_name = encounter_definition.name,
                    problem = encounter_problem,
                })
                player_session:complete_turn()
                return
            end
            log:info_data("Dispatching liberation encounter to client", {
                base_area_id = self.base_area_id,
                instance_area_id = self.area_id,
                encounter_name = encounter_definition.name,
                package_path = encounter_definition.path,
                enemy_count = type(encounter_data.enemies) == "table" and #encounter_data.enemies or 0,
                has_positions = type(encounter_data.positions) == "table",
                has_player_positions = type(encounter_data.player_positions) == "table",
                terrain = encounter_data.terrain,
                player_id = player.id,
            })
            if not player_session:is_active() then return end
            local results = Async.await(player_session:initiate_encounter(encounter_definition.path, encounter_data))
            if not player_session:is_active() then return end
            -- Synchronize before branching: survivors retain their health on
            -- both wins and losses whenever the battle engine reports them.
            local enemy_health_synced = false
            if enemy then
                enemy_health_synced = EnemyHelpers.sync_health(enemy, results, encounter_data)
            end
            log:info_data("Panel encounter results", {
                base_area_id = self.base_area_id,
                instance_area_id = self.area_id,
                player_id = player.id,
                panel_type = panel.type,
                success = results.success,
                turns = results.turns,
                ran = tostring(results.ran),
                reason = tostring(results.reason),
                escape = tostring(results.escape),
                fled = tostring(results.fled),
                health = results.health,
                enemy_count = #(results.enemies or results.Enemies or {}),
                enemy_health_synced = enemy_health_synced,
                retained_enemy_health = enemy and enemy.health,
            })
            if not results.success then
                player_session:complete_turn()
                return
            end

            -- The 3x3 one-turn pattern is only earned by an actual one-turn
            -- victory. For multi-turn wins, the original single-panel shape
            -- remains in place.
            if results.success
                and tonumber(results.reason) == 1
                and tonumber(results.turns) == 1
                and not results.ran then
                log:debug_data("liberate_panel: set_shape enter", {
                    base_area_id = self.base_area_id,
                    instance_area_id = self.area_id,
                    player_id = player.id,
                })
                local ok_set, err_set = pcall(selection.set_shape, selection, DARK_HOLE_SHAPE, 0, -2)
                if not ok_set then
                    log:error_data("liberate_panel: set_shape failed", {
                        base_area_id = self.base_area_id,
                        instance_area_id = self.area_id,
                        player_id = player.id,
                        error = tostring(err_set),
                    })
                else
                    log:debug_data("liberate_panel: set_shape OK", {
                        base_area_id = self.base_area_id,
                        instance_area_id = self.area_id,
                        player_id = player.id,
                    })
                end
            end
            if enemy then
                log:debug_data("Preparing enemy destroy", {
                    base_area_id = self.base_area_id,
                    instance_area_id = self.area_id,
                    player_id = player.id,
                    enemy_name = enemy.battle_name,
                    enemy_id = tostring(enemy.id),
                    enemy_x = enemy.x,
                    enemy_y = enemy.y,
                })
                Async.await(Enemy.destroy(self, enemy))
                if self.disposed then return end
                log:debug_data("Enemy destroy complete", {
                    base_area_id = self.base_area_id,
                    instance_area_id = self.area_id,
                    player_id = player.id,
                })
            end
            log:debug_data("liberate_panel: get_panels enter", {
                base_area_id = self.base_area_id,
                instance_area_id = self.area_id,
                player_id = player.id,
            })
            local panels = {}
            local ok_gp, err_gp = pcall(function()
                panels = player_session.selection:get_panels()
            end)
            if not ok_gp then
                log:error_data("liberate_panel: get_panels failed", {
                    base_area_id = self.base_area_id,
                    instance_area_id = self.area_id,
                    player_id = player.id,
                    error = tostring(err_gp),
                })
                panels = {}
            end
            local panel_summary = {}
            for _, p in ipairs(panels) do
                if p then
                    panel_summary[#panel_summary + 1] = string.format("%s@(%s,%s,%s)",
                        tostring(p.type), tostring(p.x), tostring(p.y), tostring(p.z))
                end
            end
            log:info_data("Liberating panels post-battle", {
                base_area_id = self.base_area_id,
                instance_area_id = self.area_id,
                player_id = player.id,
                panel_count = #panels,
                panels = panel_summary,
            })
            if #panels > 0 then
                Async.await(player_session:liberate_and_loot_panels(panels, results, false, false))
                log:info_data("liberate_and_loot_panels returned", {
                    base_area_id = self.base_area_id,
                    instance_area_id = self.area_id,
                    player_id = player.id,
                })
            else
                log:warn_data("No panels after battle; skipping liberation", {
                    base_area_id = self.base_area_id,
                    instance_area_id = self.area_id,
                    player_id = player.id,
                })
            end
            if self.disposed then return end
            if enemy and enemy.is_boss then
                local mission_complete = self:handle_boss_defeated(enemy)
                if not mission_complete then
                    player_session:complete_turn()
                end
            else
                player_session:complete_turn()
            end
        end
    end)
    if self.commander_id then
        self.versus_actions=(self.versus_actions or 0)+1
        Async.promisify(co).and_then(function()
            self.versus_actions=math.max(0,(self.versus_actions or 1)-1)
        end)
    else
        Async.promisify(co)
    end
end

local function take_enemy_turn(self)
    self.updating = true
    local hold_time = .15
    local slide_time = .5

    local co = coroutine.create(function()
        local down_count = 0
        for _, player_session in pairs(self.player_sessions) do
            if player_session.health == 0 then
                down_count = down_count + 1
            end
        end

        log:info_data("Enemy turn start", {
            base_area_id = self.base_area_id,
            instance_area_id = self.area_id,
            area_name = self.area_name,
            phase = self.phase,
            enemy_count = #self.enemies,
            dark_hole_count = #self.dark_holes,
            player_count = #self.players,
            down_players = down_count,
            order_points = self.order_points,
        })

        if down_count == #self.players then
            FreeCamera.finish(self)
            if self.commander_id then
                self:set_versus_result("commander")
                self.updating=false
                return
            end
            log:info_data("All players down, retreating", {
                base_area_id = self.base_area_id,
                instance_area_id = self.area_id,
                phase = self.phase,
            })
            for _, player in ipairs(self.players) do
                player:message_with_mug("We're all down?\nRetreat! Retreat!").and_then(function()
                    local bossPointFound = false
                    local point = nil
                    for p = 1, #self.points_of_interest, 1 do
                        point = self.points_of_interest[p]
                        if point.custom_properties[Constants.CustomProperties.isBoss] == "true" then
                            bossPointFound = true
                            break
                        end
                    end
                    if bossPointFound then
                        Net.slide_player_camera(player.id, point.x + .5, point.y + .5, point.z, slide_time)
                        Async.sleep(slide_time).and_then(function()
                            player:message_with_mug("Is this the power of Nebula...?").and_then(function()
                                boot_player(player, false, self.area_name)
                                Net.unlock_player_camera(player.id)
                                PlayerControl.release_capture(player.id, "liberation:turn")
                            end)
                        end)
                    end
                end)
            end
            self.updating = false
            if self.needs_disposal then
                self:clean_up()
            end
            return
        end

        if not Phase.wait(self,Phase.darkloid) then
            self.updating=false
            if self.needs_disposal then self:clean_up() end
            return
        end
        if self.commander_id then commander_api().close_free_camera(self) end
        FreeCamera.close_all(self)

        local function heal_enemy(enemy)
            local heal_percent=tonumber(enemy.heal_percent_per_turn)
            if heal_percent==nil then heal_percent=enemy.is_boss and 10 or 0 end
            local amount=math.max(0,enemy.max_health*heal_percent/100+(tonumber(enemy.heal_flat_per_turn) or 0))
            if amount>0 and enemy.health<enemy.max_health then Async.await(EnemyHelpers.heal(enemy,amount)) end
        end
        local command
        if self.commander_id then
            command=commander_api()
            -- Controlled enemies receive their authored heal once, before
            -- their human activation, and never take a second AI turn.
            for _,enemy in ipairs(self.enemies) do
                if command.controlled(self,enemy) then heal_enemy(enemy) end
            end
            local ok,result=pcall(command.run,self)
            if not ok then
                log:error_data("Commander phase failed",{area_id=self.area_id,error=tostring(result)})
                self:set_versus_result("aborted")
            elseif not result and not self.versus_result then
                self:set_versus_result("aborted")
            end
            if not self.versus_result then
                local alive=0
                for _,session in pairs(self.player_sessions) do if session.health>0 then alive=alive+1 end end
                if alive==0 then self:set_versus_result("commander") end
            end
            if self.versus_result then self.updating=false;return end
        end
        local active_player_positions = self.base_area_id == "DEBUGLIB"
            and get_active_mission_player_positions(self) or nil
        for _, enemy in ipairs(self.enemies) do
            -- Only streamed DEBUGLIB testing Progs skip faraway turns.
            -- Original mission enemies retain their authored behavior.
            if #self.players == 0 or self.versus_result then break end
            local should_take_turn = (not command or not command.controlled(self,enemy)) and
                (not enemy.debuglib_catalog_test or distance_to_player_positions(active_player_positions, enemy)
                    <= DEBUGLIB_CATALOG_TURN_RADIUS)
            if should_take_turn then
            for _, player in ipairs(self.players) do
                Net.slide_player_camera(player.id, enemy.x + .5, enemy.y + .5, enemy.z, slide_time)
            end
            Async.await(Async.sleep(slide_time))
            heal_enemy(enemy)
            log:debug_data("Enemy taking turn", {
                base_area_id = self.base_area_id,
                instance_area_id = self.area_id,
                enemy_name = enemy and enemy.battle_name,
                enemy_health = enemy and enemy.health,
                enemy_x = enemy and enemy.x,
                enemy_y = enemy and enemy.y,
                enemy_z = enemy.z,
                is_boss = enemy.is_boss,
            })
            Async.await(enemy:take_turn())
            Async.await(Async.sleep(hold_time))
            end
        end

        if self.commander_id then
            if self.versus_result then self.updating=false;return end
            local alive=0
            for _,session in pairs(self.player_sessions) do if session.health>0 then alive=alive+1 end end
            if alive==0 then
                self:set_versus_result("commander")
                self.updating=false
                return
            end
        end
        for _, dark_hole in ipairs(self.dark_holes) do
            if self.versus_result then break end
            -- DEBUGLIB catalog viruses are managed by proximity streaming.
            -- Without this guard the ordinary Dark Hole respawn pass would
            -- immediately recreate every deferred test enemy after a turn.
            if not dark_hole.catalog_lazy_spawn and not Enemy.is_alive(dark_hole.enemy) then
                local direction = DarkHoleSpawns.direction(
                    (dark_hole.custom_properties or {})[Constants.CustomProperties.Direction])
                local neighbors = DarkHoleSpawns.candidates(dark_hole, direction,
                    function(x, y, z) return EnemyHelpers.can_move_to(self, x, y, z) end)
                if #neighbors > 0 then
                    local destination = neighbors[math.random(#neighbors)]
                    for _, player in ipairs(self.players) do
                        Net.slide_player_camera(player.id, dark_hole.x + .5, dark_hole.y + .5, dark_hole.z, slide_time)
                    end
                    Async.await(Async.sleep(slide_time))
                    if self.disposed then self.updating = false; return end
                    if not EnemyHelpers.can_move_to(self, destination.x, destination.y, destination.z) then
                        destination = DarkHoleSpawns.candidates(dark_hole, direction,
                            function(x, y, z) return EnemyHelpers.can_move_to(self, x, y, z) end)[1]
                    end
                    local name = (dark_hole.enemy_config and dark_hole.enemy_config.template_name)
                        or (dark_hole.custom_properties or {})[Constants.CustomProperties.Spawns]
                    if not EnemyTemplates.has(name) then
                        spawn_log:warn_data("Dark Hole respawn skipped: missing/unknown OW template", {
                            area_id = self.area_id, source_object_id = dark_hole.visual_object_id,
                            panel_type = dark_hole.source_type, spawns = tostring(name),
                            encounter_mode = dark_hole.enemy_config and dark_hole.enemy_config.encounter_mode,
                            x = dark_hole.x, y = dark_hole.y,
                            remediation = "Set Spawns to a registered overworld enemy template; encounters and pools select battles only",
                        })
                    elseif destination then
                        spawn_log:info_data("Dark Hole respawn requested", {
                            area_id = self.area_id, source_object_id = dark_hole.visual_object_id,
                            template_name = name, destination_x = destination.x, destination_y = destination.y,
                        })
                        local enemy = Enemy.from(self, dark_hole, direction, name, {
                            scale = dark_hole.scale,
                            source_panel_type = dark_hole.source_type or dark_hole.type,
                        })
                        if enemy then
                            dark_hole.enemy = enemy
                            apply_panel_enemy_config(dark_hole, enemy)
                            assign_dark_hole_bot_encounter(dark_hole, enemy)
                            apply_dark_hole_minion_health_to_bot(dark_hole, enemy)
                            self.enemies[#self.enemies+1] = enemy
                            Darkloid.enemy(self,enemy,false)
                            Async.await(Async.sleep(.5))
                            local moved = false
                            if not self.disposed and EnemyHelpers.can_move_to(self, destination.x, destination.y, destination.z, enemy) then
                                moved = Async.await(EnemyHelpers.move(self, enemy, destination.x, destination.y, destination.z))
                            end
                            if self.disposed then self.updating = false; return end
                            if moved == false or enemy.x ~= destination.x or enemy.y ~= destination.y
                                or enemy.z ~= destination.z then
                                spawn_log:warn_data("Dark Hole respawn transfer failed; clearing failed spawn for retry", {
                                    area_id = self.area_id, source_object_id = dark_hole.visual_object_id,
                                    template_name = name, enemy_id = enemy.id,
                                })
                                -- This is an aborted spawn, not a battle defeat.
                                -- Do not play a death cutscene or release player
                                -- camera/input ownership during the enemy phase.
                                local removed = not Enemy.is_alive(enemy)
                                if not removed then
                                    local ok, result = pcall(Net.remove_bot, enemy.id, false)
                                    removed = ok and result ~= false
                                end
                                if removed then
                                    HPIndicators.remove_enemy(self, enemy)
                                    for i = #self.enemies, 1, -1 do
                                        if self.enemies[i] == enemy then
                                            if self.combat then self.combat:remove(enemy) end
                                            table.remove(self.enemies, i)
                                            break
                                        end
                                    end
                                    dark_hole.enemy = nil
                                else
                                    spawn_log:error_data("Failed to remove aborted Dark Hole spawn", {
                                        area_id = self.area_id, source_object_id = dark_hole.visual_object_id,
                                        enemy_id = enemy.id,
                                    })
                                end
                            else
                                Async.await(Async.sleep(.5))
                                spawn_log:info_data("Dark Hole respawn completed", {
                                    area_id = self.area_id, source_object_id = dark_hole.visual_object_id,
                                    template_name = name, enemy_id = enemy.id,
                                })
                            end
                        end
                    end
                end
            end
        end

        if self.versus_result then self.updating=false;return end
        local surviving=false
        for _,s in pairs(self.player_sessions) do
            if s.health>0 then surviving=true;break end
        end
        if surviving and not Phase.wait(self,Phase.liberation) then
            self.updating=false
            if self.needs_disposal then self:clean_up() end
            return
        end
        if command then command.return_to_boss(self) end
        for _, player in pairs(self.players) do
            Net.slide_player_camera(player.id, player.x, player.y, player.z, slide_time)
            Net.unlock_player_camera(player.id)
        end
        Async.await(Async.sleep(slide_time))

        for _, player_session in pairs(self.player_sessions) do
            player_session:give_turn()
        end

        self.emote_timer = 0
        self.phase = self.phase + 1
        self.updating = false

        log:info_data("Enemy turn end", {
            base_area_id = self.base_area_id,
            instance_area_id = self.area_id,
            phase_completed = self.phase - 1,
            next_phase = self.phase,
            enemy_count = #self.enemies,
            dark_hole_count = #self.dark_holes,
        })

        if self.needs_disposal then
            self:clean_up()
        end
    end)
    Async.promisify(co)
end


local Mission = {}

function Mission:new(base_area_id, new_area_id, players, max_order_points, shared_instance, commander_player, versus_settings)
    -- Liberation Tileset is configured on the Tiled "Liberation Config"
    -- object, not in the map/area custom properties.
    local liberation_tileset_path
    local combat_settings
    local configured_max_order_points
    local configured_encounter_music
    local config_object_found = false
    local object_ids = Net.list_objects(base_area_id) or {}

    for _, object_id in ipairs(object_ids) do
        local object = Net.get_object_by_id(base_area_id, object_id)
        if object and object.type == "Liberation Config" then
            config_object_found = true
            local properties = object.custom_properties or {}
            combat_settings=properties
            local object_max_order_points = tonumber(properties[Constants.CustomProperties.MaxOrderPoints])
            if object_max_order_points then
                configured_max_order_points = object_max_order_points
            end
            local configured_path = properties[Constants.CustomProperties.LiberationTileset]
            local music_object_id = properties[Constants.CustomProperties.EncounterMusic]
            if music_object_id ~= nil and tostring(music_object_id) ~= "" then
                local music_object = Net.get_object_by_id(base_area_id, tonumber(music_object_id) or music_object_id)
                if music_object and music_object.type == "Music Definition" then
                    local music_properties = music_object.custom_properties or {}
                    configured_encounter_music = {
                        path = type(music_properties[Constants.CustomProperties.MusicPath]) == "string"
                            and music_properties[Constants.CustomProperties.MusicPath] or "",
                        loop_start = tonumber(music_properties[Constants.CustomProperties.MusicLoopStart]) or 0,
                        loop_end = tonumber(music_properties[Constants.CustomProperties.MusicLoopEnd]) or 0,
                    }
                else
                    log:warn_data("Liberation Config Encounter Music reference is not a Music Definition", {
                        base_area_id = base_area_id,
                        object_id = music_object_id,
                        resolved_type = music_object and music_object.type,
                    })
                end
            end
            if type(configured_path) == "string" and configured_path ~= "" then
                liberation_tileset_path = configured_path
            end
        end
    end

    if type(liberation_tileset_path) ~= "string" or liberation_tileset_path == "" then
        log:error_data("Cannot create liberation mission: Liberation Tileset missing from Liberation Config", {
            base_area_id = tostring(base_area_id),
            base_area_name = tostring(Net.get_area_name(base_area_id)),
            config_object_found = config_object_found,
            property_name = Constants.CustomProperties.LiberationTileset,
        })
        error(
            "Liberation mission area '" .. tostring(base_area_id) ..
            "' has no valid Liberation Tileset property on its Liberation Config object."
        )
    end

    local tileset_lookup_ok, liberation_tileset = pcall(function()
        return Net.get_tileset(base_area_id, liberation_tileset_path)
    end)

    if not tileset_lookup_ok then
        log:error_data("Cannot create liberation mission: tileset lookup raised an error", {
            base_area_id = tostring(base_area_id),
            base_area_name = tostring(Net.get_area_name(base_area_id)),
            tileset_path = liberation_tileset_path,
            error = tostring(liberation_tileset),
        })
        error("Failed to look up Liberation Tileset '" .. liberation_tileset_path ..
            "' for area '" .. tostring(base_area_id) .. "': " .. tostring(liberation_tileset))
    end

    if type(liberation_tileset) ~= "table" or liberation_tileset.first_gid == nil then
        log:error_data("Cannot create liberation mission: tileset lookup returned no first_gid", {
            base_area_id = tostring(base_area_id),
            base_area_name = tostring(Net.get_area_name(base_area_id)),
            tileset_path = liberation_tileset_path,
            result_type = type(liberation_tileset),
        })
        error("Liberation Tileset '" .. liberation_tileset_path ..
            "' was not found or has no first_gid in area '" .. tostring(base_area_id) .. "'.")
    end

    local FIRST_PANEL_GID = liberation_tileset.first_gid
    local TOTAL_PANEL_GIDS = 1
    local solo_target = tonumber(Net.get_area_custom_property(base_area_id, Constants.CustomProperties.TargetPhaseCount)) or 13
    local desired_players = tonumber(Net.get_area_custom_property(base_area_id, Constants.CustomProperties.TargetPlayerCount)) or 3
    local minimum_phases = tonumber(Net.get_area_custom_property(base_area_id, Constants.CustomProperties.MinimumTargetPhaseCount)) or 1
    local player_difference = #players - desired_players
    -- The Liberation Config object is the source of truth when Max Order Points
    -- is set. The caller-provided value and shared default are fallbacks for
    -- older maps/config objects that do not contain the property.
    local MAX_ORDER_POINTS = math.max(1, math.floor(
        configured_max_order_points
        or tonumber(max_order_points)
        or Constants.Defaults.MaxOrderPoints
        or 9
    ))
    local mission = {
        area_id = new_area_id,
        shared_instance = shared_instance,
        base_area_id = base_area_id,
        area_name = Net.get_area_name(base_area_id),
        encounter_music = configured_encounter_music,
        emote_timer = 0,
        target_phase = math.max(minimum_phases, math.ceil(solo_target / math.max(1, player_difference))),
        phase = 1,
        ready_count = 0,
        order_points = 3,
        MAX_ORDER_POINTS = MAX_ORDER_POINTS,
        points_gauges = {},
        points_of_interest = {},
        players = players, -- liberators only (readiness, combat and gauges)
        commander_player = commander_player,
        commander_id = commander_player and commander_player.id,
        versus_settings = versus_settings or {},
        player_sessions = {},
        -- Mission startup is deferred until every requested player transfer
        -- has completed and the player_transfer events confirm the new area.
        pending_transfer_players = {},
        begin_started = false,
        boss = nil,
        bosses = {},
        boss_definitions = {},
        enemies = {},
        -- DEBUGLIB labeled test viruses are loaded on demand. This avoids
        -- spawning 394 bots plus thousands of private HP-digit bots at once.
        catalog_spawn_entries = {},
        catalog_refresh_timer = 0,
        panels = {},
        dark_holes = {},
        indestructible_panels = {},
        panel_gates = {},
        FIRST_PANEL_GID = FIRST_PANEL_GID,
        BASIC_PANEL_GID_LIST = {},
        ITEM_PANEL_GID_LIST = {},
        DARK_HOLE_GID_LIST = {},
        INDESTRUCTIBLE_PANEL_GID_LIST = {},
        BONUS_PANEL_GID_LIST = {},
        TRAP_PANEL_GID_LIST = {},
        PANEL_GATE_GID_LIST = {},
        LAST_PANEL_GID = FIRST_PANEL_GID + TOTAL_PANEL_GIDS - 1,
        updating = false,
        needs_disposal = false,
        disposal_promise = nil,
        honor_hp_mem = tostring(Net.get_area_custom_property(base_area_id, Constants.CustomProperties.HonorHPMem)):lower() == "true"
            or tostring(Net.get_area_custom_property(base_area_id, Constants.CustomProperties.HonorHPMem)) == "1"
    }
    for i = 1, Net.get_layer_count(base_area_id), 1 do
        mission.panels[i] = {}
        for j = 1, Net.get_height(base_area_id), 1 do
            mission.panels[i][j] = {}
        end
    end
    Darkloid.init(mission,combat_settings)
    if mission.darkloid then
        local ownership=require("scripts/ezlibs-custom/nebulous-liberations/liberations/ability_ownership")
        mission.darkloid.equipped=ownership.get_darkloid(mission.commander_id).id
    end
    setmetatable(mission, self)
    self.__index = self

    -- Structured diagnostics: these should appear in the same shared logger output
    -- as the rest of the liberation logs, unlike a bare print() call.
    log:info_data("Collision tileset diagnostic: before clone", {
        base_area_id = tostring(base_area_id),
        mission_area_id = tostring(new_area_id),
        diagnostic = "collision_tileset_preload_v2",
    })

    local clone_ok, clone_error = pcall(function()
        Net.clone_area(base_area_id, new_area_id)
    end)
    if not clone_ok then
        log:error_data("Collision tileset diagnostic: clone failed", {
            base_area_id = tostring(base_area_id),
            mission_area_id = tostring(new_area_id),
            error = tostring(clone_error),
        })
        error(clone_error)
    end
    log:info_data("Collision tileset diagnostic: clone complete", {
        base_area_id = tostring(base_area_id),
        mission_area_id = tostring(new_area_id),
    })

    local preload_ok, assets_ok, templates_found, failed_count = pcall(
        Preloader.update, new_area_id, EnemyTemplates)
    if not preload_ok then
        log:error_data("Liberation mission asset preflight crashed", {
            mission_area_id = tostring(new_area_id),
            error = tostring(assets_ok),
        })
        error(assets_ok)
    end
    if not assets_ok then
        -- Preloader.update returns false for missing assets or absent
        -- animation states. A successful pcall alone does not mean the
        -- requested sprites were actually provided to the cloned area.
        print("[NL_ASSET][MISSION_PREFLIGHT_INCOMPLETE]", "area",
            tostring(new_area_id), "templates", tostring(templates_found),
            "failures", tostring(failed_count))
        log:error_data("Liberation mission asset preflight incomplete", {
            mission_area_id = tostring(new_area_id),
            registered_templates = templates_found,
            failed_requests = failed_count,
            action = "Check NL_ASSET diagnostics; missing attack art may not render",
        })
    else
        print("[NL_ASSET][MISSION_PREFLIGHT_OK]", "area", tostring(new_area_id),
            "templates", tostring(templates_found))
    end
    log:info_data("Collision tileset diagnostic: preload complete", {
        mission_area_id = tostring(new_area_id),
        collision_tileset_path = "/server/assets/ezlibs-custom/nebulous-liberations/tiles/Liberation Collision.tsx",
        assets_ok = assets_ok == true,
    })

    -- Cloned mission areas do not go through ezencounters' base-area package
    -- provisioning. Supply registered battle ZIPs now, before transferring
    -- players into this instance. The launch path still provisions any
    -- per-panel override that was not in the base encounter table.
    local package_ok, package_count, package_failures =
        PanelEncounters.provide_mission_encounter_assets(base_area_id, new_area_id)
    if not package_ok then
        log:warn_data("Liberation mission encounter asset preflight reported failures", {
            base_area_id = base_area_id,
            mission_area_id = new_area_id,
            distinct_packages = package_count,
            failed_packages = package_failures,
        })
    end

    -- Diagnostic only: verify the new collision tileset can be retrieved from
    -- the cloned/provisioned mission area. Keep the old panel GID lookup below
    -- unchanged until this result is confirmed in a live server session.
    local collision_tileset_path = "/server/assets/ezlibs-custom/nebulous-liberations/tiles/Liberation Collision.tsx"
    local collision_tileset_ok, collision_tileset = pcall(function()
        return Net.get_tileset(mission.area_id, collision_tileset_path)
    end)
    if collision_tileset_ok and type(collision_tileset) == "table" and collision_tileset.first_gid ~= nil then
        log:info_data("Collision tileset lookup OK", {
            area_id = tostring(mission.area_id),
            path = collision_tileset_path,
            first_gid = tostring(collision_tileset.first_gid),
        })
    else
        log:error_data("Collision tileset lookup FAILED", {
            area_id = tostring(mission.area_id),
            path = collision_tileset_path,
            lookup_succeeded = collision_tileset_ok,
            result_type = type(collision_tileset),
            result = tostring(collision_tileset),
            error = collision_tileset_ok and nil or tostring(collision_tileset),
        })
    end

    -- Build default-policy lookup once while the cloned area's authored
    -- objects are intact. Subsequent per-panel configuration resolves can
    -- reuse it instead of rescanning every object hundreds of times.
    EnemyConfig.prepare_area(mission.area_id)

    -- Resolve the collision panel GID once, not once per authored panel.
    -- Preserve the previous base-area fallback if the cloned lookup failed.
    local collision_panel_gid = collision_tileset_ok
        and type(collision_tileset) == "table" and collision_tileset.first_gid
    if not collision_panel_gid then
        local base_collision_tileset = Net.get_tileset(base_area_id, collision_tileset_path)
        collision_panel_gid = base_collision_tileset.first_gid
    end

    -- Enemy spawns are deferred until every panel has been registered in
    -- mission.panels. Dark Hole spawn offsets can point at panels whose Tiled
    -- objects appear later in Net.list_objects(), so spawning during this
    -- indexing pass makes the result depend on object iteration order.
    local pending_enemy_spawns = {}
    local reserved_player_spawns = {}
    local object_ids = Net.list_objects(mission.area_id)
    for _, object_id in ipairs(object_ids) do
        local object = Net.get_object_by_id(mission.area_id, object_id)
        if (object.type == "Spawn Point" or object.class == "Spawn Point")
            and type(object.x) == "number" and type(object.y) == "number" and type(object.z) == "number" then
            reserved_player_spawns[DarkHoleSpawns.tile_key(object.x, object.y, object.z)] = true
        end
        if object.type == "Point of Interest" then
            mission.points_of_interest[#mission.points_of_interest + 1] = object
            Net.remove_object(mission.area_id, object_id)
        elseif is_panel(mission, object) then
            local object_type = object.type
            -- Explicit Tiled panel classes take precedence over visual GIDs.
            -- This is important when Item Panels and other panel classes use
            -- artwork whose GID has not been registered (or is shared).
            -- Tile-based/legacy objects still resolve through PanelRegistry.
            local is_buffed_virus = object_type == Constants.PanelTypes.DarkHoleBuffedVirus
            local properties = object.custom_properties or {}
            local requested_panel_scale = tonumber(properties[Constants.CustomProperties.Scale])
            if requested_panel_scale and (requested_panel_scale <= 0
                or requested_panel_scale ~= requested_panel_scale
                or requested_panel_scale == math.huge) then
                log:warn_data("Ignoring invalid panel scale", {
                    object_id = object.id,
                    requested_scale = tostring(properties[Constants.CustomProperties.Scale]),
                })
                requested_panel_scale = nil
            end
            local panel_type = resolve_panel_type(object)
            local new_panel = {
                name = "", type = panel_type, source_type = object_type,
                catalog_lazy_spawn = is_debuglib_catalog_test(mission, object, object_type),
                scale = requested_panel_scale or (is_buffed_virus and 1 or nil),
                enemy_config = EnemyConfig.resolve(mission.area_id, object,
                    Constants.CustomProperties.MinionHealthOverride,
                    is_buffed_virus and "Buffed Virus" or "Dark Hole"),
                visible = true,
                x = object.x, y = object.y, z = object.z, width = object.width, height = object.height,
                data = { type = "tile", gid = collision_panel_gid },
                custom_properties = object.custom_properties,
                visual_object_id = object.id,
                visual_gid = object.data.gid
            }

            if object_type == "Boss Dark Panel" then
                new_panel.enemy_config = EnemyConfig.resolve(mission.area_id, object,
                    Constants.CustomProperties.BossHealthOverride, "Boss")
            end
            if new_panel.enemy_config.ow_scale then new_panel.scale = new_panel.enemy_config.ow_scale end

            if panel_type == Constants.PanelTypes.ItemPanel then
                if not includes(mission.ITEM_PANEL_GID_LIST, object.data.gid) then
                    table.insert(mission.ITEM_PANEL_GID_LIST, object.data.gid)
                    TOTAL_PANEL_GIDS = TOTAL_PANEL_GIDS + 1
                end
                if object.custom_properties[Constants.CustomProperties.SpecificLoot] then
                    local check_loot = tostring(object.custom_properties[Constants.CustomProperties.SpecificLoot])
                        :upper()
                        :gsub("[%s%-]+", "_")
                    for i = 1, #Loot.FULL_POOL do
                        if Loot.FULL_POOL[i].animation == check_loot then
                            new_panel.loot = Loot.FULL_POOL[i]
                            break
                        end
                    end
                    if not new_panel.loot then
                        log:warn_data("Unknown Specific Loot value on Item Panel", {
                            base_area_id = self.base_area_id,
                            instance_area_id = self.area_id,
                            specific_loot = object.custom_properties[Constants.CustomProperties.SpecificLoot],
                            panel_x = object.x,
                            panel_y = object.y,
                        })
                    end
                else
                    new_panel.loot = Loot.DEFAULT_POOL[math.random(#Loot.DEFAULT_POOL)]
                end
            elseif panel_type == Constants.PanelTypes.DarkHole then
                if not includes(mission.DARK_HOLE_GID_LIST, object.data.gid) then
                    table.insert(mission.DARK_HOLE_GID_LIST, object.data.gid)
                    TOTAL_PANEL_GIDS = TOTAL_PANEL_GIDS + 1
                end
                table.insert(mission.dark_holes, new_panel)
            elseif panel_type == Constants.PanelTypes.IndestructiblePanel then
                if not includes(mission.INDESTRUCTIBLE_PANEL_GID_LIST, object.data.gid) then
                    table.insert(mission.INDESTRUCTIBLE_PANEL_GID_LIST, object.data.gid)
                    TOTAL_PANEL_GIDS = TOTAL_PANEL_GIDS + 1
                end
                mission.indestructible_panels[#mission.indestructible_panels+1] = new_panel
            elseif panel_type == Constants.PanelTypes.DarkPanel then
                if mission.darkloid and not mission.dark_panel_style and object_type~="Boss Dark Panel"
                    and PanelRegistry.is_type(object.data.gid,Constants.PanelTypes.DarkPanel) then
                    mission.dark_panel_style={gid=object.data.gid,width=object.width,height=object.height,
                        dx=object.x-math.floor(object.x),dy=object.y-math.floor(object.y)}
                end
                if not includes(mission.BASIC_PANEL_GID_LIST, object.data.gid) then
                    table.insert(mission.BASIC_PANEL_GID_LIST, object.data.gid)
                    TOTAL_PANEL_GIDS = TOTAL_PANEL_GIDS + 1
                end
            elseif panel_type == Constants.PanelTypes.BonusPanel then
                if not includes(mission.BONUS_PANEL_GID_LIST, object.data.gid) then
                    table.insert(mission.BONUS_PANEL_GID_LIST, object.data.gid)
                    TOTAL_PANEL_GIDS = TOTAL_PANEL_GIDS + 1
                end
            elseif panel_type == Constants.PanelTypes.TrapPanel then
                if not includes(mission.TRAP_PANEL_GID_LIST, object.data.gid) then
                    table.insert(mission.TRAP_PANEL_GID_LIST, object.data.gid)
                    TOTAL_PANEL_GIDS = TOTAL_PANEL_GIDS + 1
                end
            elseif panel_type == Constants.PanelTypes.PanelGate then
                if not includes(mission.PANEL_GATE_GID_LIST, object.data.gid) then
                    table.insert(mission.PANEL_GATE_GID_LIST, object.data.gid)
                    TOTAL_PANEL_GIDS = TOTAL_PANEL_GIDS + 1
                end
                mission.panel_gates[#mission.panel_gates+1] = new_panel
            end

            new_panel.id = Net.create_object(mission.area_id, new_panel)
            local x = math.floor(object.x) + 1
            local y = math.floor(object.y) + 1
            local z = math.floor(object.z) + 1
            mission.panels[z][y][x] = new_panel

            local configured_boss_name = object.custom_properties
                and object.custom_properties[Constants.CustomProperties.Boss]
            -- New Boss Dark Panels declare their enemy on the referenced Bot Config.
            -- Keep the old inline Boss field readable for legacy maps.
            if object_type == "Boss Dark Panel" and not configured_boss_name then
                configured_boss_name = new_panel.enemy_config and new_panel.enemy_config.template_name
            end
            if configured_boss_name and configured_boss_name ~= "" then
                local properties = object.custom_properties or {}
                local object_id_string = tostring(object.id)
                local configured_boss_id = normalized_reference(properties[Constants.CustomProperties.BossID])
                local definition = {
                    object_id = object.id,
                    boss_id = configured_boss_id or object_id_string,
                    group_id = configured_boss_id or object_id_string,
                    enemy_name = tostring(configured_boss_name),
                    direction = properties[Constants.CustomProperties.Direction] or "Down",
                    spawn_mode = properties[Constants.CustomProperties.SpawnMode] or "Immediate",
                    trigger_boss_object_id = normalized_reference(properties[Constants.CustomProperties.TriggerBoss]),
                    x = object.x, y = object.y, z = object.z,
                    offset_x = tonumber(properties[Constants.CustomProperties.SpawnOffsetX]) or 0,
                    offset_y = tonumber(properties[Constants.CustomProperties.SpawnOffsetY]) or 0,
                    offset_z = tonumber(properties[Constants.CustomProperties.SpawnOffsetZ]) or 0,
                    auto_face_player = properties[Constants.CustomProperties.AutoFacePlayer] == true
                        or properties[Constants.CustomProperties.AutoFacePlayer] == "true",
                    max_health_override = (new_panel.enemy_config and new_panel.enemy_config.max_hp)
                        or tonumber(properties[Constants.CustomProperties.BossHealthOverride]) or 0,
                    scale = new_panel.scale,
                    enemy_config = EnemyConfig.resolve(mission.area_id, object,
                        Constants.CustomProperties.BossHealthOverride, "Boss"),
                    spawn_enabled = not (properties[Constants.CustomProperties.SpawnEnabled] == false
                        or properties[Constants.CustomProperties.SpawnEnabled] == "false"),
                    display_name = tostring(properties[Constants.CustomProperties.BossDisplayName] or ""),
                    panel = new_panel,
                    spawned = false,
                    defeated = false,
                }
                mission.boss_definitions[#mission.boss_definitions + 1] = definition
            end
            if panel_type == Constants.PanelTypes.DarkHole then
                local template_name = new_panel.enemy_config and new_panel.enemy_config.template_name
                    or object.custom_properties[Constants.CustomProperties.Spawns]
                if not EnemyTemplates.has(template_name) then
                    spawn_log:warn_data("Panel overworld spawn unavailable", {
                        area_id = mission.area_id, source_object_id = object.id,
                        panel_type = object_type, template_name = tostring(template_name),
                        has_encounter_pool = new_panel.enemy_config and new_panel.enemy_config.encounter_pool ~= nil,
                        remediation = "Set Spawns to a registered overworld enemy template",
                    })
                else
                    local pending = {
                        source_object_id = object.id,
                        source_panel = new_panel,
                        name = template_name,
                        direction = DarkHoleSpawns.direction(properties[Constants.CustomProperties.Direction]),
                        position = { x = object.x, y = object.y, z = object.z },
                    }
                    if new_panel.catalog_lazy_spawn then
                        new_panel.catalog_spawn_entry = pending
                        mission.catalog_spawn_entries[#mission.catalog_spawn_entries + 1] = pending
                    else
                        pending_enemy_spawns[#pending_enemy_spawns + 1] = pending
                    end
                end
            end
        end
    end

    if mission.darkloid then
        -- Reuse ordinary artwork and collision from this map, never a boss or loot panel.
        local style=mission.dark_panel_style
        if not style and PanelRegistry.is_type(FIRST_PANEL_GID,Constants.PanelTypes.DarkPanel) then
            style={gid=FIRST_PANEL_GID,width=50/32,height=30/32,dx=0,dy=0}
        end
        if style then
            -- Inherit area defaults without copying loot or a panel-specific encounter.
            style.enemy_config=EnemyConfig.resolve(mission.area_id,{custom_properties={}},
                Constants.CustomProperties.MinionHealthOverride,"Dark Hole")
            style.collision=collision_panel_gid
            style.columns=Net.get_width(mission.area_id)
            mission.dark_panel_style=style
        end
    end

    -- Now that the complete panel grid is available, resolve each configured
    -- panel enemy spawn. This ensures every Dark Hole checks its actual adjacent
    -- destination panel, regardless of Tiled object ordering.
    spawn_log:info_data("Panel overworld spawn queue constructed", {
        area_id = mission.area_id, configured_count = #pending_enemy_spawns,
        deferred_catalog_count = #mission.catalog_spawn_entries,
        dark_hole_count = #mission.dark_holes,
    })
    local spawned_panel_enemy_count = 0
    if mission.commander_id then
        assert(#mission.boss_definitions==1,"Versus requires exactly one authored boss")
        local def=mission.boss_definitions[1]
        assert(def.spawn_enabled,"Versus requires an enabled boss")
        assert(mission:spawn_boss(def.boss_id,true),"Versus boss spawn is invalid")
    end
    -- Spawn modes are resolved only after all panel objects have been indexed,
    -- so On Dark Hole Cleared can correctly inspect its full group.
    for _, definition in ipairs(mission.boss_definitions) do
        if definition.spawn_mode == "Immediate" then
            mission:spawn_boss(definition.boss_id, false)
        elseif definition.spawn_mode == "On Dark Hole Cleared" then
            mission:spawn_boss(definition.boss_id, false)
        elseif definition.spawn_mode == "After Boss Defeated" then
            if not definition.trigger_boss_object_id then
                log:warn_data("Boss uses After Boss Defeated without Trigger Boss reference", {
                    boss_id = definition.boss_id,
                    object_id = definition.object_id,
                })
            end
        elseif definition.spawn_mode ~= "Manual" then
            log:warn_data("Unknown boss Spawn Mode; boss will remain dormant", {
                boss_id = definition.boss_id,
                spawn_mode = definition.spawn_mode,
            })
        end
    end

    local reserved_boss_spawns = {}
    for _, definition in ipairs(mission.bosses) do
        local enemy = definition.enemy
        if enemy then reserved_boss_spawns[DarkHoleSpawns.tile_key(enemy.x, enemy.y, enemy.z)] = true end
    end
    local function can_place_initial_enemy(x, y, z)
        local key = DarkHoleSpawns.tile_key(x, y, z)
        return not reserved_player_spawns[key] and not reserved_boss_spawns[key]
            and EnemyHelpers.can_spawn_on(mission, x, y, z)
    end
    local placements, ordered_spawns = DarkHoleSpawns.plan(pending_enemy_spawns, can_place_initial_enemy)
    for _, pending in ipairs(ordered_spawns) do
        local position = placements[pending]
        if position and can_place_initial_enemy(position.x, position.y, position.z) then
            if not position.preferred then
                spawn_log:warn_data("Dark Hole preferred spawn replaced by a free adjacent panel", {
                    area_id = mission.area_id, source_object_id = pending.source_object_id,
                    template_name = pending.name, preferred_direction = pending.direction,
                    selected_direction = position.direction,
                    x = position.x, y = position.y, z = position.z,
                })
            end
            local enemy = Enemy.from(mission, position, pending.direction, pending.name, {
                scale = pending.source_panel.scale,
                source_panel_type = pending.source_panel.source_type or pending.source_panel.type,
            })
            if enemy then
                -- The override belongs to this source Dark Hole, not to the
                -- enemy template. Different Dark Holes can therefore spawn
                -- the same bot type with different HP values.
                apply_panel_enemy_config(pending.source_panel, enemy)
                assign_dark_hole_bot_encounter(pending.source_panel, enemy)
                apply_dark_hole_minion_health_to_bot(pending.source_panel, enemy)
                pending.source_panel.enemy = enemy
                mission.enemies[#mission.enemies + 1] = enemy
                Darkloid.enemy(mission,enemy,false)
                spawned_panel_enemy_count = spawned_panel_enemy_count + 1
                spawn_log:info_data("Configured panel enemy spawned", {
                    base_area_id = mission.base_area_id,
                    instance_area_id = mission.area_id,
                    source_object_id = pending.source_object_id,
                    source_panel_type = pending.source_panel.source_type or pending.source_panel.type,
                    panel_behavior_type = pending.source_panel.type,
                    requested_bot_scale = pending.source_panel.scale,
                    enemy_name = pending.name,
                    direction = tostring(pending.direction),
                    x = position.x, y = position.y, z = position.z,
                })
            else
                spawn_log:warn_data("Configured panel enemy creation returned nil", {
                    base_area_id = mission.base_area_id,
                    instance_area_id = mission.area_id,
                    source_object_id = pending.source_object_id,
                    enemy_name = pending.name,
                    x = position.x, y = position.y, z = position.z,
                })
            end
        else
            spawn_log:warn_data("No valid unoccupied adjacent panel for initial Dark Hole spawn", {
                base_area_id = mission.base_area_id,
                instance_area_id = mission.area_id,
                enemy_name = pending.name,
                x = pending.position.x, y = pending.position.y, z = pending.position.z,
                preferred_direction = pending.direction,
                source_object_id = pending.source_object_id,
                source_panel_type = pending.source_panel.source_type or pending.source_panel.type,
                    panel_behavior_type = pending.source_panel.type,
                    requested_bot_scale = pending.source_panel.scale,
            })
        end
    end

    local expected_initial_count = #mission.dark_holes - #mission.catalog_spawn_entries
    if spawned_panel_enemy_count < expected_initial_count then
        SubsystemLogger.map_problems:warn_data("Initial Dark Hole spawn count incomplete", {
            base_area_id = mission.base_area_id, instance_area_id = mission.area_id,
            expected_count = expected_initial_count, spawned_count = spawned_panel_enemy_count,
            configured_count = #pending_enemy_spawns,
            deferred_catalog_count = #mission.catalog_spawn_entries,
            action = "Check spawning log for source object ID, template or adjacent tile failure",
        })
    end

    spawn_log:info_data("Completed configured panel enemy spawns", {
        base_area_id = mission.base_area_id,
        instance_area_id = mission.area_id,
        configured_spawn_count = #pending_enemy_spawns,
        spawned_count = spawned_panel_enemy_count,
    })

    log:info_data("Created liberation instance", {
        base_area_id = base_area_id,
        base_area_name = mission.area_name,
        instance_area_id = new_area_id,
        player_count = #players,
        target_phase = mission.target_phase,
        desired_player_count = desired_players,
        max_order_points = mission.MAX_ORDER_POINTS,
        honor_hp_mem = mission.honor_hp_mem,
        enemy_count = #mission.enemies,
        dark_hole_count = #mission.dark_holes,
        indestructible_panel_count = #mission.indestructible_panels,
        panel_gate_count = #mission.panel_gates,
        points_of_interest_count = #mission.points_of_interest,
        has_boss = #mission.boss_definitions > 0,
        boss_definition_count = #mission.boss_definitions,
    })

    return mission
end


-- Spawn only nearby DEBUGLIB test progs. These test markers stay authored in
-- the TMX and remain valid encounter/HP/scale references while offscreen.
-- Spawn and despawn budgets spread the work across ticks rather than causing
-- a single synchronous Net.create_bot + HP display packet burst.
local function refresh_debuglib_catalog_spawns(mission)
    local entries = mission.catalog_spawn_entries
    if not entries or #entries == 0 or #mission.players == 0 then return end

    local player_positions = get_active_mission_player_positions(mission)
    if #player_positions == 0 then return end

    local spawned, despawned = 0, 0
    for _, entry in ipairs(entries) do
        local panel = entry.source_panel
        if not entry.removed then
            -- A liberated/removed test panel must not re-create its bot.
            if mission:get_panel_at(panel.x, panel.y, panel.z) ~= panel then
                entry.removed = true
            else
                local distance = distance_to_player_positions(player_positions, entry.position)
                local enemy = entry.enemy
                -- Enemy.destroy may remove a bot without notifying the spawn
                -- tracker; detect and clear stale references before respawning.
                if enemy and not Enemy.is_alive(enemy) then
                    HPIndicators.remove_enemy(mission, enemy)
                    for i = #mission.enemies, 1, -1 do
                        if mission.enemies[i] == enemy then
                            if mission.combat then mission.combat:remove(enemy) end
                            table.remove(mission.enemies, i)
                            break
                        end
                    end
                    panel.enemy = nil
                    entry.enemy = nil
                    enemy = nil
                end
                if enemy and distance > DEBUGLIB_CATALOG_SLEEP_RADIUS
                    and despawned < DEBUGLIB_CATALOG_DESPAWN_BUDGET then
                    local removed, removal_result = pcall(Net.remove_bot, enemy.id, false)
                    if not removed or removal_result == false then
                        spawn_log:warn_data("DEBUGLIB catalog enemy despawn failed", {
                            area_id = mission.area_id,
                            object_id = entry.source_object_id,
                            error = removed and "Net.remove_bot returned false"
                                or tostring(removal_result),
                        })
                    else
                        -- Keep HP from the actual world bot for later visits.
                        entry.saved_health = enemy.health
                        HPIndicators.remove_enemy(mission, enemy)
                        for i = #mission.enemies, 1, -1 do
                            if mission.enemies[i] == enemy then
                                if mission.combat then mission.combat:remove(enemy) end
                                table.remove(mission.enemies, i)
                                break
                            end
                        end
                        panel.enemy = nil
                        entry.enemy = nil
                        despawned = despawned + 1
                    end
                elseif not enemy and distance <= DEBUGLIB_CATALOG_WAKE_RADIUS
                    and spawned < DEBUGLIB_CATALOG_SPAWN_BUDGET then
                    local position = DarkHoleSpawns.candidates(entry.position, entry.direction,
                        function(x, y, z) return EnemyHelpers.can_move_to(mission, x, y, z) end)[1]
                    if position then
                        local ok, result = pcall(Enemy.from, mission, position,
                            entry.direction, entry.name, {
                                scale = panel.scale,
                                source_panel_type = panel.source_type or panel.type,
                            })
                        if ok and result then
                            enemy = result
                            apply_panel_enemy_config(panel, enemy)
                            assign_dark_hole_bot_encounter(panel, enemy)
                            apply_dark_hole_minion_health_to_bot(panel, enemy)
                            if entry.saved_health ~= nil then
                                enemy.health = math.max(0, math.min(
                                    tonumber(entry.saved_health) or enemy.health,
                                    tonumber(enemy.max_health) or enemy.health))
                                EnemyHelpers.update_name(enemy)
                            end
                            enemy.debuglib_catalog_test = true
                            panel.enemy = enemy
                            entry.enemy = enemy
                            mission.enemies[#mission.enemies + 1] = enemy
                            Darkloid.enemy(mission,enemy,false)
                            spawned = spawned + 1
                        elseif not entry.spawn_error_logged then
                            entry.spawn_error_logged = true
                            spawn_log:warn_data("DEBUGLIB deferred enemy spawn failed", {
                                area_id = mission.area_id,
                                object_id = entry.source_object_id,
                                template_name = entry.name,
                                error = ok and "Enemy.from returned nil" or tostring(result),
                            })
                        end
                    end
                end
            end
        end
    end
    if spawned > 0 or despawned > 0 then
        spawn_log:info_data("DEBUGLIB catalog streaming refresh", {
            area_id = mission.area_id,
            catalog_total = #entries,
            spawned = spawned,
            despawned = despawned,
            active_enemies = #mission.enemies,
        })
    end
end

function Mission:spawn_boss(boss_id, force, triggered)
    local requested_id = tostring(boss_id or "")
    local definition = nil
    for _, candidate in ipairs(self.boss_definitions or {}) do
        if candidate.boss_id == requested_id or tostring(candidate.object_id) == requested_id then
            definition = candidate
            break
        end
    end
    if not definition then
        log:warn_data("Requested boss definition was not found", {
            base_area_id = self.base_area_id,
            instance_area_id = self.area_id,
            boss_id = requested_id,
        })
        return false
    end
    if definition.defeated then return false end
    if definition.spawned then return true end
    if not force and not definition.spawn_enabled then return false end

    local mode = definition.spawn_mode
    if not force and mode == "Manual" then return false end
    if not force and mode == "After Boss Defeated" and not triggered then return false end
    if not force and mode == "On Dark Hole Cleared"
        and count_dark_holes_for_boss(self, definition) > 0 then
        return false
    end

    local position = {
        x = definition.x + definition.offset_x,
        y = definition.y + definition.offset_y,
        z = definition.z + definition.offset_z,
    }
    if not EnemyHelpers.can_spawn_on(self, position.x, position.y, position.z) then
        log:warn_data("Boss spawn deferred because its destination is occupied or invalid", {
            boss_id = definition.boss_id,
            enemy_name = definition.enemy_name,
            x = position.x, y = position.y, z = position.z,
        })
        return false
    end

    local enemy = Enemy.from(self, position, definition.direction, definition.enemy_name, {
        auto_face_player = definition.auto_face_player,
        scale = definition.scale,
        is_boss = true,
        player_id = self.commander_id,
    })
    if not enemy then return false end

    enemy.is_boss = true
    enemy.boss_id = definition.boss_id
    enemy.boss_object_id = definition.object_id
    enemy.boss_definition = definition
    if definition.enemy_config then
        EnemyConfig.apply(enemy, definition.enemy_config)
        enemy.configured_max_hp = definition.enemy_config.max_hp ~= nil
        if not enemy.ow_bot_encounter_name then
            enemy.ow_bot_encounter_name = enemy.default_ow_bot_encounter_name
        end
        EnemyHelpers.update_name(enemy)
    end
    if definition.max_health_override > 0 and not enemy.configured_max_hp then
        -- Apply the Tiled override once at spawn. ezencounters consumes the
        -- persistent current HP through data.enemies[index].health and calls
        -- character:set_health() during package_build. max_health remains the
        -- persistent bot's healing/UI cap; ezencounters' max_hp field is not
        -- currently applied by its entry script.
        enemy.health = definition.max_health_override
        enemy.max_health = definition.max_health_override
        EnemyHelpers.update_name(enemy)
    end
    if definition.display_name ~= "" then
        enemy.display_name = definition.display_name
    end
    if enemy.player_id then
        local settings=self.versus_settings
        local hp=versus_api().valid_hp(settings.boss_hp)
            or versus_api().valid_hp(Net.get_area_custom_property(self.base_area_id,"Versus Boss HP"))
            or enemy.max_health
        enemy.health,enemy.max_health=hp,hp
        local ok,name=pcall(Net.get_player_name,enemy.player_id)
        enemy.display_name=ok and name or "Player Boss"
    else
        Net.set_bot_name(enemy.id, tostring(enemy.display_name or enemy.battle_name or enemy.name or definition.enemy_name)
            .. ": " .. tostring(enemy.health or 0))
    end

    definition.spawned = true
    definition.enemy = enemy
    self.bosses[#self.bosses + 1] = definition
    self.boss = enemy -- compatibility alias for existing camera/UI code
    table.insert(self.enemies, 1, enemy)
    Darkloid.enemy(self,enemy,true)

    log:info_data("Boss spawned", {
        base_area_id = self.base_area_id,
        instance_area_id = self.area_id,
        boss_id = definition.boss_id,
        object_id = definition.object_id,
        enemy_name = definition.enemy_name,
        enemy_template = enemy.template_name,
        spawn_mode = definition.spawn_mode,
        x = position.x, y = position.y, z = position.z,
        health = enemy.health,
        max_health = enemy.max_health,
        health_override = definition.max_health_override,
    })
    return true
end

function Mission:spawn_bosses_for_cleared_dark_holes()
    for _, definition in ipairs(self.boss_definitions or {}) do
        if definition.spawn_mode == "On Dark Hole Cleared"
            and not definition.spawned and not definition.defeated
            and count_dark_holes_for_boss(self, definition) == 0 then
            self:spawn_boss(definition.boss_id, false)
        end
    end
end

function Mission:handle_boss_defeated(enemy)
    if not enemy or not enemy.boss_definition then
        -- Preserve the original single-boss completion behavior for older maps.
        liberate(self)
        return true
    end

    local defeated_definition = enemy.boss_definition
    HPIndicators.remove_enemy(self, enemy)
    defeated_definition.defeated = true
    defeated_definition.enemy = nil
    if not enemy.player_id and Enemy.is_alive(enemy) then Net.remove_bot(enemy.id, false) end
    for index, active_enemy in ipairs(self.enemies) do
        if active_enemy == enemy then
            if self.combat then self.combat:remove(enemy) end
            table.remove(self.enemies, index)
            break
        end
    end

    log:info_data("Boss defeated", {
        base_area_id = self.base_area_id,
        instance_area_id = self.area_id,
        boss_id = defeated_definition.boss_id,
        object_id = defeated_definition.object_id,
    })

    -- Spawn bosses whose Trigger Boss object reference points to the boss just defeated.
    for _, definition in ipairs(self.boss_definitions or {}) do
        if definition.spawn_mode == "After Boss Defeated"
            and not definition.spawned and not definition.defeated
            and tostring(definition.trigger_boss_object_id or "") == tostring(defeated_definition.object_id) then
            self:spawn_boss(definition.boss_id, false, true)
        end
    end

    local all_defeated = #self.boss_definitions > 0
    for _, definition in ipairs(self.boss_definitions) do
        if not definition.defeated then
            all_defeated = false
            break
        end
    end
    if all_defeated then
        liberate(self)
        return true
    else
        self.boss = nil
        for _, definition in ipairs(self.boss_definitions) do
            if definition.spawned and not definition.defeated and definition.enemy then
                self.boss = definition.enemy
                break
            end
        end
        return false
    end
end

function Mission:set_order_points(value)
    local clamped = math.max(0, math.min(math.floor(tonumber(value) or 0), self.MAX_ORDER_POINTS))
    self.order_points = clamped
    for id, gauge in pairs(self.points_gauges) do
        if id~=self.commander_id then gauge:set_value(clamped) end
    end
end

function Mission:clean_up()
    if not self.disposal_promise then
        self.disposal_promise = Async.create_promise(function(resolve)
            self.resolve_disposal = resolve
        end)
    end
    if self.disposed then return self.disposal_promise end
    Phase.clear(self)
    if self.updating then
        self.needs_disposal = true
        return self.disposal_promise
    end
    self.disposed = true
    Flicker.clear(self)
    if self.commander_id then commander_api().stop(self) end
    FreeCamera.close_all(self)
    log:info_data("Cleaning up liberation instance", {
        base_area_id = self.base_area_id,
        instance_area_id = self.area_id,
    })
    for _, gauge in pairs(self.points_gauges) do
        gauge:destroy()
    end
    self.points_gauges = {}
    HPIndicators.destroy(self)
    for _, id in ipairs(Net.list_bots(self.area_id)) do
        Net.remove_bot(id)
    end
    PanelEncounters.clear_mission_encounter_assets(self.area_id)
    Preloader.clear(self.area_id)
    EnemyConfig.clear_area(self.area_id)
    if self.shared_instance then
        local ok,err=require("scripts/activityAPI/map").remove(self.area_id)
        if not ok then
            log:error_data("Liberation instance removal failed",{instance_area_id=self.area_id,error=tostring(err)})
            self.disposed=false
            self.needs_disposal=false
            self.party_cleanup_retry=true
            self.party_cleanup_retry_time=1
            return self.disposal_promise
        end
    else
        Net.remove_area(self.area_id)
    end
    self.resolve_disposal()
    return self.disposal_promise
end

function Mission:cleaning_up()
    return self.needs_disposal
end

function Mission:begin()
    if self.phase_banner or self.versus_result or self.needs_disposal then return end
    if self.disposed or #self.players == 0 then return end
    if self.begin_started then
        log:warn_data("Ignoring duplicate liberation mission begin", {
            base_area_id = self.base_area_id,
            instance_area_id = self.area_id,
        })
        return
    end
    -- Transfer-time ezmemory policy has already applied the avatar/map cap.
    -- Do not assume an older save has max_health, or add HPMem a second time.
    local starting_hp = {}
    local function defer_start(id)
        if not self.begin_retry_pending then
            log:warn_data("Liberation start waiting for player health", {
                player_id = id, instance_area_id = self.area_id,
            })
        end
        self.begin_retry_pending = true
        self.begin_retry_timer = .5
    end
    for _, player in ipairs(self.players) do
        local id = player.id
        if not Net.is_player(id) or Net.get_player_area(id) ~= self.area_id then
            defer_start(id)
            return
        end
        local hp = self.commander_id and (versus_api().valid_hp(self.versus_settings.liberator_hp) or versus_api().valid_hp(Net.get_area_custom_property(self.base_area_id,"Versus Liberator HP"))) or nil
        hp=hp or ezmemory.get_effective_player_health(id)
        if not hp then defer_start(id); return end
        starting_hp[id] = hp
    end
    for _, player in ipairs(self.players) do
        local hp = starting_hp[player.id]
        if not ezmemory.set_player_health_state(player.id, hp, hp, not self.commander_id and self.honor_hp_mem) then
            defer_start(player.id)
            return
        end
    end
    self.begin_retry_pending = false
    Async.promisify(coroutine.create(function()
        if Phase.wait(self,Phase.liberation) then self:finish_intro_setup(starting_hp) end
    end))
end

function Mission:finish_intro_setup(starting_hp)
    self.begin_retry_pending=false
    if self.commander_id and (not versus_api().sync_boss(self) or not commander_api().prepare(self)) then
        self:set_versus_result("aborted")
        return
    end
    self.begin_started = true
    Flicker.preload(self)

    local spawn = self:get_spawn_position()
    local hold_time = .7
    local slide_time = .7
    local start_health = 0
    local player_ids = {}
    for _, player in ipairs(self.players) do
        player_ids[#player_ids + 1] = player.id
        self.player_sessions[player.id] = PlayerSession:new(self, player)
        self.combat:register(self.player_sessions[player.id],{team="liberators",role="liberator",
            owner_id=player.id,controller_id=player.id})
        start_health = starting_hp[player.id]
        self.player_sessions[player.id].max_health = start_health
        self.player_sessions[player.id].health = start_health
        if not debug then
            -- A camera intro is a separate capture owner from the turn. An
            -- active turn/modal operation must not be unlocked by its timer.
            -- Also release any player-operated camera left over from the
            -- lobby before the mission's scripted camera takes control.
            PlayerControl.deactivate_free_camera(player.id, true)
            PlayerControl.acquire_capture(player.id, "liberation:intro")
            local intro_seconds = 0
            local camera_ok, camera_error = pcall(function()
                if self.points_of_interest and #self.points_of_interest > 0 then
                    intro_seconds = CameraSequence.play(self, player, spawn)
                else
                    Net.move_player_camera(player.id, spawn.x, spawn.y, spawn.z, hold_time)
                    intro_seconds = hold_time
                end
            end)
            if not camera_ok then
                log:error_data("Liberation camera intro failed", {
                    player_id = player.id, instance_area_id = self.area_id,
                    error = tostring(camera_error),
                })
            end
            -- Each player gets their own timer, rather than the sum of every
            -- party member's camera duration. These callbacks never release
            -- liberation:turn, and never unlock the camera in another area.
            local intro_player_id = player.id
            local function finish_intro()
                if Net.is_player(intro_player_id) and
                    Net.get_player_area(intro_player_id) == self.area_id then
                    local unlocked, unlock_error = pcall(Net.unlock_player_camera, intro_player_id)
                    if not unlocked then
                        log:warn_data("Liberation camera unlock failed", {
                            player_id = intro_player_id, error = tostring(unlock_error),
                        })
                    end
                end
                PlayerControl.release_capture(intro_player_id, "liberation:intro")
            end
            if not camera_ok or intro_seconds <= 0 then
                finish_intro()
            else
                Async.sleep(intro_seconds).and_then(finish_intro)
            end
        end
    end

    -- Create viewer-private HP indicators for players and active enemies.
    HPIndicators.register(self)

    if self.darkloid then
        local team=self.darkloid.team
        local gauge=PointsGauge:new(self.commander_id,team.limit)
        gauge:set_value(team.points)
        gauge:show()
        self.points_gauges[self.commander_id]=gauge
    end
    -- Create one order-points gauge per participating player. Each draws to
    -- its own logical ids, so a party of N sees N independent HUDs showing
    -- the same shared value.
    for _, player in ipairs(self.players) do
        local gauge = PointsGauge:new(player.id, self.MAX_ORDER_POINTS)
        gauge:set_value(self.order_points)
        gauge:show()
        self.points_gauges[player.id] = gauge
    end

    log:info_data("Beginning liberation mission", {
        base_area_id = self.base_area_id,
        base_area_name = self.area_name,
        instance_area_id = self.area_id,
        player_ids = player_ids,
        player_count = #self.players,
        start_health = start_health,
        spawn_found = spawn ~= nil,
        order_points = self.order_points,
        max_order_points = self.MAX_ORDER_POINTS,
    })

end

-- Buffer an exact Shadowstep target only until collision is restored.
-- Never reserve a panel or capture input while the player is still moving.
local SHADOW_GRACE_SECONDS = 0.125

local function shadow_available(m, s)
    local id = s.player.id
    if not s.ability or s.ability.name ~= "Shadowstep" or not s:is_active()
        or not m.begin_started or m.updating or m.needs_disposal or m.versus_result
        or s.completed_turn or s.health <= 0 or id == m.commander_id
        or Net.is_player_in_widget(id) or PlayerControl.is_free_camera_active(id)
        or PlayerControl.get_active(id) or PlayerControl.has_capture(id, "liberation:turn") then
        return false
    end
    local camera = PlayerControl.get_camera_controller(id)
    return not camera or camera.exit_remaining <= 0
end

local function shadow_target_valid(m, s, panel, confirming)
    if not panel or not is_adjacent(s.player, panel)
        or not PanelRegistry.is_shadowstep(panel.visual_gid)
        or not PanelRegistry.is_liberatable(panel.visual_gid)
        or m:get_enemy_at(panel.x, panel.y, panel.z) then return false end
    for _, other in pairs(m.player_sessions) do
        if other.selection.root_panel == panel and not (confirming and other == s) then return false end
    end
    return true
end

local function buffer_shadow(m, s, panel)
    local p = s.player
    if not s.ability or s.ability.name ~= "Shadowstep"
        or not (p.moved or #s.shadowsteps > 0 or s.shadow_intent) then return false end
    if s.shadow_intent then
        -- Duplicate native packets must not restart the deadline.
        if panel == s.shadow_intent.panel then return true end
        s.shadow_intent = nil
    end
    if not shadow_target_valid(m, s, panel) then return false end
    if shadow_available(m, s) then
        s.shadow_intent = {panel=panel, id=panel.id, phase=m.phase, remaining=SHADOW_GRACE_SECONDS,
            x=math.floor(p.x), y=math.floor(p.y), z=p.z, tx=panel.x, ty=panel.y, gid=panel.visual_gid}
    end
    return true
end

local function shadow_still_valid(m, s, request, confirming)
    local p, panel = s.player, request.panel
    if request.phase ~= m.phase or m.updating or m.needs_disposal or s.completed_turn
        or s.health <= 0 or s.ability.name ~= "Shadowstep"
        or math.floor(p.x) ~= request.x or math.floor(p.y) ~= request.y or p.z ~= request.z
        or m:get_panel_at(p.x, p.y, p.z)
        or m:get_panel_at(request.tx, request.ty, request.z) ~= panel
        or panel.id ~= request.id or panel.visual_gid ~= request.gid
        or not shadow_target_valid(m, s, panel, confirming) then return false end
    if confirming and s.selection.root_panel ~= panel then return false end
    local ok, pos = pcall(Net.get_player_position, p.id)
    return ok and pos and math.floor(pos.x) == request.x and math.floor(pos.y) == request.y and pos.z == request.z
end

local function settle_shadow(m, s, elapsed)
    local request = s.shadow_intent
    if not request then return end
    s.shadow_intent = nil
    local p, panel = s.player, request.panel
    request.remaining = request.remaining - elapsed
    if request.remaining < 0 or not shadow_available(m, s)
        or not shadow_still_valid(m, s, request, false) then return end
    if p.moved then
        s.shadow_intent = request
        return
    end
    -- The original handler still owns all interaction checks and menu capture.
    local obj = Net.get_object_by_id(m.area_id, request.id)
    if obj and m:get_panel_at(obj.x, obj.y, obj.z) == panel then
        m:handle_object_interaction(p.id, request.id, 0, request)
    end
end

function Mission:on_tick(elapsed)
    if self.phase_banner then return end
    if self.disposed then return end
    if self.commander_id then
        versus_api().tick(self,elapsed)
        commander_api().tick(self,elapsed)
        if self.versus_result then return end
    end
    if self.begin_retry_pending and not self.begin_started and #self.players > 0 then
        self.begin_retry_timer = (self.begin_retry_timer or 0) - elapsed
        self.begin_retry_elapsed = (self.begin_retry_elapsed or 0) + elapsed
        if self.begin_retry_timer <= 0 then
            if self.begin_retry_elapsed >= 10 then
                log:warn_data("Liberation start health timeout; returning party to lobby", {
                    instance_area_id = self.area_id,
                })
                self.begin_retry_elapsed = 0
                self.begin_retry_timer = .5
                if self.commander_id then self:set_versus_result("aborted");return end
                local party = {}
                for _, player in ipairs(self.players) do party[#party + 1] = player end
                for _, player in ipairs(party) do
                    if Net.is_player(player.id) then player:boot_to_lobby(false, self.area_name) end
                end
            else
                self:begin()
            end
        end
    end
    if self.begin_started and not self.updating
        and #self.players > 0 and #self.catalog_spawn_entries > 0 then
        self.catalog_refresh_timer = (self.catalog_refresh_timer or 0) - elapsed
        if self.catalog_refresh_timer <= 0 then
            self.catalog_refresh_timer = DEBUGLIB_CATALOG_REFRESH_SECONDS
            refresh_debuglib_catalog_spawns(self)
        end
    end
    if self.begin_started and not self.updating and #self.players > 0
        and self.ready_count == #self.players then
        self.ready_count = 0
        take_enemy_turn(self)
        return
    end
    self.emote_timer = self.emote_timer - elapsed
    for id, player_session in pairs(self.player_sessions) do
        FreeCamera.poll_waiting(self, player_session, id)
        FreeCamera.update_hint(self,id,FreeCamera.can_activate(self,player_session,id),elapsed)
        if self.emote_timer <= 0 then
            player_session:emote_state()
            self.emote_timer = 1
        end
        if player_session.ability.name == "Shadowstep" then
            if player_session.player.moved then
                for x = -1, 1 do
                    for y = -1, 1 do
                        local panel = self:get_panel_at(player_session.player.x + x, player_session.player.y + y, player_session.player.z)
                        if panel and PanelRegistry.is_shadowstep(panel.visual_gid) and not self:get_enemy_at(panel.x, panel.y, panel.z) then
                            local object_id = panel.id
                            table.insert(player_session.shadowsteps, object_id)
                            Net.exclude_object_for_player(player_session.player.id, object_id)
                        end
                    end
                end
            else
                local panel = self:get_panel_at(player_session.player.x, player_session.player.y, player_session.player.z)
                if not panel then
                    for i = 1, #player_session.shadowsteps do
                        Net.include_object_for_player(player_session.player.id, player_session.shadowsteps[i])
                    end
                    player_session.shadowsteps = {}
                end
            end
        end
        if player_session.shadow_intent then settle_shadow(self, player_session, elapsed) end
    end
end

function Mission:handle_tile_interaction(player_id, x, y, z, button)
    if self.phase_banner then return end
    if player_id==self.commander_id or self.versus_result then return end
    local player_session = self.player_sessions[player_id]
    if FreeCamera.handle(self, player_session, player_id, button) then return end
    if button ~= 0 or PlayerControl.is_free_camera_active(player_id) then return end
    local camera = PlayerControl.get_camera_controller(player_id)
    if camera and camera.exit_remaining > 0 then return end
    if not player_session or not player_session:is_active() then return end
    local panel = self:get_panel_at(player_session.player.x, player_session.player.y, player_session.player.z)
    if panel then return end
    -- A custom MenuAPI panel is not a native widget. Reject duplicate
    -- tile/object packets before acquiring/releasing the same turn capture,
    -- changing a selected panel, or opening a second prompt.
    if player_session.completed_turn or Net.is_player_in_widget(player_id)
        or PlayerControl.get_active(player_id)
        or PlayerControl.has_capture(player_id, "liberation:turn") then return end
    -- An excluded collision object can leave only the tile event. Never
    -- guess from facing or search nearby tiles when the exact hit is absent.
    if player_session.ability and player_session.ability.name == "Shadowstep" then
        local target = self:get_panel_at(x, y, z)
        if target and z == player_session.player.z and includes(player_session.shadowsteps, target.id)
            and buffer_shadow(self, player_session, target) then return end
        player_session.shadow_intent = nil
    end
    PlayerControl.acquire_capture(player_id, "liberation:turn")
    local quiz_promise = player_session.player:select_mission_option({ "Pass", "Cancel" }, "Panel interaction")
    quiz_promise.and_then(function(response)
        if not player_session:is_active() then return end
        if response == 0 then
            player_session:get_pass_turn_permission()
        elseif response == 1 then
            PlayerControl.release_capture(player_id, "liberation:turn")
        else
            -- A failed/interrupted menu must not leave the player movement-locked.
            if Net.is_player(player_id) then
                PlayerControl.release_capture(player_id, "liberation:turn")
            end
        end
    end)
end

function Mission:handle_object_interaction(player_id, object_id, button, shadow_request)
    if self.phase_banner then return end
    if player_id==self.commander_id or self.versus_result then return end
    if button ~= 0 or PlayerControl.is_free_camera_active(player_id) then return end
    local camera = PlayerControl.get_camera_controller(player_id)
    if camera and camera.exit_remaining > 0 then return end
    local player_session = self.player_sessions[player_id]
    if not player_session or not player_session:is_active() then return end
    local panel_on_player = self:get_panel_at(player_session.player.x, player_session.player.y, player_session.player.z)
    if panel_on_player then return end
    -- A custom MenuAPI panel is not a native widget. Reject duplicate
    -- tile/object packets before acquiring/releasing the same turn capture,
    -- changing a selected panel, or opening a second prompt.
    if player_session.completed_turn or Net.is_player_in_widget(player_id)
        or PlayerControl.get_active(player_id)
        or PlayerControl.has_capture(player_id, "liberation:turn") then return end
    local object = Net.get_object_by_id(self.area_id, object_id)
    if not object then
        log:warn_data("Object interaction: object missing", {
            base_area_id = self.base_area_id,
            instance_area_id = self.area_id,
            player_id = player_id,
            object_id = object_id,
        })
        return
    end
    if not is_adjacent(player_session.player, object) then
        log:debug_data("Object interaction rejected: not adjacent", {
            base_area_id = self.base_area_id,
            player_id = player_id,
            object_id = object_id,
        })
        return
    end
    local panel = self:get_panel_at(object.x, object.y, object.z)
    if not panel then
        log:debug_data("Object interaction: no panel at object position", {
            base_area_id = self.base_area_id,
            player_id = player_id,
            object_id = object_id,
        })
        return
    end
    if buffer_shadow(self, player_session, panel) then return end
    PlayerControl.acquire_capture(player_id, "liberation:turn")
    local panel_already_selected = false
    for _, ps in pairs(self.player_sessions) do
        if ps.selection.root_panel == panel then
            panel_already_selected = true
            break
        end
    end
    local can_liberate = not panel_already_selected and PanelRegistry.is_liberatable(panel.visual_gid)
    if not can_liberate then
        local quiz_promise = player_session.player:select_mission_option({ "Pass", "Cancel" }, "Panel interaction")
        quiz_promise.and_then(function(response)
            if not player_session:is_active() then return end
            if response == 0 then
                player_session:get_pass_turn_permission()
            elseif response == 1 then
                PlayerControl.release_capture(player_id, "liberation:turn")
            else
                if Net.is_player(player_id) then
                    PlayerControl.release_capture(player_id, "liberation:turn")
                end
            end
        end)
        return
    end
    local ability = player_session.ability
    local has_enemy = false
    for _, enemy in ipairs(self.enemies) do
        if math.min(panel.x) == enemy.x and math.min(panel.y) == enemy.y and enemy.z == panel.z then
            has_enemy = true
            break
        end
    end
    local can_use_ability = (ability.question and not has_enemy and self.order_points >= ability.cost and (panel.type == Constants.PanelTypes.DarkPanel or panel.type == Constants.PanelTypes.ItemPanel or panel.type == Constants.PanelTypes.TrapPanel))
    if not can_use_ability then
        player_session.selection:select_panel(panel)
        local quiz_promise = player_session.player:select_mission_option({ "Liberation", "Pass", "Cancel" }, "Panel interaction")
        quiz_promise.and_then(function(response)
            if not player_session:is_active() then return end
            if response == 0 then
                if shadow_request and not shadow_still_valid(self, player_session, shadow_request, true) then
                    player_session.selection:clear()
                    PlayerControl.release_capture(player_id, "liberation:turn")
                    return
                end
                liberate_panel(self, player_session)
            elseif response == 1 then
                player_session.selection:clear()
                player_session:get_pass_turn_permission()
            elseif response == 2 then
                player_session.selection:clear()
                PlayerControl.release_capture(player_id, "liberation:turn")
            else
                player_session.selection:clear()
                if Net.is_player(player_id) then
                    PlayerControl.release_capture(player_id, "liberation:turn")
                end
            end
        end)
        return
    end
    player_session.selection:select_panel(panel)
    local quiz_promise = player_session.player:select_mission_option({ "Liberation", ability.name, "Pass" }, "Panel ability")
    quiz_promise.and_then(function(response)
        if not player_session:is_active() then return end
        if response == 0 then
            liberate_panel(self, player_session)
        elseif response == 1 then
            local selection_shape, shape_offset_x, shape_offset_y = ability.generate_shape(self, player_session)
            player_session.selection:set_shape(selection_shape, shape_offset_x, shape_offset_y)
            player_session:get_ability_permission()
        elseif response == 2 then
            player_session.selection:clear()
            player_session:get_pass_turn_permission()
        else
            player_session.selection:clear()
            if Net.is_player(player_id) then
                PlayerControl.release_capture(player_id, "liberation:turn")
            end
        end
    end)
end

function Mission:handle_actor_interaction(player_id,actor_id,button)
    if actor_id~=self.commander_id or not self.boss then return end
    local panel=self:get_panel_at(self.boss.x,self.boss.y,self.boss.z)
    if panel and panel.visual_object_id then
        self:handle_object_interaction(player_id,panel.visual_object_id,button)
    end
end

function Mission:handle_player_avatar_change(player_id)
    if player_id==self.commander_id then self:set_versus_result("aborted");return end
    local session = self.player_sessions[player_id]
    if not session or not session:is_active() then return end
    local player = session.player
    log:info_data("Player avatar changed, booting to lobby", {
        base_area_id = self.base_area_id,
        instance_area_id = self.area_id,
        player_id = player_id,
    })
    player:boot_to_lobby(false, self.area_name)
end

function Mission:handle_player_transfer(player_id)
    if not self.pending_transfer_players or not self.pending_transfer_players[player_id] then
        return
    end

    local current_area_id = Net.get_player_area(player_id)
    if current_area_id ~= self.area_id then
        log:debug_data("Liberation transfer event did not reach target instance", {
            player_id = player_id,
            expected_area_id = self.area_id,
            actual_area_id = current_area_id,
        })
        return
    end

    self.pending_transfer_players[player_id] = nil

    local remaining = 0
    for _ in pairs(self.pending_transfer_players) do
        remaining = remaining + 1
    end

    log:info_data("Liberation player transfer completed", {
        player_id = player_id,
        instance_area_id = self.area_id,
        remaining_transfers = remaining,
    })

    if remaining == 0 and #self.players > 0 then
        log:info_data("All liberation players transferred; beginning mission", {
            base_area_id = self.base_area_id,
            instance_area_id = self.area_id,
            player_count = #self.players,
        })
        self:begin()
    end
end

function Mission:handle_player_disconnect(player_id)
    Phase.detach(self,player_id)
    FreeCamera.remove_hint(self,player_id)
    FreeCamera.close(player_id,self,true)
    if self.commander_id and not self.versus_result then self:set_versus_result("aborted") end
    if self.commander_id then versus_api().restore(self,player_id,true) end
    if player_id==self.commander_id then
        commander_api().stop(self)
        self.commander_player=nil
        if self.pending_transfer_players then self.pending_transfer_players[player_id]=nil end
        pcall(HPIndicators.remove_player,self,player_id)
        return
    end
    log:info_data("Player disconnected from liberation", {
        base_area_id = self.base_area_id,
        instance_area_id = self.area_id,
        player_id = player_id,
        remaining_players = #self.players - 1,
    })
    for i, player in ipairs(self.players) do
        if player_id == player.id then
            table.remove(self.players, i)
            break
        end
    end
    -- A disconnect can arrive before Mission:begin() has created this
    -- player's session (notably during a large area transfer), or after
    -- another exit path already detached it. Both are valid lifecycle cases.
    local session = self.player_sessions and self.player_sessions[player_id]
    if session then
        if self.combat then self.combat:remove(self.player_sessions[player_id]) end
        self.player_sessions[player_id] = nil
        session:handle_disconnect()
    else
        log:debug_data("Liberation disconnect had no active player session", {
            base_area_id = self.base_area_id,
            instance_area_id = self.area_id,
            player_id = player_id,
            begin_started = self.begin_started,
        })
    end
    if self.pending_transfer_players then
        self.pending_transfer_players[player_id] = nil
        if not self.begin_started and #self.players > 0 and next(self.pending_transfer_players) == nil then
            self.begin_retry_pending = true
            self.begin_retry_timer = .5
        end
    end
    -- UI cleanup must not prevent detachment or the transfer barrier update.
    local ok, err = pcall(HPIndicators.remove_player, self, player_id)
    if not ok then log:warn_data("Liberation HP indicator cleanup failed", {player_id=player_id,error=tostring(err)}) end
    local gauge = self.points_gauges[player_id]
    self.points_gauges[player_id] = nil
    if gauge then
        ok, err = pcall(gauge.destroy, gauge)
        if not ok then log:warn_data("Liberation gauge cleanup failed", {player_id=player_id,error=tostring(err)}) end
    end
end

function Mission:get_players()
    if not self.commander_player then return self.players end
    local participants={}
    for _,p in ipairs(self.players) do participants[#participants+1]=p end
    participants[#participants+1]=self.commander_player
    return participants
end

function Mission:set_versus_result(result)
    if not self.commander_id or self.versus_result then return false end
    self.versus_result=result
    Phase.clear(self)
    FreeCamera.finish(self)
    commander_api().stop(self)
    log:info_data("Liberation versus result",{area_id=self.area_id,result=result,phase=self.phase})
    return true
end

function Mission:prepare_versus_cleanup()
    if not self.commander_id then return end
    commander_api().stop(self)
    FreeCamera.close_all(self)
    for _,p in ipairs(self:get_players()) do
        versus_api().restore(self,p.id,false)
        local session=self.player_sessions[p.id]
        if session then pcall(session.handle_disconnect,session) end
        for _,owner in ipairs({"liberation:turn","liberation:intro","liberation:enemy","liberation:versus-end","liberation:versus-duel"}) do
            pcall(PlayerControl.release_capture,p.id,owner)
        end
        if Net.is_player(p.id) and Net.get_player_area(p.id)==self.area_id then
            pcall(Net.unlock_player_camera,p.id)
        end
    end
end

function Mission:get_spawn_position()
    return Net.get_object_by_name(self.area_id, "Spawn")
end

function Mission:get_next_spawn_from_object(object_id)
    local object = Net.get_object_by_id(self.area_id, object_id)
    if object.custom_properties[Constants.CustomProperties.NextSpawn] then
        local next_id = tonumber(object.custom_properties[Constants.CustomProperties.NextSpawn])
        local next_obj = Net.get_object_by_id(self.area_id, next_id)
        if next_obj and next_obj.type == "Spawn Point" then
            return next_obj
        end
    end
    return self:get_spawn_position()
end

function Mission:get_panel_at(x, y, z)
    if not self.panels or #self.panels == 0 then return nil end
    if type(x) ~= "number" or type(y) ~= "number" or type(z) ~= "number" then
        return nil
    end
    y = math.floor(y) + 1
    z = math.floor(z) + 1
    local plane = self.panels[z]
    if plane == nil then return nil end
    local row = plane[y]
    if row == nil then return nil end
    x = math.floor(x) + 1
    return row[x]
end

function Mission:remove_panel(panel)
    if not panel or not self.panels then return end
    if type(panel.x) ~= "number" or type(panel.y) ~= "number" or type(panel.z) ~= "number" then
        return
    end
    local y = math.floor(panel.y) + 1
    local z = math.floor(panel.z) + 1
    local plane = self.panels[z]
    if plane == nil then return end
    local row = plane[y]
    if row == nil then return end
    local x = math.floor(panel.x) + 1
    if row[x] == nil then return end
    if panel.catalog_spawn_entry then
        panel.catalog_spawn_entry.removed = true
    end
    Net.remove_object(self.area_id, panel.visual_object_id)
    Net.remove_object(self.area_id, panel.id)
    row[x] = nil
    if panel.type == Constants.PanelTypes.DarkHole then
        for i, dark_hole in ipairs(self.dark_holes) do
            if panel == dark_hole then
                table.remove(self.dark_holes, i)
                break
            end
        end
    end
end

function Mission:get_enemy_at(x, y, z)
    x = math.floor(x)
    y = math.floor(y)
    for _, enemy in ipairs(self.enemies) do
        if enemy.x == x and enemy.y == y and enemy.z == z then
            return enemy
        end
    end
    return nil
end

return Mission