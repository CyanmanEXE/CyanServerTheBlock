local EzLobby = require("scripts/activityAPI/lobby")
local eznpcs = require('scripts/ezlibs-scripts/eznpcs/eznpcs')
local ezmemory = require('scripts/ezlibs-scripts/ezmemory')
local ezmystery = require('scripts/ezlibs-scripts/ezmystery')
local ezweather = require('scripts/ezlibs-scripts/ezweather')
local ezwarps = require('scripts/ezlibs-scripts/ezwarps/main')
local ezencounters = require('scripts/ezlibs-scripts/ezencounters/main')
local helpers = require('scripts/ezlibs-scripts/helpers')
local LibPlugin = require('scripts/ezlibs-custom/nebulous-liberations/main')



local sfx = {
    hurt = '/server/assets/ezlibs-assets/sfx/hurt.ogg',
    item_get = '/server/assets/ezlibs-assets/sfx/item_get.ogg',
    recover = '/server/assets/ezlibs-assets/sfx/recover.ogg',
    card_error = '/server/assets/ezlibs-assets/ezfarms/card_error.ogg'
}


local function _encounter_result_flags(stats)
    local reason = tonumber(stats and stats.reason or 0) or 0
    local hp = tonumber(stats and (stats.health or stats.player_hp or stats.hp) or 0) or 0

    local ran, won, lost = false, false, false

    if reason == 1 then        -- battle won
        won = true
    elseif reason == 2 then    -- battle lost
        lost = true
    elseif reason == 3 then    -- ran with L
        ran = true
    elseif reason == 4 then    -- ESC / dev escape
        ran = true
    else
        -- backwards compatibility with older builds
        ran = stats and (stats.ran or stats.fled or stats.escape) or false
        if not ran then
            if hp > 0 then
                won = true
            else
                lost = true
            end
        end
    end

    return {
        reason = reason,
        hp = hp,
        ran = ran,
        won = won,
        lost = lost,
    }
end
local boss2 = {
    name="boss2",
    path="/server/assets/ezlibs-assets/ezencounters/ezencounters.zip",
    pet_exp=0,
    enemies={
        {name="HeelNavi",rank=1},
    },
    obstacles={
    },
    positions={
        {0,0,0,0,0,0},
        {0,0,0,0,1,0},
        {0,0,0,0,0,0},
    },
    obstacle_positions={
        {0,0,0,0,0,0},
        {0,0,0,0,0,0},
        {0,0,0,0,0,0},
    },
    player_positions={
        {0,0,0,0,0,0},
        {0,1,0,0,0,0},
        {0,0,0,0,0,0},
    },
    tiles={
        {1,1,1,1,1,1},
        {1,1,1,1,1,1},
        {1,1,1,1,1,1},
    },
    teams={
        {2,2,2,1,1,1},
        {2,2,2,1,1,1},
        {2,2,2,1,1,1},
    },
}

local event1 = {
    name="Heel1",
    action=function (npc,player_id,dialogue,relay_object)
        return async(function()
          eznpcs.prepare_battle_exit_wait(player_id)
          local stats = await(ezencounters.begin_encounter(player_id, boss2))
          if not stats or stats.missing_battle_results then
              eznpcs.cancel_battle_exit_wait(player_id)
              await(Async.message_player(player_id, "The battle is unavailable right now."))
              return
          end
          local exit_results = await(eznpcs.wait_for_battle_exit(player_id))
          if exit_results then for k,v in pairs(exit_results) do stats[k] = v end end
          local flags = _encounter_result_flags(stats)

          if flags.ran or flags.lost then
              return dialogue.custom_properties["Battle Lost"]
          else
              return dialogue.custom_properties["Battle Won"]
          end
        end)
    end
}
eznpcs.add_event(event1)

--[[local event1 = {
    name="Heel1",
    action=function (npc,player_id,dialogue,relay_object)
        return async(function()
        EzLobby.initiate_encounter(player_id, "/server/assets/bosses/com_louise_mob_HeelNavi.zip",nil,{native=true})
        return dialogue.custom_properties["Next 1"]
    end)
end
}

eznpcs.add_event(event1)]]--


local event2 = {
    name="Clown1",
    action=function (npc,player_id,dialogue,relay_object)
        return async(function()
        EzLobby.initiate_encounter(player_id, "/server/assets/bosses/com_louise_CircusMan.zip",nil,{native=true})
        return dialogue.custom_properties["Next 1"]
    end)
end
}

