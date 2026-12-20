local PlayerControl = require("scripts/player-interface/main")
-- player_session.lua
local SharedLogger = require("scripts/logger/logger")
local log = SharedLogger.register("nebulous-liberations"):register_subsystem("player-session")

local Ability = require("scripts/ezlibs-custom/nebulous-liberations/liberations/ability")
local PlayerSelection = require("scripts/ezlibs-custom/nebulous-liberations/liberations/player_selection")
local Loot = require("scripts/ezlibs-custom/nebulous-liberations/liberations/loot")
local EnemyHelpers = require("scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_helpers")
local ParalyzeEffect = require("scripts/ezlibs-custom/nebulous-liberations/utils/paralyze_effect")
local RecoverEffect = require("scripts/ezlibs-custom/nebulous-liberations/utils/recover_effect")
local Constants = require("scripts/ezlibs-custom/nebulous-liberations/liberations/constants")
local ezmemory = require("scripts/ezlibs-scripts/ezmemory")
local Emotes = require("scripts/libs/emotes")
local HPIndicators = require("scripts/ezlibs-custom/nebulous-liberations/liberations/hp_indicators")

-- Battle end reasons supplied by the battle engine.
local BattleReason = {
    DRAW = 0,
    WIN = 1,
    LOSE = 2,
    RUN = 3,
    USER_PANIC = 4,
}

-- The 20 HP penalty applies only when the player runs or explicitly panics.
-- DRAW and LOSE are not forced exits and must not be penalized.
local PANIC_HP_PENALTY = 20

-- Tiled custom properties can arrive as booleans, numbers, or strings.
-- Normalize them before checking flags or comparing linked identifiers.
local function is_enabled(value)
    return value == true or value == 1 or (type(value) == "string" and value:lower() == "true")
end

local function normalize_identifier(value)
    if value == nil then return nil end
    return tostring(value):lower()
end

-- Guard protects players within this many tiles (Chebyshev distance) of a
-- player whose currently equipped ability is Guard.
local GUARD_RANGE_TILES = 2

local function stats_indicate_panic(results)
    if not results then return false end
    local reason = tonumber(results.reason)
    return reason == BattleReason.RUN or reason == BattleReason.USER_PANIC
end

local PlayerSession = {}

local function settled(value)
    return Async.create_promise(function(resolve) resolve(value) end)
end

-- A session remains valid only while it is attached to this exact mission,
-- the connection exists, and the player is still in its cloned area.
function PlayerSession:is_active()
    if self.disconnected or self.player.disconnected or self.instance.disposed or self.instance.versus_result then return false end
    local id = self.player.id
    if self.instance.player_sessions[id] ~= self then return false end
    if type(Net.is_player) == "function" and not Net.is_player(id) then return false end
    if type(Net.get_player_area) == "function" and Net.get_player_area(id) ~= self.instance.area_id then return false end
    return true
end

local function cancelled_battle(session)
    return {success=false, cancelled=true, reason=BattleReason.DRAW,
        missing_battle_results=true, ran=false, enemies={}, health=session.health}
end

local function sync_hp(session)
    if not session:is_active() then return false end
    if not ezmemory.set_player_health_state(session.player.id, session.max_health, session.health, not session.instance.commander_id) then
        return false
    end
    HPIndicators.update_player_hp(session.instance, session.player.id, session.health)
    return true
end

function PlayerSession:new(instance, player)
    local player_session = {
        instance = instance,
        player = player,
        health = 100,
        max_health = 100,
        shadowsteps = {},
        paralyze_effect = nil,
        paralyze_counter = 0,
        invincible = false,
        invincibility_generation = 0,
        completed_turn = false,
        selection = PlayerSelection:new(instance, player.id),
        ability = Ability.resolve_for_player(player),
        disconnected = false,
        is_trapped = false,
        get_monies = false
    }
    setmetatable(player_session, self)
    self.__index = self
    return player_session
end

