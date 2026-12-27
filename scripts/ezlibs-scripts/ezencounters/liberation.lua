local Snapshot=require("scripts/ezlibs-scripts/ezencounters/snapshot")
local function normalize_enemy_name(value)
    if value == nil then return nil end
    return string.lower(tostring(value):gsub("%s*:%s*%-?%d+%s*$", ""))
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

local function build_encounter_data(encounter_definition, overrides, persistent_enemy, log)
    log=log or {warn_data=function(_,message) print("[ezencounters]",message) end}
    local data = Snapshot.copy(encounter_definition or {})
    data.path,data.weight=nil,nil
    data.music=copy_music_definition(data.music)
    overrides=Snapshot.copy(overrides)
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
        local balance=require("scripts/ezlibs-scripts/ezencounters/surrounded_formation")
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
return {build=build_encounter_data}