local liberation_item_list = {
	{n="HeroSwrd",d="A Hero Sword Chip. Use it in Liberations!"},
	{n="WideSwrd",d="A Wide Sword Chip. Use it in Liberations!"},
	{n="OldSaber",d="A Saber projection hilt, scarred with age. Use it in Liberations!"},
	{n="Guard",d="A  Guards you and your teammates!"},
    --{n="HevyShld",d="A heavy shield, great for defense. Use it in Liberations!"},
	{n="HexSickle",d="A wicked scythe which cleaves most anything. Use it in Liberations!"},
	{n="NumGadgt",d="A gadget that's constantly calculating outcomes. Use it in Liberations!"},
	{n="GutsHamr",d="A hammer that takes guts to wield. Use it in Liberations!"},
	{n="ShdwShoe",d="Delicate shoes that let you walk on air. Wear them in Liberations!"},
	{n="CrosBmb",d="A hefty bomb to blow up panels in a plus shape. use it in Liberations!"},
	{n="Burner",d="A powerful fire blast to burn up what stands in your way. use it in Liberations!"},
	{n="Blaster",d="A well rounded buster that fires in a T shape. use it in Liberations!"},
	{n="Bazooka",d="A  destructive and powerful weapon. use it in Liberations!"}
}

local RematchProgEvent ={
	name = "Refight Liberation",
	action = function(npc, player_id, dialogue, relay_object)
		return async(function()
			return LibPlugin.start_game_for_player(player_id, dialogue.custom_properties["Liberation Map"])
		end)
	end
}

local GrantLiberationAbility = {
    name = "Grant Liberation Mission Ability",
    action = function(npc, player_id, dialogue, relay_object)
        return async(function()
            local id = dialogue and dialogue.custom_properties and dialogue.custom_properties["Ability Item"]
            if type(id) ~= "string" or id == "" then return end
            local Shop = require("scripts/ezlibs-custom/nebulous-liberations/liberations/ability_shop")
            if Shop.is_supported(id) then
                local ok, err = Shop.grant(player_id, id)
                if not ok then
                    print("[Liberation Ability] Legacy grant failed: " .. tostring(err))
                end
            else
                -- Preserve the historical item-awarding behavior for aliases
                -- whose Liberation action is not implemented in this snapshot.
                for _, item in ipairs(liberation_item_list) do
                    ezmemory.create_or_update_item(item.n, item.d, true)
                    local n = ezmemory.count_player_item(player_id, item.n)
                    if n > 0 then ezmemory.remove_player_item(player_id, item.n, n) end
                end
                ezmemory.give_player_item(player_id, id, 1)
                local normalized = Shop.unlock(player_id, id)
                if not normalized then
                    print("[Liberation Ability] Legacy ability not in Gold Prog catalog: " .. tostring(id))
                end
            end
        end)
    end
}

-- Revive the authored virologist dialogue. The encounter archive was
-- referenced by the original event but is not bundled with scripts/areas.
local VIROLOGIST_PATH = "/server/assets/encounters/VirologistData.zip"
local VIROLOGIST_KEY = "ACDC2Virologist"
local VirologistDateCheck = {
    name = "Virologist Timer Check",
    action = function(npc, player_id, dialogue)
        return async(function()
            local memory = ezmemory.get_player_memory(helpers.get_safe_player_secret(player_id))
            local ready_at = tonumber((memory.quest_data or {})[VIROLOGIST_KEY]) or 0
            if os.time() < ready_at then
                local mug = eznpcs.get_dialogue_mugshot(npc, player_id, dialogue)
                await(Async.message_player(player_id, "I'm sorry, I'm still studying the data. Please come back later.", mug.texture_path, mug.animation_path))
                return
            end
            return dialogue.custom_properties["Next 1"]
        end)
    end
}
local VirologistAssistance = {
    name = "Virologist Battle",
    action = function(npc, player_id, dialogue)
        return async(function()
            local mug = eznpcs.get_dialogue_mugshot(npc, player_id, dialogue)
            local text = dialogue.custom_properties["Text 1"]
            if text and text ~= "" then await(Async.message_player(player_id, text, mug.texture_path, mug.animation_path)) end
            local exists = not Net.has_asset or Net.has_asset(VIROLOGIST_PATH)
            if not exists then
                await(Async.message_player(player_id, "My research encounter is unavailable right now.", mug.texture_path, mug.animation_path))
                return
            end
            eznpcs.prepare_battle_exit_wait(player_id)
            local started,promise=EzLobby.initiate_encounter(player_id,VIROLOGIST_PATH,{})
            if not started then
                eznpcs.cancel_battle_exit_wait(player_id)
                if EzLobby.can_start_battle(player_id) then
                    await(Async.message_player(player_id, "My research encounter is unavailable right now.", mug.texture_path, mug.animation_path))
                end
                return
            end
            local stats = await(promise)
            if not stats or stats.missing_battle_results then
                eznpcs.cancel_battle_exit_wait(player_id)
                return
            end
            local exit_results = await(eznpcs.wait_for_battle_exit(player_id))
            if exit_results then for k,v in pairs(exit_results) do stats[k] = v end end
            local result = _encounter_result_flags(stats)
            if result.ran or not Net.is_player(player_id) then return end
            local secret = helpers.get_safe_player_secret(player_id)
            local memory = ezmemory.get_player_memory(secret)
            memory.quest_data = memory.quest_data or {}
            memory.quest_data[VIROLOGIST_KEY] = os.time() + (result.won and 86400 or 3600)
            ezmemory.save_player_memory(secret)
            Net.set_player_health(player_id, Net.get_player_max_health(player_id))
            if result.won then
                await(Async.message_player(player_id, "Most informative! Thank you.", mug.texture_path, mug.animation_path))
                ezmemory.spend_player_money(player_id, -500)
                await(Async.message_player(player_id, "Got $500!"))
                await(Async.message_player(player_id, "I need to study this data. Could you give me 24 hours?", mug.texture_path, mug.animation_path))
            else
                await(Async.message_player(player_id, "That was too close! Please come back in an hour.", mug.texture_path, mug.animation_path))
            end
        end)
    end
}