function PlayerSession:emote_state()
    if not self:is_active() then return end
    if self.player:is_battling() then
        Net.set_player_emote(self.player.id, Emotes.PVP)
    elseif self.invincible then
        Net.set_player_emote(self.player.id, Emotes.GG)
    elseif self.completed_turn then
        Net.set_player_emote(self.player.id, Emotes.ZZZ)
    else
        Net.set_player_emote(self.player.id, Emotes.BLANK)
    end
end

-- A fresh reward cannot be consumed by a result from an older battle.
function PlayerSession:grant_invincibility()
    if not self:is_active() then return end
    self.invincibility_generation = (self.invincibility_generation or 0) + 1
    self.invincible = true
    self:emote_state()
    log:info_data("First-turn invincibility granted", {
        player_id=self.player.id, phase=self.instance.phase, generation=self.invincibility_generation,
    })
    print("[EZFX][SERVER][GRANT]", tostring(self.player.id), "generation="..tostring(self.invincibility_generation))
end

-- Only the shared encounter packages implement the universal effects pipeline.
-- Native boss PvP and legacy/custom ZIPs never consume the pending reward.
local INVINCIBLE_EFFECT = "PLAYER_INVINCIBLE_FIRST_TURN"
local INVINCIBLE_PACKAGES = {
    ["ezencounters.zip"] = true,
    ["ezencounters-runner.zip"] = true,
    ["ezencounters-liberation-debuglib.zip"] = true,
    ["ezencounters-liberation-liberationeasymode.zip"] = true,
    ["ezencounters-liberation-liberationnormalmode.zip"] = true,
    ["ezencounters-liberation-liberationhardmode.zip"] = true,
    ["ezencounters-liberation-newliberation1.zip"] = true,
    ["ezencounters-liberation-standard.zip"] = true,
}

function PlayerSession:prepare_invincibility(encounter_path, data)
    if not self.invincible then return data end
    local filename = type(encounter_path) == "string" and encounter_path:match("[^/\\]+$")
    if not filename or not INVINCIBLE_PACKAGES[filename:lower()] then
        log:debug_data("Invincibility retained: unsupported encounter package", {
            player_id=self.player.id, package_path=tostring(encounter_path),
        })
        return data
    end
    -- Do not modify persistent/shared encounter definitions or authored effects.
    if type(data) ~= "table" then
        log:warn_data("Invincibility retained: missing encounter data", {player_id=self.player.id})
        return data
    end
    if data.effects ~= nil and type(data.effects) ~= "table" then
        log:warn_data("Invincibility retained: invalid effects list", {player_id=self.player.id})
        return data
    end
    local battle_data, effects = {}, {}
    for key, value in pairs(data) do battle_data[key] = value end
    for _, effect in ipairs(data.effects or {}) do effects[#effects + 1] = effect end
    -- Put the valid reward first, independently of any malformed authored spec.
    table.insert(effects, 1, INVINCIBLE_EFFECT)
    battle_data.effects = effects
    log:info_data("First-turn invincibility requested", {
        player_id=self.player.id, phase=self.instance.phase, package_path=encounter_path,
    })
    print("[EZFX][SERVER][PREPARE]", tostring(self.player.id), tostring(encounter_path),
        "generation="..tostring(self.invincibility_generation), INVINCIBLE_EFFECT)
    return battle_data, self.invincibility_generation or 0
end

function PlayerSession:consume_invincibility(generation, results)
    if generation == nil or not self.invincible
        or generation ~= (self.invincibility_generation or 0)
        or results.missing_battle_results or results.cancelled then return end
    local turns = tonumber(results.turns)
    local reason = tonumber(results.reason)
    if not turns or turns ~= turns or turns < 1 or turns == math.huge
        or not reason or reason < BattleReason.DRAW or reason > BattleReason.USER_PANIC then return end
    self.invincible = false
    self:emote_state()
    -- Battle results are evidence of a played turn, not a client effect ACK.
    log:info_data("First-turn invincibility reward consumed", {
        player_id=self.player.id, phase=self.instance.phase, turns=turns, generation=generation,
    })
    print("[EZFX][SERVER][CONSUMED]", tostring(self.player.id), "generation="..tostring(generation), "turns="..tostring(turns))
end

function PlayerSession:get_ability_permission()
    if not self:is_active() then return end
    local question_promise = self.player:question_with_mug(self.ability.question)
    question_promise.and_then(function(response)
        if not self:is_active() then return end
        if response ~= 1 then
            self.selection:clear()
            PlayerControl.release_capture(self.player.id, "liberation:turn")
            return
        end
        if self.instance.order_points < self.ability.cost then
            self.player:say("Not enough Order Pts!")
            log:info_data("Player unable to use ability: not enough order points", {
                base_area_id = self.instance.base_area_id,
                instance_area_id = self.instance.area_id,
                player_id = self.player.id,
                ability = self.ability.name,
                ability_cost = self.ability.cost,
                order_points = self.instance.order_points,
            })
            self.selection:clear()
            PlayerControl.release_capture(self.player.id, "liberation:turn")
            return
        end
        self.instance:set_order_points(self.instance.order_points - self.ability.cost)
        log:info_data("Player activated ability", {
            base_area_id = self.instance.base_area_id,
            instance_area_id = self.instance.area_id,
            player_id = self.player.id,
            ability = self.ability.name,
            ability_cost = self.ability.cost,
            remaining_order_points = self.instance.order_points,
            phase = self.instance.phase,
        })
        self.ability.activate(self.instance, self, nil, self.ability.remove_traps, self.ability.destroy_items)
    end)
end

function PlayerSession:get_pass_turn_permission()
    if not self:is_active() then return end
    local question = "End without doing anything?"
    if self.health < self.max_health then
        question = "Recover HP?"
    end
    local question_promise = self.player:question_with_mug(question)
    question_promise.and_then(function(response)
        if not self:is_active() then return end
        if response ~= 1 then
            PlayerControl.release_capture(self.player.id, "liberation:turn")
        elseif response == 1 then
            self:pass_turn()
        end
    end)
end

function PlayerSession:initiate_encounter(encounter_path, data)
    if not self:is_active() then return settled(cancelled_battle(self)) end
    local reward_generation
    return Async.create_promise(function(resolve)
        self.player:initiate_encounter(encounter_path, data, function(enriched_data)
            local prepared
            prepared, reward_generation = self:prepare_invincibility(encounter_path, enriched_data)
            return prepared
        end).and_then(function(results)
            if not self:is_active() or (type(results) == "table" and results.cancelled) then
                resolve(cancelled_battle(self))
                return
            end
            -- Exit/disconnect fallbacks may have no health, emotion, or reason.
            -- Never replace stored HP with nil or silently award a victory.
            if type(results) ~= "table" then
                results = { reason = BattleReason.DRAW, missing_battle_results = true }
            end
            local previous_health = self.health
            local reported_health = tonumber(results.health)
            if reported_health and reported_health == reported_health
                and reported_health ~= math.huge and reported_health ~= -math.huge then
                self.health = math.max(0, math.min(reported_health, self.max_health))
            end
            results.health = self.health
            if not sync_hp(self) then
                self.health = previous_health
                resolve(cancelled_battle(self))
                return
            end
            if results.emotion ~= nil then
                Net.set_player_emotion(self.player.id, results.emotion)
            end

            self:consume_invincibility(reward_generation, results)
            local reason = tonumber(results.reason)
            if stats_indicate_panic(results) then
                local health_before_penalty = self.health
                if self.health > 0 then
                    self:hurt(PANIC_HP_PENALTY)
                end
                if self.health == 0 then
                    self:paralyze()
                end
                results.success = false
                local exit_message = reason == BattleReason.RUN and "Ran away!" or "Panicked out!"
                self.player:say_with_mug(
                    exit_message .. "\nLiberation failed. (-" ..
                    tostring(PANIC_HP_PENALTY) .. " HP)"
                )
                log:info_data("Player ran or panicked out of battle", {
                    base_area_id = self.instance.base_area_id,
                    instance_area_id = self.instance.area_id,
                    player_id = self.player.id,
                    reason = reason,
                    turns = results.turns,
                    health_before_penalty = health_before_penalty,
                    health_after_penalty = self.health,
                    penalty_hp = PANIC_HP_PENALTY,
                })
                resolve(results)
                return
            end

            if self.health == 0 then
                self:paralyze()
            end

            -- A panel is liberated only for the explicit WIN reason. A draw,
            -- loss, or missing/unknown reason must fail even if no surviving
            -- enemy-health entries were returned by the battle engine.
            results.success = reason == BattleReason.WIN
                and results.ran ~= true
                and not results.missing_battle_results
            if not results.success then
                self.player:say_with_mug("Oh, no!\nLiberation failed!")
            end
            resolve(results)
        end)
    end)
end

function PlayerSession:heal(amount)
    if not self:is_active() then return settled() end
    local previous_health = self.health
    self.health = math.min(math.ceil(self.health + amount), self.max_health)
    if not sync_hp(self) then
        self.health = previous_health
        return settled()
    end
    if previous_health < self.health then
        log:debug_data("Player healed", {
            base_area_id = self.instance.base_area_id,
            instance_area_id = self.instance.area_id,
            player_id = self.player.id,
            amount = amount,
            previous_health = previous_health,
            health = self.health,
        })
        return RecoverEffect:new(self.player.id):remove()
    else
        return Async.create_promise(function(resolve) resolve() end)
    end
end

local function is_guardable_attacker(attacker)
    return type(attacker) == "table"
        and (attacker.is_boss == true or attacker.is_special_encounter == true)
end

local function guard_is_covering_target(instance, target_session)
    local target = target_session and target_session.player
    if not target then return false end

    local target_x = math.floor(target.x)
    local target_y = math.floor(target.y)

    for _, guard_session in pairs(instance.player_sessions or {}) do
        if guard_session.health > 0
            and guard_session.ability
            and guard_session.ability.name == "Guard" then
            local guard_player = guard_session.player
            if guard_player and guard_player.z == target.z then
                local distance_x = math.abs(math.floor(guard_player.x) - target_x)
                local distance_y = math.abs(math.floor(guard_player.y) - target_y)
                if math.max(distance_x, distance_y) <= GUARD_RANGE_TILES then
                    return true, guard_session
                end
            end
        end
    end

    return false
end

function PlayerSession:hurt(amount, attacker)
    if not self:is_active() then return end
    if self.invincible or self.health == 0 or amount <= 0 then return end

    -- Guard only negates damage caused by boss and special-encounter enemies.
    -- Check at the point damage is applied so every supported attack path gets
    -- the same protection, including attacks aimed at the Guard user.
    if is_guardable_attacker(attacker) then
        local guarded, guard_session = guard_is_covering_target(self.instance, self)
        if guarded then
            log:debug_data("Guard blocked enemy damage", {
                base_area_id = self.instance.base_area_id,
                instance_area_id = self.instance.area_id,
                player_id = self.player.id,
                guard_player_id = guard_session.player.id,
                attacker = tostring(attacker.battle_name or attacker.name or "Enemy"),
                attacker_is_boss = attacker.is_boss == true,
                attacker_is_special_encounter = attacker.is_special_encounter == true,
                range_tiles = GUARD_RANGE_TILES,
                amount_blocked = amount,
            })
            return
        end
    end

    Net.play_sound_for_player(self.player.id, "/server/assets/ezlibs-custom/nebulous-liberations/sound effects/hurt.ogg")
    local previous_health = self.health
    self.health = math.max(math.ceil(self.health - amount), 0)
    if not sync_hp(self) then self.health = previous_health; return end
    log:debug_data("Player hurt", {
        base_area_id = self.instance.base_area_id,
        instance_area_id = self.instance.area_id,
        player_id = self.player.id,
        amount = amount,
        health = self.health,
        paralyzed = self.health == 0,
    })
    if self.health == 0 then
        Async.sleep(1).and_then(function()
            if self.health == 0 then self:paralyze() end
        end)
    end
end

function PlayerSession:paralyze()
    if not self:is_active() then return end
    -- A KO is not a paralysis trap, even if the victim was already stunned.
    if self.health == 0 then self.is_trapped = false end
    if self.paralyze_effect then return end
    self.paralyze_counter = 2
    self.paralyze_effect = ParalyzeEffect:new(self.player.id)
    self.is_trapped = self.health > 0
    log:info_data("Player paralyzed", {
        base_area_id = self.instance.base_area_id,
        instance_area_id = self.instance.area_id,
        player_id = self.player.id,
        paralyze_counter = self.paralyze_counter,
    })
end

function PlayerSession:heal_pass_amount()
    return self:heal(self.max_health / 2)
end

function PlayerSession:pass_turn()
    if not self:is_active() then return end
    log:info_data("Player passed turn", {
        base_area_id = self.instance.base_area_id,
        instance_area_id = self.instance.area_id,
        player_id = self.player.id,
        health = self.health,
        max_health = self.max_health,
        phase = self.instance.phase,
    })
    self:heal_pass_amount().and_then(function()
        self:complete_turn()
    end)
end

function PlayerSession:complete_turn()
    if not self:is_active() or self.completed_turn then return end
    self.completed_turn = true
    self.selection:clear()
    PlayerControl.acquire_capture(self.player.id, "liberation:turn")
    self:emote_state()
    self.instance.ready_count = self.instance.ready_count + 1
    log:info_data("Player turn complete", {
        base_area_id = self.instance.base_area_id,
        instance_area_id = self.instance.area_id,
        player_id = self.player.id,
        phase = self.instance.phase,
        health = self.health,
        ready_count = self.instance.ready_count,
        player_count = #self.instance.players,
    })
    if self.instance.ready_count < #self.instance.players then
        Net.unlock_player_camera(self.player.id)
    end
end

function PlayerSession:give_turn()
    if not self:is_active() then return end
    -- Reset readiness before a paralyzed player automatically completes
    -- this new turn; duplicate completion of the previous turn is blocked.
    self.completed_turn = false
    local was_invincible = self.invincible
    self.invincible = false
    -- Update the overworld emote when the unused phase-limited reward expires.
    if was_invincible then
        self:emote_state()
        log:info_data("Unused invincibility expired at next phase", {
            player_id=self.player.id, phase=self.instance.phase,
            generation=self.invincibility_generation,
        })
        print("[EZFX][SERVER][EXPIRED]", tostring(self.player.id), "generation="..tostring(self.invincibility_generation))
    end
    -- An OW hit can defer its visual paralysis callback. Never hand a
    -- zero-HP player a playable turn while that callback is pending.
    if self.health == 0 and self.paralyze_counter == 0 then self:paralyze() end
    if self.paralyze_counter > 0 then
        self.paralyze_counter = self.paralyze_counter - 1
        if self.paralyze_counter > 0 then
            log:info_data("Player turn skipped (still paralyzed)", {
                base_area_id = self.instance.base_area_id,
                instance_area_id = self.instance.area_id,
                player_id = self.player.id,
                paralyze_counter = self.paralyze_counter,
            })
            self:complete_turn()
            return
        end
        if self.health == 0 then
            local ally_alive = false
            for _, ally in pairs(self.instance.player_sessions) do
                if ally ~= self and ally.health > 0 and ally:is_active() then
                    ally_alive = true
                    break
                end
            end
            if ally_alive then self:heal_pass_amount() end
            if self.health == 0 then
                -- Keep the downed state if the entire side is defeated or HP
                -- sync failed. Mission-wide defeat rules take precedence.
                self.paralyze_counter = 1
                self:complete_turn()
                return
            end
        elseif not self.is_trapped then
            self:heal_pass_amount()
        end
        if self.paralyze_effect then self.paralyze_effect:remove() end
        self.paralyze_effect = nil
        self.is_trapped = false
    end
    self.completed_turn = false
    log:info_data("Player turn start", {
        base_area_id = self.instance.base_area_id,
        instance_area_id = self.instance.area_id,
        player_id = self.player.id,
        phase = self.instance.phase,
        health = self.health,
        order_points = self.instance.order_points,
    })
    PlayerControl.release_capture(self.player.id, "liberation:turn")
end

function PlayerSession:find_matching_gates()
    local gates = {}
    local selection = self.selection
    for i = 1, #selection:get_panels() do
        for j = 1, #self.instance.panel_gates do
            local check_selection = selection:get_panels()[i]
            local check_gate = self.instance.panel_gates[j]
            local selected_key = normalize_identifier(
                check_selection.custom_properties[Constants.CustomProperties.GateKey]
            )
            local gate_key = normalize_identifier(
                check_gate.custom_properties[Constants.CustomProperties.GateKey]
            )
            if selected_key ~= nil and gate_key ~= nil and selected_key == gate_key then
                table.insert(gates, check_gate)
            end
        end
    end
    return gates
end

function PlayerSession:find_gate_points(id)
    local points = {}
    for i = 1, #self.instance.points_of_interest do
        local point = self.instance.points_of_interest[i]
        local point_gate_id = normalize_identifier(
            point.custom_properties[Constants.CustomProperties.GateID]
        )
        if point_gate_id ~= nil and point_gate_id == normalize_identifier(id) then
            table.insert(points, point)
        end
    end
    return points
end

function PlayerSession:find_closest_guardian()
    local closest_guardian
    local closest_distance = math.huge
    for _, enemy in ipairs(self.instance.enemies) do
        if enemy.is_boss then goto continue end
        local distance = EnemyHelpers.chebyshev_tile_distance(enemy, self.player.x, self.player.y)
        if distance < closest_distance then
            closest_distance = distance
            closest_guardian = enemy
        end
        ::continue::
    end
    return closest_guardian
end

function PlayerSession:liberate_panels(panels, results)
    local co = coroutine.create(function()
        Async.await(Async.sleep(1))
        if not self:is_active() then return end
        local msg
        if results and tonumber(results.reason) == 1 and results.turns == 1 and not results.ran then
            msg = "One turn liberation!"
        else
            msg = "Yeah!\nI liberated it!"
        end
        log:info_data("liberate_panels: waiting for message dismissal before loot", {
            base_area_id = self.instance.base_area_id,
            instance_area_id = self.instance.area_id,
            player_id = self.player.id,
            panel_count = #panels,
            turns = results and results.turns,
            ran = results and results.ran,
            message = msg,
        })
        -- Keep the reward sequence behind the textbox response. This prevents
        -- the loot camera sequence from taking over while this message is open.
        Async.await(self.player:message_with_mug(msg))
        log:info_data("liberate_panels: message dismissed; proceeding to loot", {
            base_area_id = self.instance.base_area_id,
            instance_area_id = self.instance.area_id,
            player_id = self.player.id,
        })
    end)
    return Async.promisify(co)
end

function PlayerSession:get_cash(panel, destroy_items)
    local co = coroutine.create(function()
        if not self:is_active() then return end
        if self.get_monies then
            if destroy_items ~= true then
                local cash = Net.get_player_money(self.player.id)
                local bonus = 100
                if panel.custom_properties[Constants.CustomProperties.Money] then
                    bonus = tonumber(panel.custom_properties[Constants.CustomProperties.Money])
                end
                log:info_data("Player found money", {
                    base_area_id = self.instance.base_area_id,
                    instance_area_id = self.instance.area_id,
                    player_id = self.player.id,
                    bonus = bonus,
                    panel_x = panel.x,
                    panel_y = panel.y,
                })
                Async.await(self.player:message_with_mug("Obtained $" .. tostring(bonus) .. "!"))
                if not self:is_active() then return end
                Net.set_player_money(self.player.id, cash + bonus)
                ezmemory.set_player_money(self.player.id, Net.get_player_money(self.player.id))
            end
            self.get_monies = false
        end
    end)
    return Async.promisify(co)
end

function PlayerSession:loot_panels(panels, remove_traps, destroy_items)
    local co = coroutine.create(function()
        for _, panel in ipairs(panels) do
            if not self:is_active() then return end
            log:debug_data("loot_panels: processing panel", {
                base_area_id = self.instance.base_area_id,
                instance_area_id = self.instance.area_id,
                player_id = self.player.id,
                panel_type = panel.type,
                panel_x = panel.x,
                panel_y = panel.y,
                has_loot = panel.loot ~= nil,
            })
            if panel.loot then
                Async.await(Loot.loot_item_panel(self.instance, self, panel, destroy_items))
                if not self:is_active() then return end
                Async.await(self:get_cash(panel, destroy_items))
            elseif panel.type == Constants.PanelTypes.TrapPanel then
                local slide_time = .1
                local spawn_x = math.floor(panel.x) + .5
                local spawn_y = math.floor(panel.y) + .5
                local spawn_z = panel.z
                PlayerControl.acquire_capture(self.player.id, "liberation:player-camera")
                Net.slide_player_camera(self.player.id, spawn_x, spawn_y, spawn_z, slide_time)
                Async.await(Async.sleep(slide_time))
                if not self:is_active() then return end
                PlayerControl.release_capture(self.player.id, "liberation:player-camera")
                if remove_traps then
                    log:info_data("Player removed trap", {
                        base_area_id = self.instance.base_area_id,
                        instance_area_id = self.instance.area_id,
                        player_id = self.player.id,
                        panel_x = panel.x,
                        panel_y = panel.y,
                    })
                    self.player:say_with_mug("I found a trap! It's been removed.")
                elseif is_enabled(panel.custom_properties[Constants.CustomProperties.DamageTrap]) then
                    if panel.custom_properties[Constants.CustomProperties.TrapMessage] then
                        self.player:say_with_mug(panel.custom_properties[Constants.CustomProperties.TrapMessage])
                    else
                        self.player:say_with_mug("Ah! A damage trap!")
                    end
                    log:info_data("Player triggered damage trap", {
                        base_area_id = self.instance.base_area_id,
                        instance_area_id = self.instance.area_id,
                        player_id = self.player.id,
                        damage = tonumber(panel.custom_properties[Constants.CustomProperties.DamageDealt]),
                        panel_x = panel.x,
                        panel_y = panel.y,
                    })
                    self:hurt(tonumber(panel.custom_properties[Constants.CustomProperties.DamageDealt]))
                elseif is_enabled(panel.custom_properties[Constants.CustomProperties.StunTrap]) then
                    if panel.custom_properties[Constants.CustomProperties.TrapMessage] then
                        self.player:say_with_mug(panel.custom_properties[Constants.CustomProperties.TrapMessage])
                    else
                        self.player:say_with_mug("Ah! A paralysis trap!")
                    end
                    log:info_data("Player triggered paralysis trap", {
                        base_area_id = self.instance.base_area_id,
                        instance_area_id = self.instance.area_id,
                        player_id = self.player.id,
                        panel_x = panel.x,
                        panel_y = panel.y,
                    })
                    self:paralyze()
                end
            end
            if not self:is_active() then return end
            self.instance:remove_panel(panel)
        end
        if self:is_active() then self.selection:clear() end
        log:debug_data("loot_panels: completed", {
            base_area_id = self.instance.base_area_id,
            instance_area_id = self.instance.area_id,
            player_id = self.player.id,
            panel_count = #panels,
        })
    end)
    return Async.promisify(co)
end

function PlayerSession:liberate_and_loot_panels(panels, results, remove_traps, destroy_items)
    return Async.create_promise(function(resolve)
        self:liberate_panels(panels, results).and_then(function()
            if not self:is_active() then resolve(); return end
            self:loot_panels(panels, remove_traps, destroy_items).and_then(resolve)
        end)
    end)
end

function PlayerSession:handle_disconnect()
    if self.disconnected then return end
    self.disconnected = true
    -- Mark cancelled before touching UI; cleanup itself can trigger listeners.
    local cleared, clear_error = pcall(self.selection.clear, self.selection)
    if not cleared then log:warn_data("Selection cleanup failed", {player_id=self.player.id,error=tostring(clear_error)}) end
    if self.completed_turn then
        self.instance.ready_count = math.max(0, self.instance.ready_count - 1)
    end
    if self.paralyze_effect then
        pcall(self.paralyze_effect.remove, self.paralyze_effect)
        self.paralyze_effect = nil
    end
    log:info_data("Player session disconnect cleanup", {
        base_area_id = self.instance.base_area_id,
        instance_area_id = self.instance.area_id,
        player_id = self.player.id,
        completed_turn = self.completed_turn,
        ready_count = self.instance.ready_count,
    })
end

return PlayerSession