local Steal_Money = {
    name = "Steal Money",
    action = function(npc, player_id, dialogue)
        return async(function()
            if ezmemory.spend_player_money(player_id, 999) then
                await(Async.message_player(player_id, "Your money was taken!"))
				print("AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA")
                return dialogue.custom_properties["Next 1"]
				else
                return dialogue.custom_properties["No Money"]
			end
        end)
    end
}
eznpcs.add_event(Steal_Money)

local gift_zenny = {
    name = "Gift Monies",
    action = function(npc, player_id, dialogue)
        return async(function()
            local zenny_amount = tonumber(dialogue.custom_properties["Amount"])
            if not zenny_amount or zenny_amount <= 0 then return end
            ezmemory.spend_player_money(player_id, -zenny_amount)
            Net.play_sound_for_player(player_id, sfx.item_get)
            await(Async.message_player(player_id, "Got " .. zenny_amount .. "$!"))
            return dialogue.custom_properties["Next 1"]
        end)
    end
}
eznpcs.add_event(gift_zenny)
local event_snow = {
    name = "Snow",
    action = function(npc, player_id, dialogue, relay_object)
        return async(function()
            local area_id = Net.get_player_area(player_id)
            ezweather.start_snow_in_area(area_id)
            return dialogue.custom_properties["Next 1"]
        end)
    end
}
eznpcs.add_event(event_snow)

local event1 = {
    name = "Punch",
    action = function(npc, player_id, dialogue, relay_object)
        return async(function()
            local player_mugshot = Net.get_player_mugshot(player_id)
            local next_dialogues = helpers.extract_numbered_properties(dialogue,"Next ")
            Net.play_sound_for_player(player_id, sfx.hurt)
            await(Async.message_player(player_id, "Bruh!", player_mugshot.texture_path, player_mugshot.animation_path))
            return first_value_from_table(next_dialogues)
        end)
    end
}

--[[local event5 = {
    name = "heelsus",
    action = function(npc, player_id, dialogue, relay_object)
        return async(function()
            local player_mugshot = Net.get_player_mugshot(player_id)
            local next_dialogues = helpers.extract_numbered_properties(dialogue,"Next ")
            
            await(Async.message_player(player_id, "Guess that's it... I should report back!", player_mugshot.texture_path, player_mugshot.animation_path))
            return first_value_from_table(next_dialogues)
        end)
    end
}
eznpcs.add_event(event5)]]--





eznpcs.add_event(event1)
eznpcs.add_event(VirologistDateCheck)
eznpcs.add_event(VirologistAssistance)
eznpcs.add_event(GrantLiberationAbility)
eznpcs.add_event(event2)
eznpcs.add_event(RematchProgEvent)

-- Register the dedicated Gold Prog shop event without changing legacy quiz-grant behavior.
local LiberationAbilityShop = require(
    "scripts/ezlibs-custom/nebulous-liberations/liberations/ability_shop")
LiberationAbilityShop.register(eznpcs)
