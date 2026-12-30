local Profiles=require("scripts/ezlibs-custom/nebulous-liberations/liberations/combat_profiles")
-- generate-ezlibs-tiled.lua
-- Generates three artifacts from a single source of truth:
--
--   ezlibs-tiled-types.json    — Tiled project types (unchanged shape;
--                                 metadata fields are stripped so Tiled
--                                 doesn't see anything it might reject).
--   ezlibs-tiled-schema.lua    — Runtime schema including category/required/
--                                 description/dependsOn metadata, consumed by
--                                 tiled_utils.validate_properties.
--   ezlibs-tiled-reference.md  — Map-maker reference generated from the same
--                                 metadata, grouped by category, with a
--                                 conditional-properties section per class.
--
-- Run with: lua generate-ezlibs-tiled.lua [output_path_for_types_json]

local json = require('scripts/ezlibs-scripts/json')

-- ----------------------------------------------------------------------
-- Enums
local Enums = {
    Direction = {
        type = "string",
        values = {"Up", "Down", "Left", "Right", "Up Left", "Up Right", "Down Left", "Down Right"}
    },
    MysteryType = {
        type = "string",
        values = {"keyitem", "item", "money", "random", "quiz", "fragments", "tokens", "encounter"}
    },
    WaypointType = {
        type = "string",
        values = {"first", "random", "before", "after"}
    },
    DialogueType = {
        type = "string",
        values = {"first", "question", "quiz", "random", "itemcheck", "before", "after",
                  "shop", "password", "quest_switch", "quest_event", "item", "email",
                  "questcheck", "battle_npc", "encounter_chain"}
    },
    ItemType = {
        type = "string",
        values = {"item", "keyitem", "money", "fragments", "tokens"}
    },
    CurrencyType = {
        type = "string",
        values = {"money", "fragments", "tokens"}
    },
    QuizFailAction = {
        type = "string",
        values = {"retry", "hide_once", "hide_temp", "explode"}
    },
    TriggerShape = {
        type = "string",
        values = {"rect", "ellipse"}
    },
    ButtonBehavior = {
        type = "string",
        values = {"Pressure Plate", "One-Time", "Toggle", "Custom", "Timed"}
    },
    KeyType = {
        type = "string",
        values = {"money", "fragments", "tokens", "item", "bossgate",
                  "navi_name", "navi_element", "navi_list"}
    },
    ButtonChainType = {
        type = "string",
        values = {"Any", "Exclusive"}
    },
    ButtonGroupMode = {
        type = "string",
        values = {"all_active", "any_active", "combination"}
    },
    ButtonComboMode = {
        type = "string",
        values = {"Inclusive", "Exclusive"}
    },
    ButtonEffectEvent = {
        type = "string",
        values = {"activated", "deactivated"}
    },
    ButtonGroupEvent = {
        type = "string",
        values = {"completed", "incomplete"}
    },
    ButtonEffectAction = {
        type = "string",
        values = {"activate", "deactivate", "toggle", "reset"}
    },
    CompressionMode = {
        type = "string",
        values = {"Compress", "Normalize", "Enlarge"}
    },
    SizeModeScope = {
        type = "string",
        values = {"Player", "Area Wide"}
    },
    NaviElement = {
        type = "string",
        values = {"None", "Fire", "Aqua", "Elec", "Wood", "Sword",
                  "Break", "Cursor", "Wind", "Summon", "Plus"}
    },
    CutsceneStepType = {
        type = "string",
        values = {"Wait", "Move Actor", "Set Pose", "Show Message",
                  "Ask Quiz", "Prompt Player", "Play Sound",
                  "Fade Camera", "Move Camera", "Emit Event"}
    },
    NPCSpawnMode = {
        type = "string",
        values = {"Once", "Interval"}
    },
    BossSpawnMode = {
        type = "string",
        values = {"Immediate", "On Dark Hole Cleared", "Manual", "After Boss Defeated"}
    },
    BossRequirementType = {
        type = "string",
        values = {"All", "Any"}
    },

    -- Liberation configuration selectors. These are authored here so future
    -- schema regeneration retains the selectable options.
    LiberationEncounterMode = {
        type = "string",
        values = {"Auto", "Fixed", "Pool", "Category"}
    },
    LiberationEncounterCategory = {
        type = "string",
        values = {"Auto", "encounters", "special_encounters", "bosses"}
    },
    LiberationEnemyCategory = {
        type = "string",
        values = {"All", "Dark Hole", "Buffed Virus", "Boss"}
    },
    LiberationMovementStyle = {
        type = "string", values = {"Auto", "Warp"}
    },
    -- Matching is safe for composite encounters; All is an explicit opt-in.
    LiberationBattleScaleScope = {
        type = "string",
        values = {"Auto", "Matching", "All"}
    },
}

-- ----------------------------------------------------------------------
for name,values in pairs(Profiles.enums) do Enums[name]={type="string",values=values} end
local function prop(name, typ, default, enumName)
    local p = { name = name, type = typ, value = default }
    if enumName then
        p.propertyType = enumName
    end
    return p
end

-- ----------------------------------------------------------------------
-- Placed panel classes expose only their own behavior and object references.
-- Reusable combat modifiers and encounter selection live on standalone objects.
-- Numbered Boss ID 2..9 / Name 1..9 / Weight 1..9 are OPTIONAL custom
-- properties created manually in Tiled; they are intentionally not declared.
local function dark_hole_members()
    return {
        prop("Direction", "string", "Down", "Direction"),
        prop("Boss ID 1", "string", ""),
        prop("Bot Config", "object", 0),
        prop("OW Encounter Config", "object", 0),
        prop("Liberation Encounter Config", "object", 0),
    }
end

local function bot_config_members()
    return {
        prop("Spawns", "string", ""),
        prop("Max HP", "int", 0),
        prop("Starting HP", "int", 0),
        prop("Battle Rank", "int", 0),
        prop("Weather Condition", "string", "None", "LiberationWeather"),
        prop("Weather Trigger", "string", "Spawn", "LiberationWeatherTrigger"),
        prop("Weather Intensity", "string", "low", "LiberationWeatherIntensity"),
        prop("Weather Turns", "int", 1),
        prop("OW Windup State", "string", ""),
        prop("OW Hold State", "string", ""),
        prop("OW Hold Seconds", "float", 0),
        prop("Battle Effects", "string", ""),
        prop("OW Scale", "float", 0),
        prop("Battle Scale", "float", 0),
        prop("Battle Scale Scope", "string", "Auto", "LiberationBattleScaleScope"),
        prop("OW Attack Damage", "int", 0),
        prop("OW Damage Multiplier", "float", 0),
        prop("OW Defense Multiplier", "float", 0),
        prop("Battle Attack Multiplier", "float", 0),
        prop("Battle Defense Multiplier", "float", 0),
        prop("OW Targeting", "string", "Auto", "LiberationTargeting"),
        prop("Attack Selection", "string", "First Valid", "LiberationAttackCycle"),
        prop("Attack 1", "object", 0),
        prop("Attack 2", "object", 0),
        prop("Attack 3", "object", 0),
        prop("Attack 4", "object", 0),
        prop("Attack 5", "object", 0),
        prop("Attack 6", "object", 0),
        prop("Attack 7", "object", 0),
        prop("Attack 8", "object", 0),
        prop("Attack 9", "object", 0),
        prop("AI Type", "string", "Auto", "LiberationAIType"),
        prop("OW Attack Shape", "string", "Auto", "LiberationAttackShape"),
        prop("OW Attack Range", "int", 0),
        prop("OW Movement Mode", "string", "Auto", "LiberationMovementMode"),
        prop("OW Movement Style", "string", "Warp", "LiberationMovementStyle"),
        prop("OW Movement Tiles", "int", -1),
        prop("OW Telegraph Seconds", "float", 0),
        prop("OW Windup Seconds", "float", 0),
        prop("OW Step Seconds", "float", 0),
        prop("Heal Percent Per Turn", "float", -1),
        prop("Heal Flat Per Turn", "float", -1),
    }
end

local function encounter_config_members()
    return {
        prop("Encounter Mode", "string", "Auto", "LiberationEncounterMode"),
        prop("Encounter Category", "string", "Auto", "LiberationEncounterCategory"),
        prop("Encounter Name", "string", ""),
        prop("Encounter Pool", "object", 0),
        prop("Base Area","string",""),prop("Modifier","object",0),
        prop("Effects","object",0),prop("Rewards","object",0),
        -- Add optional Name # / Weight # properties directly in Tiled.
    }
end

-- Object types
local object_types = {
    {
        name = "Checkpoint",
        color = "#ffaa00",
        members = {
            prop("Password", "string", ""),
            prop("Key Type", "string", "money", "KeyType"),
            prop("Key Item Name", "string", ""),
            prop("Required Keys", "number", 1),
            prop("Consume", "bool", false),
            prop("Once", "bool", false),
            prop("Unlocking Asset Name", "string", "bn5cubegreen"),
            prop("Unlocking Animation Time", "number", 0),
            prop("Unlocking Sound Path", "string", "/server/assets/ezlibs-assets/sfx/panel_change.ogg"),
            prop("Skip Prompt", "bool", false),
            prop("Description", "string", "It's a Security Cube"),
            prop("Unlocked Message", "string", "The Security Cube was unlocked!"),
            prop("Unlock Failed Message", "string", "You were unable to unlock the Security Cube"),
            prop("Navi Name", "string", ""),
            prop("Navi Element", "string", "", "NaviElement"),
            prop("Navi 1", "string", ""),
            prop("Navi 2", "string", ""),
            prop("Navi 3", "string", ""),
            prop("Navi 4", "string", ""),
            prop("Navi 5", "string", ""),
            prop("Navi 6", "string", ""),
            prop("Navi 7", "string", ""),
            prop("Navi 8", "string", ""),
            prop("Navi 9", "string", ""),
            prop("Navi 10", "string", ""),
        }
    },
    {
        name = "Mystery Data",
        color = "#00aaff",
        members = {
            prop("Locked", "bool", false),
            prop("Password Locked", "string", ""),
            prop("Once", "bool", false),
            prop("Type", "string", "item", "MysteryType"),
            prop("Name", "string", ""),
            prop("Description", "string", ""),
            prop("Amount", "number", 1),
            prop("Quiz List", "object", ""),
            prop("Failure Message", "string", ""),
            prop("On Fail", "string", "retry", "QuizFailAction"),
            prop("Explosion Count", "number", 3),
            prop("Reward Type", "string", "item", "ItemType"),
            prop("Reward Name", "string", ""),
            prop("Reward Amount", "number", 1),
            prop("Reward Description", "string", ""),
            prop("Cost Type", "string", "", "CurrencyType"),
            prop("Cost Amount", "number", 1),
            prop("Cost Failure Message", "string", ""),
            prop("Next 1", "object", ""),
            prop("Next 2", "object", ""),
            prop("Next 3", "object", ""),
            prop("Next 4", "object", ""),
            prop("Next 5", "object", ""),
            prop("Next 6", "object", ""),
            prop("Next 7", "object", ""),
            prop("Next 8", "object", ""),
            prop("Next 9", "object", ""),
            prop("Next 10", "object", ""),
        }
    },
    {
        name = "Quiz List",
        color = "#aa66cc",
        members = {
            prop("Next 1", "object", ""),
            prop("Next 2", "object", ""),
            prop("Next 3", "object", ""),
            prop("Next 4", "object", ""),
            prop("Next 5", "object", ""),
            prop("Next 6", "object", ""),
            prop("Next 7", "object", ""),
            prop("Next 8", "object", ""),
            prop("Next 9", "object", ""),
            prop("Next 10", "object", ""),
        }
    },
    {
        name = "Quiz Question",
        color = "#88aa44",
        members = {
            prop("Question", "string", ""),
            prop("Option 1", "string", ""),
            prop("Option 2", "string", ""),
            prop("Option 3", "string", ""),
            prop("Correct Answer", "number", 1),
        }
    },
    {
        name = "Location Trigger",
        color = "#88ff88",
        members = {
            prop("Event Name", "string", ""),
            prop("Name", "string", ""),
        }
    },
    {
        name = "Server Warp",
        color = "#ff8888",
        members = {
            prop("Incoming Data", "string", ""),
            prop("Direction", "string", "Down", "Direction"),
            prop("Warp In", "bool", false),
            prop("Arrival Animation", "string", ""),
            prop("Dont Teleport", "bool", false),
            prop("Address", "string", ""),
            prop("Port", "number", 0),
            prop("Data", "string", ""),
            prop("Warp Out", "bool", false),
        }
    },
    {
        name = "Custom Warp",
        color = "#ff8888",
        members = {
            prop("Incoming Data", "string", ""),
            prop("Direction", "string", "Down", "Direction"),
            prop("Warp In", "bool", false),
            prop("Arrival Animation", "string", ""),
            prop("Dont Teleport", "bool", false),
            prop("Target Area", "string", ""),
            prop("Target Object", "string", ""),
            prop("Leave Animation", "string", ""),
        }
    },
    {
        name = "Interact Warp",
        color = "#ff8888",
        members = {
            prop("Incoming Data", "string", ""),
            prop("Direction", "string", "Down", "Direction"),
            prop("Warp In", "bool", false),
            prop("Arrival Animation", "string", ""),
            prop("Dont Teleport", "bool", false),
            prop("Target Area", "string", ""),
            prop("Target Object", "string", ""),
            prop("Leave Animation", "string", ""),
        }
    },
    {
        name = "Radius Warp",
        color = "#ff8888",
        members = {
            prop("Incoming Data", "string", ""),
            prop("Direction", "string", "Down", "Direction"),
            prop("Warp In", "bool", false),
            prop("Arrival Animation", "string", ""),
            prop("Dont Teleport", "bool", false),
            prop("Activation Radius", "number", 1),
            prop("Target Area", "string", ""),
            prop("Target Object", "string", ""),
            prop("Leave Animation", "string", ""),
        }
    },
    {
        name = "NPC",
        color = "#aaaaaa",
        members = {
            prop("Direction", "string", "Down", "Direction"),
            prop("Asset Name", "string", ""),
            prop("Animation Name", "string", ""),
            prop("Mug Animation Name", "string", ""),
            prop("Dont Face Player", "bool", false),
            prop("First Dialogue", "object", ""),
            prop("Party Area", "bool", false),
            prop("Party Area Trigger", "object", 0),
            prop("Cutscene", "string", ""),
            prop("Next Waypoint 1", "object", ""),
            prop("Wait Time", "number", 0),
            prop("Waypoint Type", "string", "first", "WaypointType"),
            prop("Date", "string", ""),
            prop("Player Exclusive", "bool", false),
            prop("Quest NPC", "bool", false),
            prop("Quest Exclusive", "string", ""),
            prop("Quest State", "string", "active"),
            prop("Template Only", "bool", false),
        }
    },
    {
        name = "Liberation Ability Prog",
        color = "#d9ab35",
        members = {
            prop("Direction", "string", "Down", "Direction"),
            prop("Asset Name", "string", "prog-gold"),
            prop("Animation Name", "string", ""),
            prop("Mug Animation Name", "string", ""),
            prop("Dont Face Player", "bool", false),
            prop("Welcome Text", "string", ""),
            prop("Enable Costs", "bool", false),
            prop("Ability 1", "string", ""),
            prop("Ability 2", "string", ""),
            prop("Ability 3", "string", ""),
            prop("Ability 4", "string", ""),
            prop("Ability 5", "string", ""),
            prop("Ability 6", "string", ""),
            prop("Ability 7", "string", ""),
            prop("Ability 8", "string", ""),
            prop("Ability 9", "string", ""),
            prop("Ability 10", "string", ""),
            prop("Ability 11", "string", ""),
            prop("Ability 12", "string", ""),
            prop("Ability 13", "string", ""),

            prop("Cost 1", "int", 0),
            prop("Cost 2", "int", 0),
            prop("Cost 3", "int", 0),
            prop("Cost 4", "int", 0),
            prop("Cost 5", "int", 0),
            prop("Cost 6", "int", 0),
            prop("Cost 7", "int", 0),
            prop("Cost 8", "int", 0),
            prop("Cost 9", "int", 0),
            prop("Cost 10", "int", 0),
            prop("Cost 11", "int", 0),
            prop("Cost 12", "int", 0),

            prop("Cost 13", "int", 0),

            -- When set, this slot is locked until a quest explicitly calls
            -- AbilityShop.unlock(player_id, ability_id).
            prop("Requires Unlock 1", "bool", false),
            prop("Requires Unlock 2", "bool", false),
            prop("Requires Unlock 3", "bool", false),
            prop("Requires Unlock 4", "bool", false),
            prop("Requires Unlock 5", "bool", false),
            prop("Requires Unlock 6", "bool", false),
            prop("Requires Unlock 7", "bool", false),
            prop("Requires Unlock 8", "bool", false),
            prop("Requires Unlock 9", "bool", false),
            prop("Requires Unlock 10", "bool", false),
            prop("Requires Unlock 11", "bool", false),
            prop("Requires Unlock 12", "bool", false),
            prop("Requires Unlock 13", "bool", false),

            prop("Player Exclusive", "bool", false),
            prop("Quest NPC", "bool", false),
            prop("Quest Exclusive", "string", ""),
            prop("Quest State", "string", "active"),
            prop("Template Only", "bool", false),
        }
    },
    {
        name = "Pushback NPC",
        color = "#ff6666",
        members = {
            prop("Direction", "string", "Down", "Direction"),
            prop("Asset Name", "string", "male-navi-exe6_teal"),
            prop("Animation Name", "string", ""),
            prop("Mug Animation Name", "string", ""),
            prop("Dont Face Player", "bool", false),
            prop("First Dialogue", "object", ""),
            prop("Next Waypoint 1", "object", ""),
            prop("Player Exclusive", "bool", false),
            prop("Quest NPC", "bool", false),
            prop("Quest Exclusive", "string", ""),
            prop("Quest State", "string", "active"),
            prop("Collision Enabled", "bool", true),
            prop("Collision Width", "number", 1.5),
            prop("Collision Height", "number", 1.5),
            prop("Push Distance", "number", 1.0),
            prop("Push Duration", "number", 0.28),
            prop("Push Cooldown", "number", 0.75),
            prop("Move Animation State", "string", "MOVE"),
            prop("Template Only", "bool", false),
        }
    },
    {
        name = "NPC Behavior",
        color = "#88bbdd",
        members = {
            prop("Attached NPC", "object", ""),
            prop("Behavior", "string", "Pushback"),
            prop("Enabled", "bool", true),
            prop("Collision Width", "number", 1.5),
            prop("Collision Height", "number", 1.5),
            prop("Push Distance", "number", 1.0),
            prop("Push Duration", "number", 0.28),
            prop("Push Cooldown", "number", 0.75),
            prop("Move Animation State", "string", "MOVE"),
        }
    },
    {
        name = "NPC Spawner",
        color = "#ffcc88",
        members = {
            prop("NPC Template", "object", ""),
            prop("Trigger Radius", "number", 0),
            prop("Spawn Mode", "string", "Once", "NPCSpawnMode"),
            prop("Spawn Interval", "number", 3),
            prop("Max Alive", "number", 0),
            prop("Once", "bool", false),
            prop("Warp Out At End", "bool", false),
            prop("Warp Out Delay", "number", 0),
            prop("Warp Out Animation", "string", ""),
            prop("Warp Out Animation Duration", "number", 0.5),
        }
    },
    {
        name = "FootBomb Controller",
        color = "#ffcc66",
        members = {
            prop("Direction", "string", "Down", "Direction"),
            prop("Asset Name", "string", "male-navi-exe6_teal"),
            prop("Animation Name", "string", ""),
            prop("Mugshot", "string", ""),
            prop("Mug Animation Name", "string", ""),
            prop("Dont Face Player", "bool", false),
            prop("Instance Map", "string", "footbomb"),
            prop("Points to Win", "number", 10),
        }
    },
    {
        name = "Waypoint",
        color = "#55ff55",
        members = {
            prop("Wait Time", "number", 0),
            prop("Direction", "string", "", "Direction"),
            prop("Waypoint Type", "string", "first", "WaypointType"),
            prop("Date", "string", ""),
            prop("Move Animation", "string", ""),
            prop("Move Loop", "bool", true),
            prop("Move Duration", "number", 0),
            prop("Move Direction", "string", "", "Direction"),
            prop("Wait Animation", "string", ""),
            prop("Wait Loop", "bool", true),
            prop("Next Waypoint 1", "object", ""),
            prop("Next Waypoint 2", "object", ""),
            prop("Next Waypoint 3", "object", ""),
            prop("Next Waypoint 4", "object", ""),
            prop("Next Waypoint 5", "object", ""),
        }
    },
    {
        name = "Radius Encounter",
        color = "#ff5555",
        members = {
            prop("Radius", "number", 1),
            prop("Name", "string", ""),
            prop("Path", "file", ""),
            prop("Encounter Config","object",0),
            prop("Chain","object",0),
            prop("Once", "bool", false),
        }
    },
    {
        name = "Water Refill",
        color = "#4444ff",
        members = {}
    },
    {
        name = "Item",
        color = "#ffdd44",
        members = {
            prop("Name", "string", ""),
            prop("Type", "string", "item", "ItemType"),
            prop("Description", "string", ""),
            prop("Amount", "number", 1),
            prop("Price", "number", 999999),
        }
    },
    {
        name = "Dialogue",
        color = "#cc66cc",
        members = {
            prop("Dialogue Type", "string", "first", "DialogueType"),
            prop("Event Name", "string", ""),
            prop("Mugshot", "string", ""),
            prop("Text 1", "string", ""),
            prop("Text 2", "string", ""),
            prop("Text 3", "string", ""),
            prop("Next 1", "object", ""),
            prop("Next 2", "object", ""),
            prop("Next 3", "object", ""),
            prop("Next 4", "object", ""),
            prop("Next 5", "object", ""),
            prop("Item 1", "object", ""),
            prop("Item 2", "object", ""),
            prop("Take Item", "bool", false),
            prop("Date", "string", ""),
            prop("Quest Name", "string", ""),
            prop("Event Value", "string", ""),
            prop("Dont Notify", "bool", false),
            prop("Email Id", "string", ""),
            prop("Email Icon", "number", 1),
            prop("Email Title", "string", "Mail"),
            prop("Email From", "string", "???"),
            prop("Body 1", "string", ""),
            prop("Body 2", "string", ""),
            prop("Body 3", "string", ""),
            prop("Body 4", "string", ""),
            prop("Body 5", "string", ""),
            prop("Body 6", "string", ""),
            prop("Body 7", "string", ""),
            prop("Body 8", "string", ""),
            prop("Body 9", "string", ""),
            prop("Body 10", "string", ""),
            prop("Notify Delay", "number", 1.5),
            prop("Notify Message", "string", "Looks like you got an e-mail."),
            prop("Mug Texture Path", "string", ""),
            prop("Mug Animation Path", "string", ""),
            prop("Persist", "bool", true),
            prop("Encounter Name", "string", ""),
            prop("Battle Won", "object", ""),
            prop("Battle Lost", "object", ""),
            prop("Failure Message", "string", ""),
            prop("Kick On Loss", "bool", true),
        }
    },
    {
        name = "Explosion Trigger",
        color = "#ff6600",
        members = {
            prop("Target", "string", ""),
            prop("Follow", "bool", false),
            prop("Once", "bool", false),
        }
    },
    {
        name = "Rush Road",
        color = "#ffaa00",
        members = {
            prop("Rush Object", "object", ""),
            prop("Direction", "string", "Down Left", "Direction"),
        }
    },
    {
        name = "Compression Tile",
        color = "#88aaff",
        members = {
            prop("Mode", "string", "Compress", "CompressionMode"),
        }
    },
    {
        name = "Admin Console",
        color = "#ffaa00",
        members = {}
    },
    {
        name = "Button Bot Details",
        color = "#99ddff",
        members = {
            prop("Asset Name", "string", ""),
            prop("Direction", "string", "Down", "Direction"),
            prop("Animation Name", "string", ""),
            prop("Mug Animation Name", "string", ""),
            prop("Active Animation", "string", "ACTIVE"),
            prop("Inactive Animation", "string", "INACTIVE"),
            prop("Activated Animation", "string", ""),
            prop("Deactivated Animation", "string", ""),
            prop("Activation Animation Duration", "number", 0.5),
            prop("Deactivation Animation Duration", "number", 0.5),
        }
    },
    {
        name = "OW Button",
        color = "#66ccff",
        members = {
            prop("Bot Details", "object", ""),
            prop("Next 1", "object", ""),
            prop("Button Behavior", "string", "One-Time", "ButtonBehavior"),
            prop("Script Path", "file", ""),
            prop("Trigger Object", "object", ""),
            prop("Button Activated Behavior", "object", ""),
            prop("Button Deactivated Behavior", "object", ""),
            prop("Button Chain Type", "string", "Any", "ButtonChainType"),
            prop("Trigger Type", "string", "rect", "TriggerShape"),
            prop("Trigger Width", "number", 4),
            prop("Trigger Height", "number", 4),
            prop("Activated Time", "number", 1),
            prop("Bots Can Trigger", "bool", false),
            prop("Cinematic Unlock", "bool", false),
            prop("Cinematic Duration", "number", 1.0),
            prop("Cinematic on Bot Trigger", "bool", false),
        }
    },
    {
        name = "OW Button Group Member",
        color = "#66ddbb",
        members = {
            prop("Bot Details", "object", ""),
            prop("Button Behavior", "string", "One-Time", "ButtonBehavior"),
            prop("Script Path", "file", ""),
            prop("Trigger Object", "object", ""),
            prop("Trigger Type", "string", "rect", "TriggerShape"),
            prop("Trigger Width", "number", 4),
            prop("Trigger Height", "number", 4),
            prop("Activated Time", "number", 1),
            prop("Bots Can Trigger", "bool", false),
        }
    },
    {
        name = "Unlock Behavior",
        color = "#ffcc00",
        members = {
            prop("Unlock This", "object", ""),
            prop("Unlock Permanently", "bool", false),
            prop("Area Wide", "bool", false),
        }
    },
    {
        name = "Relock Behavior",
        color = "#ff8888",
        members = {
            prop("Relock This", "object", ""),
            prop("Area Wide", "bool", false),
        }
    },
    {
        name = "Button Trigger",
        color = "#aaddff",
        members = {
            prop("Trigger Type", "string", "rect", "TriggerShape"),
        }
    },
    {
        name = "Button Group",
        color = "#66dd99",
        members = {
            prop("Group ID", "string", ""),
            prop("Group Mode", "string", "all_active", "ButtonGroupMode"),
            prop("Button 1", "object", ""),
            prop("Forbidden Button 1", "object", ""),
            prop("Unlock Checkpoint 1", "object", ""),
            prop("Unlock Permanently", "bool", true),
            prop("Unlock Area Wide", "bool", false),
            prop("Relock Checkpoint 1", "object", ""),
            prop("Relock Area Wide", "bool", false),
            prop("Cinematic Unlock", "bool", false),
            prop("Cinematic Duration", "number", 1.0),
            prop("Cinematic on Bot Trigger", "bool", false),
        }
    },
    {
        name = "Button Combo",
        color = "#66bbdd",
        members = {
            prop("Button 1", "object", ""),
            prop("Forbidden Button 1", "object", ""),
            prop("Unlock Checkpoint 1", "object", ""),
            prop("Unlock Permanently", "bool", true),
            prop("Unlock Area Wide", "bool", false),
            prop("Relock Checkpoint 1", "object", ""),
            prop("Relock Area Wide", "bool", false)
        }
    },
    {
        name = "Combo Button Group",
        color = "#44bb88",
        members = {
            prop("Group ID", "string", ""),
            prop("Combo Mode", "string", "Inclusive", "ButtonComboMode"),
            prop("Button Combo 1", "object", ""),
            prop("Cinematic Unlock", "bool", false),
            prop("Cinematic Duration", "number", 1.0),
            prop("Cinematic on Bot Trigger", "bool", false),
        }
    },
    {
        name = "Button Effect",
        color = "#ffbb66",
        members = {
            prop("Source Button", "object", ""),
            prop("Event", "string", "activated", "ButtonEffectEvent"),
            prop("Target Button", "object", ""),
            prop("Action", "string", "activate", "ButtonEffectAction")
        }
    },
    {
        name = "Button Group Effect",
        color = "#ff9966",
        members = {
            prop("Button Group", "object", ""),
            prop("Event", "string", "completed", "ButtonGroupEvent"),
            prop("Target Button", "object", ""),
            prop("Action", "string", "activate", "ButtonEffectAction")
        }
    },
    {
        name = "Cutscene",
        color = "#c678dd",
        members = {
            prop("Name", "string", ""),
            prop("Start Step", "object", ""),
            prop("Trigger Radius", "number", 0),
            prop("Once", "bool", false),
        }
    },
    {
        name = "Cutscene Step",
        color = "#e5c07b",
        members = {
            prop("Type", "string", "Wait", "CutsceneStepType"),
            prop("Next Step", "object", ""),
            prop("Next 1", "object", ""),
            prop("Next 2", "object", ""),
            prop("Next 3", "object", ""),
            prop("Fail Next", "object", ""),

            -- Wait
            prop("Wait Seconds", "number", 1),

            -- Move Actor / Set Pose / Move Camera
            prop("Actor", "object", ""),
            prop("Target", "object", ""),
            prop("Target X", "number", 0),
            prop("Target Y", "number", 0),
            prop("Target Z", "number", 0),

            -- Move Actor
            prop("Move Animation", "string", ""),
            prop("Move Direction", "string", "", "Direction"),
            prop("Move Speed", "number", 3),
            prop("End Animation", "string", ""),
            prop("End Direction", "string", "", "Direction"),
            prop("End Hold Seconds", "number", 0),
            prop("End Loop", "bool", true),

            -- Set Pose
            prop("Animation", "string", ""),
            prop("Direction", "string", "", "Direction"),
            prop("Loop", "bool", true),
            prop("Hold Seconds", "number", 0),

            -- Show Message / Ask Quiz / Prompt Player
            prop("Speaker", "object", ""),
            prop("Mugshot Override", "string", ""),
            prop("Text", "string", ""),
            prop("Question", "string", ""),
            prop("Option 1", "string", ""),
            prop("Option 2", "string", ""),
            prop("Option 3", "string", ""),
            prop("Message", "string", ""),
            prop("Expected", "string", ""),

            -- Play Sound
            prop("Sound Path", "string", ""),

            -- Fade Camera / Move Camera
            prop("Color R", "number", 0),
            prop("Color G", "number", 0),
            prop("Color B", "number", 0),
            prop("Color A", "number", 255),
            prop("Duration", "number", 0.8),

            -- Emit Event
            prop("Event Name", "string", ""),
        }
    },
    {
        name = "Music Definition",
        color = "#66aacc",
        useAs = { "object" },
        members = {
            prop("Path", "string", ""),
            prop("Loop Start", "number", 0),
            prop("Loop End", "number", 0),
        }
    },
    {
        name = "Liberation Config",
        color = "#cc66ff",
        members = {
            -- Liberation-specific settings. Encounter Music references a
            -- reusable Music Definition object placed in the base area.
            -- Background texture, animation, velocity, and the default Song
            -- remain map-level properties.
            prop("Respawn Area", "string", ""),
            prop("Waiting Area", "string", ""),
            prop("Liberation Tileset", "string", ""),
            prop("Max Darkloid Points", "int", 9),
            prop("Darkloid Damage Per Point", "int", 100),
            prop("Max Order Points", "number", 9),
            prop("Target Phase Count", "number", 13),
            prop("Target Player Count", "number", 3),
            prop("Minimum Target Phase Count", "number", 1),
            prop("Victory Lap Song", "string", ""),
            prop("Encounter Music", "object", ""),
            prop("Honor HPMem", "bool", false),
        }
    },
    {
        name = "Liberation Gate",
        color = "#cc66ff",
        members = {
            prop("Liberation Map File Name", "string", ""),
            prop("Party Area", "bool", false),
            prop("Party Area Trigger", "object", 0),
        }
    },
    {
        name = "Spawn Point",
        color = "#66ccff",
        useAs = { "object" },
        members = {
            prop("Next Spawn", "object", ""),
            prop("Facing Direction", "string", "Down", "Direction"),
        }
    },
    -- Placed boss panel: presentation and dependency only.
    {
        name = "Boss Dark Panel",
        color = "#cc3366",
        useAs = { "object" },
        members = {
            prop("Boss ID", "string", ""),
            prop("Direction", "string", "Down", "Direction"),
            prop("Spawn Mode", "string", "Immediate", "BossSpawnMode"),
            prop("Trigger Boss", "object", 0),
            prop("Spawn Offset X", "number", 0),
            prop("Spawn Offset Y", "number", 0),
            prop("Spawn Offset Z", "number", 0),
            prop("Auto Face Player", "bool", false),
            prop("Spawn Enabled", "bool", true),
            prop("Boss Display Name", "string", ""),
            prop("Bot Config", "object", 0),
            prop("OW Encounter Config", "object", 0),
        },
    },
    {
        name = "Dark Hole Encounter List", -- legacy only, preserved for old maps
        color = "#9955aa", useAs = { "object" }, members = {},
    },
    {
        name = "Dark Hole", color = "#663366", useAs = { "object" },
        members = dark_hole_members(),
    },
    {
        name = "Dark Hole Buffed Virus", color = "#8844aa", useAs = { "object" },
        members = dark_hole_members(),
    },
    {
        name = "Indestructible Panel", color = "#9966cc", useAs = { "object" },
        members = {
            prop("Boss ID 1", "string", ""),
            prop("Type", "string", "All", "BossRequirementType"),
            prop("Shared", "bool", false),
        },
    },
    {
        name="Attack Config", color="#a455d2", useAs={"object"},
        members={
            prop("Attack Name","string",""),
            prop("OW Sequence","string",""),
            prop("Base Attack","string","Quaker V1","LiberationAttackProfile"),
            prop("OW Positioning","string","Auto","LiberationPositioning"),
            prop("OW Detection Range","int",0),
            prop("OW Movement Tiles","int",-1),
            prop("OW Recovery","string","Auto","LiberationRecovery"),
            prop("OW Follow Up","string","None","LiberationFollowUp"),
            prop("OW Targeting","string","Auto","LiberationTargeting"),
            prop("OW Attack Shape","string","Auto","LiberationAttackShape"),
            prop("OW Radius","int",0),
            prop("OW Motion","string","Auto","LiberationAttackMotion"),
            prop("OW Effect","string","Auto","LiberationAttackEffect"),
            prop("OW Attack Range","int",0),
            prop("OW Attack Damage","int",0),
            prop("OW Telegraph Seconds","float",0),
            prop("OW Windup Seconds","float",0),
            prop("OW Step Seconds","float",0),
        },
    },
    {
        name = "Bot Config", color = "#37a7b5", useAs = { "object" },
        members = bot_config_members(),
    },
    {
        name = "Encounter Config", color = "#bd8844", useAs = { "object" },
        members = encounter_config_members(),
    },
    {
        name = "Liberation Enemy Config", -- legacy schema compatibility
        color = "#37a7b5", useAs = { "object" },
        members = bot_config_members(),
    },
    {
        name = "Liberation Enemy Defaults", color = "#4c9e72", useAs = { "object" },
        members = {
            prop("Category", "string", "All", "LiberationEnemyCategory"),
            prop("Bot Config", "object", 0),
        },
    },
    {
        name = "Liberation Encounter Pool", -- legacy schema compatibility
        color = "#bd8844", useAs = { "object" }, members = {},
    },
    {
        name = "Party Area",
        color = "#4488dd", useAs = { "map" },
        members = {
            prop("Party Area", "bool", false),
            prop("Party Tile Prompt", "bool", false),
        }
    },
    {
        name = "Party Recruitment Trigger",
        color = "#66bbff", members = {}
    },
    {
        name = "Party Recruitment Board",
        color = "#4488dd", members = {}
    },
    {
        name = "Party Area Trigger",
        color = "#70bb44",
        members = { prop("Party Tile Prompt", "bool", true) }
    },
}

-- ----------------------------------------------------------------------
-- META
-- ----------------------------------------------------------------------
local META = {
    classes = {
        ["Party Area Trigger"] = { category = "gameplay",
            description = "Gate- or NPC-linked recruitment rectangle (standard Liberation size: 3x3 tiles). Gate regions allow direct invitations between players on the same floor; NPC regions are menu-only and suppress direct invitations for either player inside them. Tile A prompt is optional." },
        ["Party Area"] = { category = "gameplay",
            description = "Optional map class. Both map flags default off. Explicit map properties override automatic Liberation waiting-area registration." },
        ["Party Recruitment Trigger"] = { category = "gameplay",
            description = "Rectangle or ellipse: stand inside on the same floor and press A for local party recruitment. Does not activate on entry or movement. No Party Area property required." },
        ["Party Recruitment Board"] = { category = "gameplay",
            description = "A-interactable map object for local party recruitment, kept in the map like a Tournament Board. No Party Area property required." },
        ["Checkpoint"] = { category = "gameplay",
            description = "Lockable Security Cube that gates progression.",
            numberedTemplates = { "Navi " } },
        ["Mystery Data"] = { category = "gameplay",
            description = "Pickup or event; behaviour branches on `Type`." },
        ["Quiz List"] = { category = "dialogue",
            description = "Ordered chain of Quiz Question objects.",
            numberedTemplates = { "Next " } },
        ["Quiz Question"] = { category = "dialogue",
            description = "Single quiz entry." },
        ["Dialogue"] = { category = "dialogue",
            description = "Dialogue node. Many properties are type-specific; see the Conditional section.",
            numberedTemplates = { "Text ", "Next ", "Item ", "Body " } },
        ["NPC"] = { category = "gameplay",
            description = "Placed non-player character. Set `Template Only` to use an NPC purely as a reference target for NPC Spawners without spawning it as a standalone NPC." },
        ["Liberation Ability Prog"] = { category = "gameplay",
            description = "Gold Prog offering a selectable Liberation ability inventory. Uses MenuAPI gold shop, optionally displays Cost N, and marks currently owned ability Owned.",
            numberedTemplates = { "Ability ", "Cost " } },
        ["Pushback NPC"] = { category = "gameplay",
            description = "NPC with a moving collision zone that pushes the player." },
        ["NPC Spawner"] = { category = "gameplay",
            description = "Spawns NPCs from a template object, lets them follow a waypoint path, and optionally warps them out when the path completes. Supports one-per-entry spawning (Once mode) and continuous spawning at an interval while a player stays inside (Interval mode)." },
        ["FootBomb Controller"] = { category = "gameplay",
            description = "Interaction actor for the FootBomb minigame." },
        ["Music Definition"] = { category = "gameplay",
            description = "Reusable encounter music settings. Path is a song name relative to the encounter package's music directory, without the .mid extension. Empty Path disables the music override." },
        ["Liberation Config"] = { category = "gameplay",
            description = "Configuration object for a liberation mission. Liberation Tileset, Max Order Points, and Encounter Music are read from this object. Target phase/player counts, background, and other legacy settings are still read from area custom properties." },
        ["Liberation Gate"] = { category = "gameplay",
            description = "Interactive gate that starts the liberation mission named by `Liberation Map File Name`." },
        ["Spawn Point"] = { category = "gameplay",
            description = "Player arrival point for Liberation missions. The assigned player faces this direction after transfer; Next Spawn links to the next player's Spawn Point." },
        ["Boss Dark Panel"] = { category = "gameplay",
            description = "Placed Liberation boss. Uses Bot Config for template/stats/healing and OW Encounter Config for battle selection." },
        ["Dark Hole Encounter List"] = { category = "gameplay",
            description = "Reusable list of named encounters from this area's special_encounters section, used only when liberating a linked Dark Hole. Leave entries blank to ignore them.",
            numberedTemplates = { "Name " } },
        ["Bot Config"] = { category = "gameplay",
            description = "Reusable OW bot template, native/persistent HP and scale, AI, damage and per-turn healing. Boss defaults to 10% healing; regular enemies default to zero." },
        ["Encounter Config"] = { category = "gameplay",
            description = "Reusable battle selection. Fixed name, category, or optional numbered Name 1..9 / Weight 1..9; numbered fields are not prepopulated in the class.",
            numberedTemplates = { "Name ", "Weight " } },
        ["Dark Hole"] = { category = "gameplay",
            description = "Placed Liberation panel. Bot Config defines the overworld enemy, OW Encounter Config selects its battle, and Liberation Encounter Config selects panel liberation battles. Add optional Boss ID 2..9 manually." },
        ["Dark Hole Buffed Virus"] = { category = "gameplay",
            description = "Buffed panel with external Bot Config and Encounter Config references. Only Direction and optional Boss ID 1..9 remain local." },
        ["Indestructible Panel"] = { category = "gameplay",
            description = "Panel boss links use Boss ID 1 through optional Boss ID 9. Type selects All or Any, Shared waits for every Dark Hole." },
        ["Waypoint"] = { category = "gameplay",
            description = "Navigation node for NPCs. Move Animation handles travel; Wait Animation handles the arrival hold. Set Move Duration > 0 for scripted (jump-style) movement where the animation has intrinsic timing.",
            numberedTemplates = { "Next Waypoint " } },

        -- Button system -------------------------------------------------
        ["Button Bot Details"] = { category = "appearance",
            description = "Visual and animation configuration for an OW Button." },
        ["OW Button"] = { category = "gameplay",
            description = "A pressable button. Unlocks checkpoints through a referenced Unlock Behavior. Optionally plays a cinematic camera pan on player-triggered unlocks via `Cinematic Unlock`.",
            numberedTemplates = { "Next " } },
        ["OW Button Group Member"] = { category = "gameplay",
            description = "Button that participates in a Button Group or Button Combo but never unlocks checkpoints on its own." },
        ["Unlock Behavior"] = { category = "gameplay",
            description = "Defines which checkpoint a button unlocks when it becomes active." },
        ["Relock Behavior"] = { category = "gameplay",
            description = "Defines which checkpoint a button re-locks when it becomes inactive." },
        ["Button Trigger"] = { category = "gameplay",
            description = "Optional standalone trigger rectangle referenced by an OW Button." },
        ["Button Group"] = { category = "gameplay",
            description = "Group of OW Button Group Members that share a satisfaction rule; owns its own checkpoint unlocks. Optionally plays a cinematic camera pan on player-triggered unlocks via `Cinematic Unlock`.",
            numberedTemplates = { "Button ", "Forbidden Button ",
                                  "Unlock Checkpoint ", "Relock Checkpoint " } },
        ["Button Combo"] = { category = "gameplay",
            description = "One specific button pattern; owns its own checkpoint unlocks.",
            numberedTemplates = { "Button ", "Forbidden Button ",
                                  "Unlock Checkpoint ", "Relock Checkpoint " } },
        ["Combo Button Group"] = { category = "gameplay",
            description = "A set of Button Combos; satisfying any one fires that combo's actions. Optionally plays a cinematic camera pan on player-triggered unlocks via `Cinematic Unlock`.",
            numberedTemplates = { "Button Combo " } },
        ["Button Effect"] = { category = "gameplay",
            description = "One button's state transition drives another button's action." },
        ["Button Group Effect"] = { category = "gameplay",
            description = "A group's completion transition drives another button's action." },

        -- Cutscene system -----------------------------------------------
        ["Cutscene"] = { category = "gameplay",
            description = "Named cutscene definition. Trigger via radius or script." },
        ["Cutscene Step"] = { category = "gameplay",
            description = "One action in a cutscene chain. Chain via Next Step; branch via Next N / Fail Next." },

        ["Compression Tile"] = { category = "advanced",
            description = "Changes player or area scale while standing inside." },
        ["Item"] = { category = "gameplay",
            description = "Inventory or shop item reference." },
        ["Rush Road"] = { category = "advanced",
            description = "ezrushroads interaction object." },
    },

    properties = {
        ["Party Area Trigger"] = {
            ["Party Tile Prompt"] = { category = "gameplay", description = "Allow A on the ground within the rectangle to join/create/manage a party. Default true. False disables only the tile prompt; gate actor recruitment and NPC interaction retain their own policy." },
        },
        ["Party Area"] = {
            ["Party Area"] = { category = "gameplay", description = "Enable A-button player-to-player recruitment across the map." },
            ["Party Tile Prompt"] = { category = "gameplay", description = "Enable recruitment on all otherwise unclaimed A-button tile interactions; prefer a dedicated Party Recruitment Trigger in maps with other tile actions." },
        },
        ["Music Definition"] = {
            ["Path"] = {
                category = "appearance",
                description = "Song filename without extension, resolved under the encounter package's music directory with the .mid extension. Empty disables music playback.",
            },
            ["Loop Start"] = {
                category = "appearance",
                description = "Music loop start value passed to mob:stream_music(). Defaults to 0.",
            },
            ["Loop End"] = {
                category = "appearance",
                description = "Music loop end value passed to mob:stream_music(). Defaults to 0.",
            },
        },
        ["Liberation Config"] = {
            ["Waiting Area"] = { category = "gameplay", description = "Waiting destination map. Recruitment is configured independently by Liberation Gate or explicit map properties." },
            ["Respawn Area"] = { category = "gameplay", description = "Mission return/respawn destination; does not enable map-wide party recruitment." },
            ["Encounter Music"] = {
                category = "appearance",
                description = "Tiled Object reference to a Music Definition used for every encounter in this liberation mission.",
            },
            ["Max Order Points"] = {
                category = "gameplay",
                description = "Maximum order points available in this liberation mission. Defaults to 9 when omitted; values below 1 are clamped to 1.",
            },
        },
        ["Liberation Gate"] = {
            ["Party Area"] = { category = "gameplay", description = "Enable party recruitment throughout the gate's source map, unless an object reference is set. Explicit map flags can override whole-area defaults." },
            ["Party Area Trigger"] = { category = "gameplay", description = "Reference a Party Area Trigger rectangle in this same map. Takes precedence over Party Area; invalid references do not enable whole-map recruitment." },
            ["Liberation Map File Name"] = {
                category = "gameplay",
                description = "Area ID of the liberation mission this gate starts. Must match the mission map's area ID.",
            },
        },
        ["Spawn Point"] = {
            ["Next Spawn"] = {
                category = "gameplay",
                description = "Optional Tiled Object reference to the next Spawn Point in the player assignment order. If empty, the mission returns to the default object named Spawn.",
            },
            ["Facing Direction"] = {
                category = "appearance",
                description = "Direction the player assigned to this Spawn Point faces immediately after transferring into the Liberation instance. Supports all eight directions; defaults to Down.",
            },
        },
        ["Boss Dark Panel"] = {
            ["Boss ID"] = { category = "gameplay", description = "Unique boss group ID. Defaults to this object's Tiled ID." },
            ["Bot Config"] = { category = "gameplay", description = "Required reference to Bot Config containing Spawns, HP, scale, attack, and healing." },
            ["OW Encounter Config"] = { category = "gameplay", description = "Optional reference to an Encounter Config for the boss battle." },
            ["Direction"] = { category = "gameplay", description = "Tiled Direction enum; Auto Face Player may override it." },
            ["Spawn Mode"] = { category = "gameplay", description = "BossSpawnMode enum." },
            ["Trigger Boss"] = { category = "gameplay", description = "Another Boss Dark Panel, used when Spawn Mode == After Boss Defeated." },
        },
        ["Dark Hole Encounter List"] = {
            -- Legacy: reads arbitrary Name # entries; >9 preserved with warning.
        },
        ["Dark Hole"] = {
            ["Bot Config"] = { category = "gameplay", description = "Reference to Bot Config. Required for a spawned enemy unless legacy Spawns is present." },
            ["OW Encounter Config"] = { category = "gameplay", description = "Optional battle selector for the spawned bot." },
            ["Liberation Encounter Config"] = { category = "gameplay", description = "Optional panel-liberation encounter list (separate from the bot encounter)." },
            ["Direction"] = { category = "gameplay", description = "Preferred adjacent virus spawn direction and initial facing (all eight directions). Defaults Down; if unavailable, another free enemy panel next to the source is selected." },
            ["Boss ID 1"] = { category = "gameplay", description = "Optional boss dependency. Add Boss ID 2 through Boss ID 9 manually when needed." },
        },
        ["Dark Hole Buffed Virus"] = {
            ["Bot Config"] = { category = "gameplay", description = "Reference to Bot Config, including buffs and scaling." },
            ["OW Encounter Config"] = { category = "gameplay", description = "Optional spawned-bot battle selector." },
            ["Liberation Encounter Config"] = { category = "gameplay", description = "Optional panel-liberation battle list." },
            ["Direction"] = { category = "gameplay", description = "Preferred adjacent virus spawn direction and initial facing (all eight directions). Defaults Down; if unavailable, another free enemy panel next to the source is selected." },
            ["Boss ID 1"] = { category = "gameplay", description = "Optional boss dependency. Add Boss ID 2 through Boss ID 9 manually." },
        },
        ["Bot Config"] = {
            ["Spawns"] = { category = "gameplay", description = "Enemy template registered in Liberation enemy_templates.lua." },
            ["Max HP"] = { category = "gameplay", description = "Zero/unset inherits template HP; explicit positive overrides persistent OW maximum and matching battle HP where character supports it." },
            ["Starting HP"] = { category = "gameplay", description = "Positive value starts the OW bot partially damaged." },
            ["Battle Rank"] = { category = "gameplay", description = "1-8 selects V1 through Nightmare; zero inherits encounter rank." },
            ["Battle Effects"] = { category = "gameplay", description = "Comma-separated ENEMY_ or ALL_ effect names, applied only to the matching persistent enemy in battle." },
            ["OW Scale"] = { category = "appearance", description = "OW scale; unset/zero uses default." },
            ["Battle Scale"] = { category = "appearance", description = "Battle scale, inherits OW Scale unless explicitly set." },
            ["Battle Scale Scope"] = { category = "appearance", description = "Matching or All; Matching is safer for multi-enemy battles." },
            ["AI Type"] = { category = "gameplay", description = "Existing LiberationAIType enum." },
            ["Heal Percent Per Turn"] = { category = "gameplay", description = "Percentage of max HP to heal on each enemy turn; -1/unset inherits Boss=10% or other=0%, and explicit 0 disables." },
            ["Heal Flat Per Turn"] = { category = "gameplay", description = "Flat HP restored per enemy turn in addition to percentage; -1/unset inherits 0." },
        },
        ["Encounter Config"] = {
            ["Encounter Mode"] = { category = "gameplay", description = "Auto / Fixed / Pool / Category enum." },
            ["Encounter Category"] = { category = "gameplay", description = "Area encounter section enum." },
            ["Encounter Name"] = { category = "gameplay", description = "Fixed encounter name in the chosen category." },
            ["Encounter Pool"] = { category = "gameplay", description = "Optional reference to another Encounter Config with Name # / Weight # entries." },
        },
        ["Indestructible Panel"] = {
            ["Boss ID 1"] = { category = "gameplay", description = "Optional boss association; add Boss ID 2..9 manually." },
            ["Type"] = { category = "gameplay", description = "BossRequirementType enum: All or Any." },
            ["Shared"] = { category = "gameplay", description = "Wait for all mission Dark Holes." },
        },
        -- Checkpoint ----------------------------------------------------
        ["Checkpoint"] = {
            ["Password"] = { category = "gameplay",
                description = "If set, requires typing this password to unlock. Overrides Key Type." },
            ["Key Type"] = { category = "gameplay",
                description = "How to unlock when Password is empty. Ignored when Password is set." },
            ["Key Item Name"] = { category = "gameplay",
                description = "Item name required when Key Type == 'item'.",
                conditional = "Only used when Key Type == 'item'.",
                dependsOn = { property = "Key Type", equals = "item" } },
            ["Required Keys"] = { category = "gameplay",
                description = "Amount required for money / fragments / tokens / item." },
            ["Consume"] = { category = "gameplay",
                description = "Whether to consume the key on unlock." },
            ["Once"] = { category = "gameplay",
                description = "If true, stays hidden permanently; else hidden till disconnect." },
            ["Unlocking Asset Name"] = { category = "appearance",
                description = "Asset played during the unlock animation." },
            ["Unlocking Animation Time"] = { category = "appearance",
                description = "Seconds to play the unlock animation; 0 skips it." },
            ["Unlocking Sound Path"] = { category = "appearance",
                description = "Sound asset to play when the checkpoint unlocks." },
            ["Skip Prompt"] = { category = "gameplay",
                description = "If true, attempts the unlock without asking the player." },
            ["Description"] = { category = "gameplay",
                description = "Shown to the player before the unlock check." },
            ["Unlocked Message"] = { category = "gameplay",
                description = "Shown on successful unlock." },
            ["Unlock Failed Message"] = { category = "gameplay",
                description = "Shown when the unlock check fails." },
            ["Navi Name"] = { category = "gameplay",
                description = "Exact Navi name required to unlock (case-insensitive).",
                conditional = "Only used when Key Type == 'navi_name'.",
                dependsOn = { property = "Key Type", equals = "navi_name" } },
            ["Navi Element"] = { category = "gameplay",
                description = "Navi element required to unlock (case-insensitive).",
                conditional = "Only used when Key Type == 'navi_element'.",
                dependsOn = { property = "Key Type", equals = "navi_element" } },
            ["Navi 1"] = { category = "gameplay",
                description = "First entry in the approved-Navi list (any match unlocks).",
                conditional = "Only used when Key Type == 'navi_list'.",
                dependsOn = { property = "Key Type", equals = "navi_list" } },
        },

        -- NPC / Pushback / FootBomb / Spawner ---------------------------
        ["NPC"] = {
            ["Party Area"] = { category = "gameplay", description = "Enable whole-map menu recruitment for this NPC unless a region is linked. Direct player invitations are disabled in that area." },
            ["Party Area Trigger"] = { category = "gameplay", description = "Link a same-layer menu-only Party Area Trigger rectangle; standard Liberation Mission Prog region is 3x3 tiles. Direct actor invitations are disabled within it." },
            ["Direction"] = { category = "appearance",
                description = "Initial facing (Tiled default populates it).",
                required = true },
            ["Asset Name"] = { category = "appearance",
                description = "Sprite asset name (no extension).",
                required = true },
            ["Animation Name"] = { category = "appearance",
                description = "Idle animation; uses asset default if empty." },
            ["Mug Animation Name"] = { category = "appearance",
                description = "Portrait animation used while talking." },
            ["Dont Face Player"] = { category = "appearance",
                description = "If true, the NPC does not turn to face the player." },
            ["First Dialogue"] = { category = "dialogue",
                description = "Reference to the root Dialogue object." },
            ["Cutscene"] = { category = "gameplay",
                description = "Optional cutscene name. Plays before First Dialogue on the first interaction; subsequent interactions go straight to dialogue.",
                conditional = "Only used if a Cutscene with this Name exists in the area." },
            ["Next Waypoint 1"] = { category = "gameplay",
                description = "First waypoint in the NPC's path." },
            ["Player Exclusive"] = { category = "advanced",
                description = "Only spawned for the owning player." },
            ["Quest NPC"] = { category = "advanced",
                description = "NPC is tied to quest state (see Quest Exclusive / Quest State)." },
            ["Quest Exclusive"] = { category = "advanced",
                description = "Quest name; when set, the NPC is created per-player for that quest." },
            ["Quest State"] = { category = "advanced",
                description = "Required quest state for the NPC to appear.",
                conditional = "Only used when Quest Exclusive is set.",
                dependsOn = { property = "Quest Exclusive" } },
            ["Template Only"] = { category = "advanced",
                description = "If true, this NPC is used only as a reference target for NPC Spawners and does not spawn as a regular NPC on its own. Properties (Asset Name, Direction, Next Waypoint 1, First Dialogue, Cutscene, etc.) are still read by the spawner when it creates a bot from this template." },
        },
        ["Liberation Ability Prog"] = {
            ["Asset Name"] = { category = "appearance", required = true,
                description = "Gold Prog OW asset name; use prog-gold." },
            ["Direction"] = { category = "appearance", required = true,
                description = "Facing direction in the overworld." },
            ["Ability 1"] = { category = "gameplay", required = true,
                description = "Canonical Liberation ability ID (for example HeroSwrd). Add Ability 2 through Ability 13 for all 13 choices." },
            ["Welcome Text"] = { category = "dialogue",
                description = "Optional Gold Prog greeting in a gold-tinted BNTextbox, dismissed before the gold shop opens." },
            ["Enable Costs"] = { category = "gameplay",
                description = "If false (default), the cost column is blank except Owned. If true, Cost N is displayed and charged." },
            ["Ability 13"] = { category = "gameplay",
                description = "Final optional slot for a canonical Liberation ability ID. The Gold Prog catalog currently contains 13 abilities." },

            ["Requires Unlock 1"] = { category = "gameplay",
                description = "If true, this slot is locked until a quest awards its ability with AbilityShop.unlock(player_id, ability_id). Previously unlocked abilities can be re-equipped for free." },
            ["Requires Unlock 13"] = { category = "gameplay",
                description = "Optional quest-gated acquisition for Ability 13; requires an external unlock event." },
            ["Cost 13"] = { category = "gameplay",
                description = "Optional nonnegative Zenny price for Ability 13. Zero shows Free when costs are enabled.",
                conditional = "Used only when Enable Costs is true.",
                dependsOn = { property = "Enable Costs", equals = true } },
            ["Cost 1"] = { category = "gameplay",
                description = "Optional nonnegative Zenny price for Ability 1. Zero shows Free when costs enabled.",
                conditional = "Used only when Enable Costs is true.",
                dependsOn = { property = "Enable Costs", equals = true } },
            ["Player Exclusive"] = { category = "advanced", description = "NPC visible to its owning player." },
            ["Quest NPC"] = { category = "advanced", description = "NPC quest visibility flag." },
            ["Quest Exclusive"] = { category = "advanced", description = "Quest name for quest-gated spawning." },
            ["Quest State"] = { category = "advanced", description = "Required quest state." },
            ["Template Only"] = { category = "advanced", description = "NPC spawner template; do not create this NPC directly." },
        },
        ["Pushback NPC"] = {
            ["Collision Enabled"] = { category = "gameplay",
                description = "Enables the push collision zone." },
            ["Collision Width"] = { category = "gameplay",
                description = "Collision rectangle width." },
            ["Collision Height"] = { category = "gameplay",
                description = "Collision rectangle height." },
            ["Push Distance"] = { category = "gameplay",
                description = "Distance the player is pushed beyond the rectangle edge." },
            ["Push Duration"] = { category = "gameplay",
                description = "Seconds the push animation lasts." },
            ["Push Cooldown"] = { category = "gameplay",
                description = "Seconds before the same player can be pushed again." },
            ["Move Animation State"] = { category = "appearance",
                description = "Bot animation state played during the push." },
            ["Template Only"] = { category = "advanced",
                description = "If true, this NPC is used only as a reference target for NPC Spawners and does not spawn as a regular NPC on its own.",
                conditional = "Only meaningful if the referenced spawner does not also need collision push behaviour on the spawned bot." },
        },
        ["NPC Behavior"] = {
            ["Attached NPC"] = { category = "gameplay",
                description = "Object reference to an NPC or NPC template that receives this behavior.", required = true },
            ["Behavior"] = { category = "gameplay",
                description = "Registered behavior implementation to attach. Currently supported: Pushback." },
            ["Enabled"] = { category = "gameplay",
                description = "Allows this behavior to be disabled without deleting the behavior object." },
            ["Collision Width"] = { category = "gameplay",
                description = "Pushback behavior collision rectangle width in tiles.", conditional = "Used by Pushback behavior." },
            ["Collision Height"] = { category = "gameplay",
                description = "Pushback behavior collision rectangle height in tiles.", conditional = "Used by Pushback behavior." },
            ["Push Distance"] = { category = "gameplay",
                description = "Distance to push a player beyond the collision rectangle.", conditional = "Used by Pushback behavior." },
            ["Push Duration"] = { category = "gameplay",
                description = "Duration of the push movement in seconds.", conditional = "Used by Pushback behavior." },
            ["Push Cooldown"] = { category = "gameplay",
                description = "Seconds before this NPC can push the same player again.", conditional = "Used by Pushback behavior." },
            ["Move Animation State"] = { category = "appearance",
                description = "Animation state played during pushback.", conditional = "Used by Pushback behavior." },
        },
        ["NPC Spawner"] = {
            ["NPC Template"] = { category = "gameplay",
                description = "Reference to an NPC object to spawn. The referenced NPC should have `Template Only` enabled so it doesn't also spawn as a regular NPC on map load.",
                required = true },
            ["Trigger Radius"] = { category = "gameplay",
                description = "If > 0, spawning is gated on a player being within this radius (in tiles) around the spawner. 0 = spawn immediately on area load (Once mode only; Interval falls back to Once with a warning)." },
            ["Spawn Mode"] = { category = "gameplay",
                description = "How the spawner triggers:\n"
                    .. "• Once — spawn one NPC per trigger entry (see Once).\n"
                    .. "• Interval — spawn a new NPC every Spawn Interval seconds while a player stays inside Trigger Radius, up to Max Alive concurrent NPCs." },
            ["Spawn Interval"] = { category = "gameplay",
                description = "Seconds between spawns in Interval mode. The first NPC spawns immediately on entry; subsequent NPCs follow at this interval, subject to Max Alive. If Max Alive pauses spawning, the next spawn fires as soon as a slot opens.",
                conditional = "Only used when Spawn Mode == 'Interval'.",
                dependsOn = { property = "Spawn Mode", equals = "Interval" } },
            ["Max Alive"] = { category = "gameplay",
                description = "Cap on concurrently live NPCs. 0 = unlimited. While at cap, spawning pauses; when a slot frees (warp-out, external removal), the next spawn fires immediately rather than waiting for another interval.",
                conditional = "Only used when Spawn Mode == 'Interval'; Once mode is implicitly limited to one NPC at a time.",
                dependsOn = { property = "Spawn Mode", equals = "Interval" } },
            ["Once"] = { category = "gameplay",
                description = "If true, spawn at most one NPC per session. If false, Once-mode spawners re-arm when the player leaves and can spawn again on the next entry (immediate-mode spawners are always one-shot regardless of this flag). Ignored in Interval mode.",
                conditional = "Only affects Once mode; Interval mode ignores it.",
                dependsOn = { property = "Spawn Mode", equals = "Once" } },
            ["Warp Out At End"] = { category = "gameplay",
                description = "If true, each spawned NPC is removed after reaching the final waypoint in its path. If false, spawned NPCs stay at the last waypoint indefinitely (and, in Interval mode, count toward Max Alive)." },
            ["Warp Out Delay"] = { category = "gameplay",
                description = "Seconds to wait after the path completes before starting the warp-out animation.",
                conditional = "Only used when Warp Out At End is true.",
                dependsOn = { property = "Warp Out At End" } },
            ["Warp Out Animation"] = { category = "appearance",
                description = "Optional animation state to play before the NPC is removed (e.g. WARP_OUT). Empty = remove immediately after the delay with no animation.",
                conditional = "Only used when Warp Out At End is true.",
                dependsOn = { property = "Warp Out At End" } },
            ["Warp Out Animation Duration"] = { category = "appearance",
                description = "Seconds the Warp Out Animation plays before the NPC is removed. Should match the animation's total duration.",
                conditional = "Only used when Warp Out At End and Warp Out Animation are both set.",
                dependsOn = { property = "Warp Out At End" } },
        },
        ["FootBomb Controller"] = {
            ["Instance Map"] = { category = "gameplay",
                description = "Map loaded for a match." },
            ["Points to Win"] = { category = "gameplay",
                description = "Match target score.",
                required = true },
        },

        -- Mystery / Dialogue / Waypoint --------------------------------
        ["Mystery Data"] = {
            ["Type"] = { category = "gameplay",
                description = "Selects the event flow." },
            ["Quiz List"] = { category = "dialogue",
                description = "Root Quiz List object.",
                conditional = "Only used when Type == 'quiz'.",
                dependsOn = { property = "Type", equals = "quiz" } },
            ["Reward Type"] = { category = "gameplay",
                conditional = "Only used when Type == 'quiz'.",
                dependsOn = { property = "Type", equals = "quiz" } },
            ["Reward Name"] = { category = "gameplay",
                conditional = "Only used when Type == 'quiz'.",
                dependsOn = { property = "Type", equals = "quiz" } },
            ["Reward Amount"] = { category = "gameplay",
                conditional = "Only used when Type == 'quiz'.",
                dependsOn = { property = "Type", equals = "quiz" } },
            ["Reward Description"] = { category = "gameplay",
                conditional = "Only used when Type == 'quiz'.",
                dependsOn = { property = "Type", equals = "quiz" } },
            ["Cost Type"] = { category = "gameplay",
                description = "If non-empty, the object charges this currency on use." },
            ["Cost Amount"] = { category = "gameplay",
                conditional = "Only used when Cost Type is set.",
                dependsOn = { property = "Cost Type" } },
            ["Cost Failure Message"] = { category = "gameplay",
                conditional = "Only used when Cost Type is set.",
                dependsOn = { property = "Cost Type" } },
        },
        ["Dialogue"] = {
            ["Text 1"] = { category = "dialogue",
                description = "Primary text; meaning varies by Dialogue Type." },
            ["Text 2"] = { category = "dialogue" },
            ["Text 3"] = { category = "dialogue" },
            ["Next 1"] = { category = "dialogue",
                description = "Primary next-Dialogue reference." },
            ["Item 1"] = { category = "dialogue",
                description = "Item reference used by item / itemcheck / shop types.",
                conditional = "Only used by Dialogue Type 'item', 'itemcheck', or 'shop'.",
                dependsOn = { property = "Dialogue Type",
                              oneOf = { "item", "itemcheck", "shop" } } },
            ["Take Item"] = { category = "dialogue",
                conditional = "Only used when Dialogue Type == 'itemcheck'.",
                dependsOn = { property = "Dialogue Type", equals = "itemcheck" } },
            ["Date"] = { category = "dialogue",
                conditional = "Only used by Dialogue Type 'before' or 'after'.",
                dependsOn = { property = "Dialogue Type",
                              oneOf = { "before", "after" } } },
            ["Quest Name"] = { category = "dialogue",
                conditional = "Only used by quest-related Dialogue Types.",
                dependsOn = { property = "Dialogue Type",
                              oneOf = { "quest_switch", "quest_event", "questcheck" } } },
            ["Event Value"] = { category = "dialogue",
                conditional = "Only used by Dialogue Type 'quest_event'.",
                dependsOn = { property = "Dialogue Type", equals = "quest_event" } },
            ["Email Id"] = { category = "dialogue",
                conditional = "Only used when Dialogue Type == 'email'.",
                dependsOn = { property = "Dialogue Type", equals = "email" } },
            ["Email Icon"] = { category = "dialogue",
                conditional = "Only used when Dialogue Type == 'email'.",
                dependsOn = { property = "Dialogue Type", equals = "email" } },
            ["Email Title"] = { category = "dialogue",
                conditional = "Only used when Dialogue Type == 'email'.",
                dependsOn = { property = "Dialogue Type", equals = "email" } },
            ["Email From"] = { category = "dialogue",
                conditional = "Only used when Dialogue Type == 'email'.",
                dependsOn = { property = "Dialogue Type", equals = "email" } },
            ["Mug Texture Path"] = { category = "appearance",
                conditional = "Only used when Dialogue Type == 'email'.",
                dependsOn = { property = "Dialogue Type", equals = "email" } },
            ["Mug Animation Path"] = { category = "appearance",
                conditional = "Only used when Dialogue Type == 'email'.",
                dependsOn = { property = "Dialogue Type", equals = "email" } },
            ["Persist"] = { category = "dialogue",
                conditional = "Only used when Dialogue Type == 'email'.",
                dependsOn = { property = "Dialogue Type", equals = "email" } },
            ["Dont Notify"] = { category = "dialogue",
                conditional = "Only used by Dialogue Type 'item' or 'email'.",
                dependsOn = { property = "Dialogue Type",
                              oneOf = { "item", "email" } } },
            ["Encounter Name"] = { category = "dialogue",
                conditional = "Used by battle_npc and encounter_chain.",
                dependsOn = { property = "Dialogue Type", oneOf = {"battle_npc", "encounter_chain"} } },
            ["Battle Won"] = { category = "dialogue",
                description = "Dialogue node to follow after a repeatable encounter_chain victory.",
                dependsOn = { property = "Dialogue Type", equals = "encounter_chain" } },
            ["Battle Lost"] = { category = "dialogue",
                description = "Dialogue node to follow after an encounter_chain loss or retreat.",
                dependsOn = { property = "Dialogue Type", equals = "encounter_chain" } },
            ["Failure Message"] = { category = "dialogue",
                conditional = "Only used when Dialogue Type == 'battle_npc'.",
                dependsOn = { property = "Dialogue Type", equals = "battle_npc" } },
            ["Kick On Loss"] = { category = "gameplay",
                description = "If true, kick the player when they lose. " ..
                              "If false, leave them in place with input unlocked " ..
                              "(useful for scripted losses where the player stays in the map).",
                conditional = "Only used when Dialogue Type == 'battle_npc'.",
                dependsOn = { property = "Dialogue Type", equals = "battle_npc" } },
        },
        ["Waypoint"] = {
            ["Waypoint Type"] = { category = "gameplay",
                description = "How the next waypoint is selected." },
            ["Date"] = { category = "gameplay",
                conditional = "Only used when Waypoint Type is 'before' or 'after'.",
                dependsOn = { property = "Waypoint Type",
                              oneOf = { "before", "after" } } },
            ["Direction"] = { category = "appearance",
                description = "Facing applied when the NPC arrives at this waypoint (and during Wait Time)." },
            ["Move Animation"] = { category = "appearance",
                description = "Animation state played while travelling toward this waypoint (e.g. WALK_UR, RUN, FOOTBOMB_JUMP_LEFT). When set, the animation itself encodes facing; Move Direction is ignored during travel.",
                conditional = "Move Loop controls whether it restarts each cycle. For animations with intrinsic timing (jumps), also set Move Duration > 0 to sync position with the animation." },
            ["Move Loop"] = { category = "appearance",
                description = "Whether Move Animation loops. Set false for one-shot animations like jump arcs; the final frame holds until movement completes.",
                conditional = "Only meaningful when Move Animation is set.",
                dependsOn = { property = "Move Animation" } },
            ["Move Duration"] = { category = "appearance",
                description = "If > 0, switches to scripted movement: the NPC's position is animated over exactly this many seconds via keyframes, matching the animation's intrinsic timing. Required for jump-style animations to stay in sync with the sprite. Leave at 0 for normal walking.",
                conditional = "Only meaningful when Move Animation is set. Leave 0 for walk cycles; set to the animation's total duration for one-shot arcs.",
                dependsOn = { property = "Move Animation" } },
            ["Move Direction"] = { category = "appearance",
                description = "Direction to face while travelling toward this waypoint. Empty = keep whatever direction the NPC was already facing.",
                conditional = "Ignored when Move Animation is set; the animation's encoded facing wins." },
            ["Wait Animation"] = { category = "appearance",
                description = "Animation state held while the NPC waits at this waypoint during Wait Time. Use for END/hold poses (e.g. FOOTBOMB_JUMP_LEFT_END) that should persist after arrival. Empty = keep whatever the Move Animation ended on.",
                conditional = "Only visible when Wait Time > 0 (the pose is applied on arrival and immediately overridden once travel resumes)." },
            ["Wait Loop"] = { category = "appearance",
                description = "Whether Wait Animation loops. Keep true for single-frame holds so the engine doesn't revert to the default idle.",
                conditional = "Only used when Wait Animation is set.",
                dependsOn = { property = "Wait Animation" } },
        },

        -- Button system -------------------------------------------------
        ["Button Bot Details"] = {
            ["Asset Name"] = { category = "appearance",
                description = "Sprite asset name (no extension).",
                required = true },
            ["Direction"] = { category = "appearance",
                description = "Facing direction.",
                required = true },
            ["Animation Name"] = { category = "appearance",
                description = "Optional idle animation; falls back to the asset default." },
            ["Mug Animation Name"] = { category = "appearance",
                description = "Optional portrait animation used while talking." },
            ["Active Animation"] = { category = "appearance",
                description = "Looped animation while the button is active." },
            ["Inactive Animation"] = { category = "appearance",
                description = "Looped animation while the button is inactive." },
            ["Activated Animation"] = { category = "appearance",
                description = "One-shot animation played when the button activates. Empty = snap straight to Active Animation." },
            ["Deactivated Animation"] = { category = "appearance",
                description = "One-shot animation played when the button deactivates. Empty = snap straight to Inactive Animation." },
            ["Activation Animation Duration"] = { category = "appearance",
                description = "Seconds the Activated Animation plays before the button state changes.",
                conditional = "Only used when Activated Animation is set." },
            ["Deactivation Animation Duration"] = { category = "appearance",
                description = "Seconds the Deactivated Animation plays before the button state changes.",
                conditional = "Only used when Deactivated Animation is set." },
        },
        ["OW Button"] = {
            ["Bot Details"] = { category = "appearance",
                description = "Reference to the Button Bot Details object that configures this button's appearance.",
                required = true },
            ["Button Behavior"] = { category = "gameplay",
                description = "How the button reacts to player presence:\n"
                    .. "• Pressure Plate — active while anyone stands on it.\n"
                    .. "• One-Time — activates once and stays active.\n"
                    .. "• Toggle — flips active/inactive each press.\n"
                    .. "• Custom — runs a map-specific Lua script.\n"
                    .. "• Timed — activates, then auto-deactivates after Activated Time." },
            ["Script Path"] = { category = "gameplay",
                description = "Lua module path providing on_enter / on_exit handlers.",
                conditional = "Only used when Button Behavior == 'Custom'.",
                dependsOn = { property = "Button Behavior", equals = "Custom" } },
            ["Trigger Object"] = { category = "gameplay",
                description = "Optional separate trigger object. When set, its bounds override the button's own rectangle and Trigger Type/Width/Height are ignored." },
            ["Button Activated Behavior"] = { category = "gameplay",
                description = "Optional reference to an Unlock Behavior object that defines which checkpoint this button unlocks." },
            ["Button Deactivated Behavior"] = { category = "gameplay",
                description = "Optional reference to a Relock Behavior object that defines which checkpoint this button re-locks when it deactivates." },
            ["Button Chain Type"] = { category = "advanced",
                description = "Reserved for future use. Currently not consulted by the runtime." },
            ["Trigger Type"] = { category = "gameplay",
                description = "Rectangle vs ellipse detection shape.",
                conditional = "Only used when Trigger Object is empty." },
            ["Trigger Width"] = { category = "gameplay",
                description = "Trigger rectangle width in map tiles.",
                conditional = "Only used when Trigger Object is empty." },
            ["Trigger Height"] = { category = "gameplay",
                description = "Trigger rectangle height in map tiles.",
                conditional = "Only used when Trigger Object is empty." },
            ["Activated Time"] = { category = "gameplay",
                description = "Seconds the button stays active before auto-deactivating.",
                conditional = "Only used when Button Behavior == 'Timed'.",
                dependsOn = { property = "Button Behavior", equals = "Timed" } },
            ["Bots Can Trigger"] = { category = "gameplay",
                description = "If true, NPCs (bots) entering or leaving this button's trigger also affect its state, using the same Pressure Plate / One-Time / Toggle / Timed rules as players. Ignored for Custom behavior.",
                conditional = "Ignored when Button Behavior == 'Custom'.",
                dependsOn = { property = "Button Behavior",
                              oneOf = { "Pressure Plate", "One-Time", "Toggle", "Timed" } } },
            ["Cinematic Unlock"] = { category = "gameplay",
                description = "If true, player-triggered unlocks lock input, smoothly pan the player's camera to the checkpoint, hold for the unlock animation, then snap the camera back to the player and release input. Requires Button Activated Behavior to reference a valid Unlock Behavior. Bot-triggered activations skip the cinematic unless `Cinematic on Bot Trigger` is also true.",
                conditional = "Only affects player-triggered unlocks. Ignored when Button Activated Behavior is empty or refers to a missing object.",
                dependsOn = { property = "Button Activated Behavior" } },
            ["Cinematic Duration"] = { category = "gameplay",
                description = "Seconds the camera holds on the checkpoint after the unlock animation completes, before snapping back to the player. Values below 0.3 are clamped to 0.3.",
                conditional = "Only used when Cinematic Unlock is true.",
                dependsOn = { property = "Cinematic Unlock" } },
            ["Cinematic on Bot Trigger"] = { category = "gameplay",
                description = "If true, bot (NPC) activations also play the cinematic — the camera pans for every live player in the area. Default false suppresses the cinematic on bot activations while still performing the unlock normally. Note: only meaningful when the referenced Unlock Behavior has `Area Wide = true`; a bot triggering a non-area-wide button cannot target a specific player's checkpoint state, so there is nothing for the cinematic to reveal.",
                conditional = "Only used when Cinematic Unlock is true.",
                dependsOn = { property = "Cinematic Unlock" } },
        },
        ["OW Button Group Member"] = {
            ["Bot Details"] = { category = "appearance",
                description = "Reference to the Button Bot Details object that configures this button's appearance.",
                required = true },
            ["Button Behavior"] = { category = "gameplay",
                description = "Same modes as OW Button. Group members never run their own checkpoint actions; their state feeds the parent group." },
            ["Script Path"] = { category = "gameplay",
                conditional = "Only used when Button Behavior == 'Custom'.",
                dependsOn = { property = "Button Behavior", equals = "Custom" } },
            ["Trigger Object"] = { category = "gameplay",
                description = "Optional separate trigger object. When set, its bounds override the button's own rectangle." },
            ["Trigger Type"] = { category = "gameplay",
                description = "Rectangle vs ellipse detection shape.",
                conditional = "Only used when Trigger Object is empty." },
            ["Trigger Width"] = { category = "gameplay",
                description = "Trigger rectangle width in map tiles.",
                conditional = "Only used when Trigger Object is empty." },
            ["Trigger Height"] = { category = "gameplay",
                description = "Trigger rectangle height in map tiles.",
                conditional = "Only used when Trigger Object is empty." },
            ["Activated Time"] = { category = "gameplay",
                description = "Seconds the button stays active before auto-deactivating.",
                conditional = "Only used when Button Behavior == 'Timed'.",
                dependsOn = { property = "Button Behavior", equals = "Timed" } },
            ["Bots Can Trigger"] = { category = "gameplay",
                description = "If true, NPCs (bots) entering or leaving this member's trigger also affect its state, which propagates to the parent group.",
                conditional = "Ignored when Button Behavior == 'Custom'.",
                dependsOn = { property = "Button Behavior",
                              oneOf = { "Pressure Plate", "One-Time", "Toggle", "Timed" } } },
        },
        ["Unlock Behavior"] = {
            ["Unlock This"] = { category = "gameplay",
                description = "Checkpoint reference this behavior unlocks.",
                required = true },
            ["Unlock Permanently"] = { category = "gameplay",
                description = "true = stays hidden across disconnects; false = re-locks automatically when the button deactivates (or on reconnect)." },
            ["Area Wide"] = { category = "gameplay",
                description = "If true, unlocks for every player currently in the area, and for players who enter later (while active)." },
        },
        ["Relock Behavior"] = {
            ["Relock This"] = { category = "gameplay",
                description = "Checkpoint reference this behavior re-locks.",
                required = true },
            ["Area Wide"] = { category = "gameplay",
                description = "If true, re-locks for every player currently in the area." },
        },
        ["Button Trigger"] = {
            ["Trigger Type"] = { category = "gameplay",
                description = "Rectangle vs ellipse detection shape for the referenced trigger object." },
        },
        ["Button Group"] = {
            ["Group ID"] = { category = "gameplay",
                description = "Optional stable identifier. Falls back to the object's Tiled ID." },
            ["Group Mode"] = { category = "gameplay",
                description = "How members combine:\n"
                    .. "• all_active — every referenced Button is active.\n"
                    .. "• any_active — at least one is active.\n"
                    .. "• combination — every Button is active AND every Forbidden Button is inactive." },
            ["Button 1"] = { category = "gameplay",
                description = "Reference to a required OW Button Group Member. Add Button 2..N as needed in Tiled.",
                required = true },
            ["Forbidden Button 1"] = { category = "gameplay",
                description = "Reference to a member that must be inactive for the group to satisfy.",
                conditional = "Only meaningful when Group Mode == 'combination'.",
                dependsOn = { property = "Group Mode", equals = "combination" } },
            ["Unlock Checkpoint 1"] = { category = "gameplay",
                description = "Checkpoint to unlock when the group transitions to satisfied. Add Unlock Checkpoint 2..N as needed." },
            ["Unlock Permanently"] = { category = "gameplay",
                description = "Whether the group's unlocks are permanent or should be re-locked on group dissolution." },
            ["Unlock Area Wide"] = { category = "gameplay",
                description = "If true, unlock applies to every player in the area." },
            ["Relock Checkpoint 1"] = { category = "gameplay",
                description = "Checkpoint to re-lock when the group becomes unsatisfied. Add Relock Checkpoint 2..N as needed.",
                conditional = "Only meaningful when at least one Unlock Checkpoint is configured." },
            ["Relock Area Wide"] = { category = "gameplay",
                description = "If true, relock applies to every player in the area." },
            ["Cinematic Unlock"] = { category = "gameplay",
                description = "If true, player-triggered unlocks lock input, smoothly pan the player's camera to the first Unlock Checkpoint, hold for the unlock animation, then snap the camera back to the player and release input. Requires at least one Unlock Checkpoint. Bot-triggered transitions skip the cinematic unless `Cinematic on Bot Trigger` is also true.",
                conditional = "Only affects player-triggered unlocks on the satisfied transition. Not used on the relock (incomplete) path.",
                dependsOn = { property = "Unlock Checkpoint 1" } },
            ["Cinematic Duration"] = { category = "gameplay",
                description = "Seconds the camera holds on the checkpoint after the unlock animation completes, before snapping back to the player. Values below 0.3 are clamped to 0.3.",
                conditional = "Only used when Cinematic Unlock is true.",
                dependsOn = { property = "Cinematic Unlock" } },
            ["Cinematic on Bot Trigger"] = { category = "gameplay",
                description = "If true, bot (NPC) transitions to the satisfied state also play the cinematic — the camera pans for every live player in the area. Default false suppresses the cinematic on bot triggers while still performing the unlock normally (via the group's `Unlock Area Wide` setting, or via area-wide fallback when no live contributor is present).",
                conditional = "Only used when Cinematic Unlock is true.",
                dependsOn = { property = "Cinematic Unlock" } },
        },
        ["Button Combo"] = {
            ["Button 1"] = { category = "gameplay",
                description = "Reference to a required OW Button Group Member. Add Button 2..N as needed.",
                required = true },
            ["Forbidden Button 1"] = { category = "gameplay",
                description = "Reference to a member that must be inactive for this combo to satisfy." },
            ["Unlock Checkpoint 1"] = { category = "gameplay",
                description = "Checkpoint to unlock when this combo becomes satisfied. Add Unlock Checkpoint 2..N as needed." },
            ["Unlock Permanently"] = { category = "gameplay",
                description = "Whether this combo's unlocks are permanent or should be re-locked when the combo breaks." },
            ["Unlock Area Wide"] = { category = "gameplay",
                description = "If true, unlock applies to every player in the area." },
            ["Relock Checkpoint 1"] = { category = "gameplay",
                description = "Checkpoint to re-lock when this combo becomes unsatisfied. Add Relock Checkpoint 2..N as needed.",
                conditional = "Only meaningful when at least one Unlock Checkpoint is configured." },
            ["Relock Area Wide"] = { category = "gameplay",
                description = "If true, relock applies to every player in the area." },
        },
        ["Combo Button Group"] = {
            ["Group ID"] = { category = "gameplay",
                description = "Optional stable identifier. Falls back to the object's Tiled ID." },
            ["Combo Mode"] = { category = "gameplay",
                description = "How each referenced combo's button matches are evaluated:\n"
                    .. "• Inclusive — required buttons active and forbidden inactive; other group-members may be active too.\n"
                    .. "• Exclusive — same, but no other group-member button may be active." },
            ["Button Combo 1"] = { category = "gameplay",
                description = "Reference to a Button Combo. Add Button Combo 2..N as needed — satisfying ANY one fires its actions.",
                required = true },
            ["Cinematic Unlock"] = { category = "gameplay",
                description = "If true, player-triggered unlocks across any of this group's combos lock input, smoothly pan the player's camera to the first checkpoint in the matching combo, hold for the unlock animation, then snap the camera back and release input. Applies to every combo the group manages. Bot-triggered transitions skip the cinematic unless `Cinematic on Bot Trigger` is also true.",
                conditional = "Only affects player-triggered unlocks on the satisfied transition.",
                dependsOn = { property = "Button Combo 1" } },
            ["Cinematic Duration"] = { category = "gameplay",
                description = "Seconds the camera holds on the checkpoint after the unlock animation completes, before snapping back to the player. Values below 0.3 are clamped to 0.3.",
                conditional = "Only used when Cinematic Unlock is true.",
                dependsOn = { property = "Cinematic Unlock" } },
            ["Cinematic on Bot Trigger"] = { category = "gameplay",
                description = "If true, bot (NPC) transitions to the satisfied state also play the cinematic — the camera pans for every live player in the area. Default false suppresses the cinematic on bot triggers while still performing the unlock normally.",
                conditional = "Only used when Cinematic Unlock is true.",
                dependsOn = { property = "Cinematic Unlock" } },
        },
        ["Button Effect"] = {
            ["Source Button"] = { category = "gameplay",
                description = "Button whose state transition triggers this effect.",
                required = true },
            ["Event"] = { category = "gameplay",
                description = "Which transition on Source Button triggers the effect." },
            ["Target Button"] = { category = "gameplay",
                description = "Button this effect acts on.",
                required = true },
            ["Action"] = { category = "gameplay",
                description = "What to do to the Target Button when the effect fires." },
        },
        ["Button Group Effect"] = {
            ["Button Group"] = { category = "gameplay",
                description = "Button Group (or Combo Button Group) whose completion transition triggers this effect.",
                required = true },
            ["Event"] = { category = "gameplay",
                description = "Which group transition triggers the effect." },
            ["Target Button"] = { category = "gameplay",
                description = "Button this effect acts on.",
                required = true },
            ["Action"] = { category = "gameplay",
                description = "What to do to the Target Button when the effect fires." },
        },

        -- Cutscene system -----------------------------------------------
        ["Cutscene"] = {
            ["Name"] = { category = "gameplay",
                description = "Unique cutscene identifier within the area.",
                required = true },
            ["Start Step"] = { category = "gameplay",
                description = "First step in the chain (Cutscene Step object).",
                required = true },
            ["Trigger Radius"] = { category = "gameplay",
                description = "If > 0, auto-starts when a player enters a circle of this radius (in map pixels) centered on this Cutscene object's own position. Ignored when the Cutscene object is a rectangle. Small values (32–200) match the tile scale; larger values cover a wider area." },
            ["Once"] = { category = "gameplay",
                description = "If true, plays at most once per player per session." },
        },
        ["Cutscene Step"] = {
            ["Type"] = { category = "gameplay",
                description = "Which action this step performs.",
                required = true },
            ["Next Step"] = { category = "gameplay",
                description = "Step to run after this one. Empty ends the cutscene (for branch types, this is the fallback)." },

            ["Next 1"] = { category = "gameplay",
                description = "On Ask Quiz: step to run when option 1 is chosen.",
                conditional = "Only used when Type == 'Ask Quiz'.",
                dependsOn = { property = "Type", equals = "Ask Quiz" } },
            ["Next 2"] = { category = "gameplay",
                conditional = "Only used when Type == 'Ask Quiz'.",
                dependsOn = { property = "Type", equals = "Ask Quiz" } },
            ["Next 3"] = { category = "gameplay",
                conditional = "Only used when Type == 'Ask Quiz'.",
                dependsOn = { property = "Type", equals = "Ask Quiz" } },
            ["Fail Next"] = { category = "gameplay",
                description = "Step to run when the prompt fails to match Expected.",
                conditional = "Only used when Type == 'Prompt Player' with Expected set.",
                dependsOn = { property = "Type", equals = "Prompt Player" } },

            ["Wait Seconds"] = { category = "gameplay",
                conditional = "Only used when Type == 'Wait'.",
                dependsOn = { property = "Type", equals = "Wait" } },

            ["Actor"] = { category = "gameplay",
                description = "NPC placeholder whose bot moves or poses. Use 'trigger_npc' to reference the NPC that started the cutscene.",
                conditional = "Only used by Move Actor and Set Pose.",
                dependsOn = { property = "Type",
                              oneOf = { "Move Actor", "Set Pose" } } },

            ["Target"] = { category = "gameplay",
                description = "Point object to move to. When set, Target X/Y/Z are ignored. " ..
                              "If Target, Target X/Y/Z, and the step's own placement are all empty, " ..
                              "the step falls back to its own Tiled (x, y, z) as the destination.",
                conditional = "Only used by Move Actor and Move Camera.",
                dependsOn = { property = "Type",
                              oneOf = { "Move Actor", "Move Camera" } } },
            ["Target X"] = { category = "gameplay",
                conditional = "Only used when Target is empty and Type is Move Actor or Move Camera. If Target X/Y/Z are all empty, the step node's own Tiled position is used.",
                dependsOn = { property = "Type",
                              oneOf = { "Move Actor", "Move Camera" } } },
            ["Target Y"] = { category = "gameplay",
                conditional = "Only used when Target is empty and Type is Move Actor or Move Camera. If Target X/Y/Z are all empty, the step node's own Tiled position is used.",
                dependsOn = { property = "Type",
                              oneOf = { "Move Actor", "Move Camera" } } },
            ["Target Z"] = { category = "gameplay",
                conditional = "Only used when Target is empty and Type is Move Actor or Move Camera. If Target X/Y/Z are all empty, the step node's own Tiled position is used.",
                dependsOn = { property = "Type",
                              oneOf = { "Move Actor", "Move Camera" } } },

            ["Move Animation"] = { category = "gameplay",
                description = "Animation played while moving (e.g. WALK_UR).",
                conditional = "Only used by Move Actor.",
                dependsOn = { property = "Type", equals = "Move Actor" } },
            ["Move Direction"] = { category = "gameplay",
                description = "Facing direction during movement.",
                conditional = "Only used by Move Actor.",
                dependsOn = { property = "Type", equals = "Move Actor" } },
            ["Move Speed"] = { category = "gameplay",
                description = "Map units per second during movement.",
                conditional = "Only used by Move Actor.",
                dependsOn = { property = "Type", equals = "Move Actor" } },
            ["End Animation"] = { category = "gameplay",
                description = "Pose held after reaching the target. Leave empty to keep the move animation.",
                conditional = "Only used by Move Actor.",
                dependsOn = { property = "Type", equals = "Move Actor" } },
            ["End Direction"] = { category = "gameplay",
                conditional = "Only used by Move Actor.",
                dependsOn = { property = "Type", equals = "Move Actor" } },
            ["End Hold Seconds"] = { category = "gameplay",
                description = "0 = hold indefinitely (until the next pose step). >0 = hold for that many seconds before the next step runs.",
                conditional = "Only used by Move Actor.",
                dependsOn = { property = "Type", equals = "Move Actor" } },
            ["End Loop"] = { category = "gameplay",
                conditional = "Only used by Move Actor.",
                dependsOn = { property = "Type", equals = "Move Actor" } },

            ["Animation"] = { category = "gameplay",
                description = "Pose animation to set (without moving).",
                conditional = "Only used by Set Pose.",
                dependsOn = { property = "Type", equals = "Set Pose" } },
            ["Direction"] = { category = "gameplay",
                conditional = "Only used by Set Pose.",
                dependsOn = { property = "Type", equals = "Set Pose" } },
            ["Loop"] = { category = "gameplay",
                conditional = "Only used by Set Pose.",
                dependsOn = { property = "Type", equals = "Set Pose" } },
            ["Hold Seconds"] = { category = "gameplay",
                description = "0 = indefinite; >0 = await that long before continuing.",
                conditional = "Only used by Set Pose.",
                dependsOn = { property = "Type", equals = "Set Pose" } },

            ["Speaker"] = { category = "dialogue",
                description = "NPC whose mugshot appears with the message. Empty = the NPC that started the cutscene.",
                conditional = "Only used by Show Message, Ask Quiz, and Prompt Player.",
                dependsOn = { property = "Type",
                              oneOf = { "Show Message", "Ask Quiz", "Prompt Player" } } },
            ["Mugshot Override"] = { category = "appearance",
                description = "'player' for the current player's mug, or a mug asset name to override the speaker's mug.",
                conditional = "Only used by Show Message, Ask Quiz, and Prompt Player.",
                dependsOn = { property = "Type",
                              oneOf = { "Show Message", "Ask Quiz", "Prompt Player" } } },
            ["Text"] = { category = "dialogue",
                conditional = "Only used by Show Message.",
                dependsOn = { property = "Type", equals = "Show Message" } },
            ["Question"] = { category = "dialogue",
                conditional = "Only used by Ask Quiz.",
                dependsOn = { property = "Type", equals = "Ask Quiz" } },
            ["Option 1"] = { category = "dialogue",
                conditional = "Only used by Ask Quiz.",
                dependsOn = { property = "Type", equals = "Ask Quiz" } },
            ["Option 2"] = { category = "dialogue",
                conditional = "Only used by Ask Quiz.",
                dependsOn = { property = "Type", equals = "Ask Quiz" } },
            ["Option 3"] = { category = "dialogue",
                description = "Optional third option; leave empty for a 2-option quiz.",
                conditional = "Only used by Ask Quiz.",
                dependsOn = { property = "Type", equals = "Ask Quiz" } },
            ["Message"] = { category = "dialogue",
                description = "Text shown before the input field appears.",
                conditional = "Only used by Prompt Player.",
                dependsOn = { property = "Type", equals = "Prompt Player" } },
            ["Expected"] = { category = "dialogue",
                description = "If set, the input must match to route via Next Step; otherwise Fail Next runs. Empty accepts any input.",
                conditional = "Only used by Prompt Player.",
                dependsOn = { property = "Type", equals = "Prompt Player" } },

            ["Sound Path"] = { category = "appearance",
                conditional = "Only used by Play Sound.",
                dependsOn = { property = "Type", equals = "Play Sound" } },

            ["Color R"] = { category = "appearance",
                conditional = "Only used by Fade Camera.",
                dependsOn = { property = "Type", equals = "Fade Camera" } },
            ["Color G"] = { category = "appearance",
                conditional = "Only used by Fade Camera.",
                dependsOn = { property = "Type", equals = "Fade Camera" } },
            ["Color B"] = { category = "appearance",
                conditional = "Only used by Fade Camera.",
                dependsOn = { property = "Type", equals = "Fade Camera" } },
            ["Color A"] = { category = "appearance",
                conditional = "Only used by Fade Camera.",
                dependsOn = { property = "Type", equals = "Fade Camera" } },

            ["Duration"] = { category = "gameplay",
                conditional = "Only used by Fade Camera and Move Camera.",
                dependsOn = { property = "Type",
                              oneOf = { "Fade Camera", "Move Camera" } } },

            ["Event Name"] = { category = "advanced",
                description = "ezbus event name to emit. Payload includes player_id, area_id, cutscene_name.",
                conditional = "Only used by Emit Event.",
                dependsOn = { property = "Type", equals = "Emit Event" } },
        },
    }
}

-- ----------------------------------------------------------------------
-- Indy Trains. Keep the existing project's numeric IDs stable on reimport.
local trainTypes = {}
local function trainEnum(name,values)
    Enums[name]={type="string",values=values}
    trainTypes[name]=true
end
trainEnum("IndyTrainKind",{"Passenger","Cargo"})
trainEnum("IndyTrainColor",{"Orange","Blue","Gray","Red","Cyan","Green"})
trainEnum("IndyTrainDirection",{"Auto","Down Right","Down Left","Up Left","Up Right"})
trainEnum("IndyDestination",{"Area","Server","Label","Message"})

local function trainClass(name,color,description,members)
    trainTypes[name]=true
    object_types[#object_types+1]={name=name,color=color,members=members or {},useAs={"object"}}
    META.classes[name]={category="gameplay",description=description}
end
trainClass("Train Config","#e49428",
    "Name the train and link same-map points on one tile axis. Passenger trains need a stop between the endpoints. Cargo loops only need start and end. Add Driver Texture and Driver Animation strings for custom artwork.",{
    prop("Train ID","string",""),prop("Train Type","string","Passenger","IndyTrainKind"),
    prop("Start Point","object",0),prop("Stop Point","object",0),prop("End Point","object",0),
    prop("Platform","object",0),prop("Boarding Point","object",0),prop("Exit Point","object",0),
    prop("Alignment Profile","object",0),prop("Speed","float",1),
    prop("Color","string","Orange","IndyTrainColor"),
    prop("Direction","string","Auto","IndyTrainDirection"),
    prop("Track Z","float",-1),prop("Platform Z","float",-1),
    prop("Car Count","int",1),prop("Car Spacing","float",1),
    prop("Passenger Car","int",1),prop("Calibration","bool",false)
})
META.properties["Train Config"]={
    ["Car Count"]={category="appearance",description="Total number of cars behind the engine, from 1 to 8. One rider per passenger trip."},
    ["Car Spacing"]={category="appearance",description="Distance between car origins in tiles, greater than zero and at most 8. Extend clear track behind Start."},
    ["Passenger Car"]={category="gameplay",description="Seat the Navi in this car, counted from 1 behind the engine. Ignored for cargo."},
    ["Calibration"]={category="advanced",description="Test maps only. Anyone using this passenger conductor can open a temporary shared preview. Disable before deployment."},
    ["Train ID"]={category="gameplay",description="Leave blank to use the object name. Match this ID between areas."},
    ["Speed"]={category="gameplay",description="Positive multiplier. One gives four tiles per second before easing."},
    ["Track Z"]={category="advanced",description="Use -1 for each point's own layer. Zero forces ground level."},
    ["Platform Z"]={category="advanced",description="Use -1 to infer from platform, exit, boarding, conductor or stop, in that order."},
    ["Direction"]={category="advanced",description="Auto uses endpoint order. Manual direction must agree with the track."},
    ["Alignment Profile"]={category="appearance",description="Optional shared Train Profile. Matching custom float properties on the train take priority."}
}
trainClass("Train Start","#39b878","Point where the train appears. Place on the track layer.")
trainClass("Train Stop","#ffd158","Point where passengers board and disembark. Keep between start and end.")
trainClass("Train End","#d54a55","Point where the train leaves the map.")
trainClass("Train Platform","#5e9dd8","Optional rectangle supplying platform elevation. It does not add collision.")
trainClass("Train Boarding Point","#43c6cd","Optional walk waypoint before boarding. Place on clear floor.")
trainClass("Train Exit Point","#cc89ef","Optional exact landing position for the Navi. Place on clear floor.")
local offsets={}
for _,role in ipairs({"Passenger","Driver","Engine","Car","Pedestal","Lightpath","Exit"}) do
    for _,axis in ipairs({"X","Y","Z"}) do
        offsets[#offsets+1]=prop(role.." "..axis.." Offset","float",0)
    end
end
trainClass("Train Profile","#ae79d0","Reusable alignment offsets in tile units. Z changes depth with projection compensation. Adjust X and Y to move artwork visually. An explicit exit point overrides exit offsets.",offsets)
trainClass("Conductor","#67cc93",
    "Link Train to a local Train Config. Add numbered string properties for further destinations, starting with 2 Area. Use Area for map IDs, Server for host:port,area,train, Message for dialogue or Label for headings. Optional sprite and mug overrides use Texture, Animation, Mug Texture and Mug Animation.",{
    prop("Train","object",0),prop("1 Area","string",""),prop("1 Name","string",""),
    prop("1 Type","string","Area","IndyDestination"),prop("1 Train","string","")
})
META.properties.Conductor={
    ["1 Train"]={category="gameplay",description="Optional train ID at the destination. Defaults to this station's train ID."},
    ["1 Name"]={category="appearance",description="Optional display label. Defaults to the destination value."}
}

local encounterTypes={}
local function encounterClass(name,description,members)
    encounterTypes[name]=true
    object_types[#object_types+1]={name=name,color="#cf6757",members=members,useAs={"object"}}
    META.classes[name]={category="gameplay",description=description}
end
encounterClass("Encounter Trigger","Radius trigger. Link one Encounter Config or Chain. Once persists a completed victory.",{
    prop("Radius","float",1),prop("Once","bool",false),prop("Encounter Config","object",0),prop("Chain","object",0)})
encounterClass("Encounter Pool","Comma-separated regular encounter names. Blank includes all regular encounters at their existing weights.",{prop("Names","string","")})
encounterClass("Encounter Modifier","Zero keeps the authored scale. HP multipliers require explicit max_hp.",{prop("Scale","float",0),prop("HP Multiplier","float",1)})
encounterClass("Encounter Effects","Comma-separated package effect names applied to the fight.",{prop("Names","string","")})
encounterClass("Encounter Rewards","Optionally suppress the normal rewards for this fight.",{prop("Disable","bool",false)})
encounterClass("Encounter Chain","Ordered comma-separated local Encounter Config object IDs. Stop on the first non-win.",{
    prop("Configs","string",""),prop("Final Only","bool",true)})

-- Schema validation
-- ----------------------------------------------------------------------
local function validate_schema()
    local errors = {}
    local function err(fmt, ...)
        errors[#errors+1] = string.format(fmt, ...)
    end

    local seen_classes = {}
    for _, ot in ipairs(object_types) do
        if seen_classes[ot.name] then
            err("duplicate class name: %s", ot.name)
        end
        seen_classes[ot.name] = true
    end

    for _, ot in ipairs(object_types) do
        local seen = {}
        for i, p in ipairs(ot.members) do
            if type(p.name) ~= "string" or p.name == "" then
                err("%s: member #%d has no name", ot.name, i)
            else
                if seen[p.name] then
                    err("%s: duplicate property '%s'", ot.name, p.name)
                end
                seen[p.name] = true
                if p.propertyType and not Enums[p.propertyType] then
                    err("%s.%s: propertyType '%s' not declared in Enums",
                        ot.name, p.name, tostring(p.propertyType))
                end
                if p.propertyType and Enums[p.propertyType] then
                    local enum = Enums[p.propertyType]
                    if enum.type ~= p.type then
                        err("%s.%s: enum '%s' storage type mismatch (%s vs %s)",
                            ot.name, p.name, p.propertyType, p.type, enum.type)
                    end
                    if p.value ~= nil and p.value ~= "" then
                        local valid = false
                        for _, value in ipairs(enum.values) do
                            if value == p.value then valid = true; break end
                        end
                        if not valid then
                            err("%s.%s: default '%s' is not a value of enum '%s'",
                                ot.name, p.name, tostring(p.value), p.propertyType)
                        end
                    end
                end
            end
        end

        local meta = META.properties[ot.name] or {}
        for pname, pm in pairs(meta) do
            local dep = pm.dependsOn
            if dep and type(dep.property) == "string" then
                if not seen[dep.property] then
                    err("%s.%s: dependsOn references unknown property '%s'",
                        ot.name, pname, dep.property)
                end
            end
        end
    end

    return #errors == 0, errors
end

-- ----------------------------------------------------------------------
local METADATA_FIELDS = {
    category = true, required = true, description = true,
    conditional = true, dependsOn = true,
}

local function strip_member(p)
    local out = {}
    for k, v in pairs(p) do
        if not METADATA_FIELDS[k] then out[k] = v end
    end
    return out
end

local function strip_class_members(members)
    local out = {}
    for i, p in ipairs(members) do
        out[i] = strip_member(p)
    end
    return out
end

local function build_tiled_types()
    local output = {}
    local id = 1

    local enum_names = {}
    for name in pairs(Enums) do enum_names[#enum_names+1] = name end
    table.sort(enum_names)

    for _, enum_name in ipairs(enum_names) do
        local enum = Enums[enum_name]
        table.insert(output, {
            id = id,
            name = enum_name,
            storageType = enum.type,
            type = "enum",
            values = enum.values,
            valuesAsFlags = false,
        })
        id = id + 1
    end

    for _, ot in ipairs(object_types) do
        table.insert(output, {
            id = id,
            name = ot.name,
            color = ot.color,
            drawFill = true,
            type = "class",
            useAs = ot.useAs or { "object" },
            members = strip_class_members(ot.members),
        })
        id = id + 1
    end

    -- Append new types after the established IDs so importing over an
    -- existing project keeps references to the original classes intact.
    local additions={LiberationAttackCycle=true,LiberationAttackEffect=true,
        LiberationAttackMotion=true,LiberationAttackProfile=true,
        LiberationMovementStyle=true,LiberationTargeting=true,["Attack Config"]=true}
    local ordered={}
    for group=1,5 do
        for _,entry in ipairs(output) do
            local bucket=entry.name:match("^LiberationWeather") and 5 or encounterTypes[entry.name] and 4 or trainTypes[entry.name] and 3 or (additions[entry.name] and 2 or 1)
            if bucket==group then
                entry.id=#ordered+1
                ordered[entry.id]=entry
            end
        end
    end
    return ordered
end

-- ----------------------------------------------------------------------
local function lua_quote(s)
    return string.format("%q", s)
end

local function serialize_value(v, indent)
    indent = indent or ""
    local t = type(v)
    if t == "string"  then return lua_quote(v) end
    if t == "number"  then return tostring(v) end
    if t == "boolean" then return v and "true" or "false" end
    if t == "table" then
        local inner = indent .. "  "
        local is_array = #v > 0
        if is_array then
            for k in pairs(v) do
                if type(k) ~= "number" then is_array = false; break end
            end
        end
        if is_array then
            local parts = {}
            for _, x in ipairs(v) do
                parts[#parts+1] = serialize_value(x, inner)
            end
            return "{ " .. table.concat(parts, ", ") .. " }"
        else
            local keys = {}
            for k in pairs(v) do keys[#keys+1] = k end
            table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
            local parts = {}
            for _, k in ipairs(keys) do
                local key_repr
                if type(k) == "string" then
                    key_repr = "[" .. lua_quote(k) .. "]"
                else
                    key_repr = "[" .. tostring(k) .. "]"
                end
                parts[#parts+1] = inner .. key_repr .. " = " .. serialize_value(v[k], inner)
            end
            return "{\n" .. table.concat(parts, ",\n") .. "\n" .. indent .. "}"
        end
    end
    return "nil"
end

local function merge_member_meta(ot, p)
    local out = {}
    for k, v in pairs(p) do out[k] = v end
    local pm = (META.properties[ot.name] or {})[p.name]
    if pm then
        for k, v in pairs(pm) do out[k] = v end
    end
    return out
end

local function build_schema_lua()
    local lines = {}
    local function w(s) lines[#lines+1] = s end

    w("-- Auto-generated by generate-ezlibs-tiled.lua. Do not edit by hand.")
    w("return {")
    w("  enums = {")
    local enum_names = {}
    for name in pairs(Enums) do enum_names[#enum_names+1] = name end
    table.sort(enum_names)
    for _, name in ipairs(enum_names) do
        local e = Enums[name]
        w("    [" .. lua_quote(name) .. "] = { type = " ..
          lua_quote(e.type) .. ", values = " ..
          serialize_value(e.values, "      ") .. " },")
    end
    w("  },")

    w("  classes = {")
    for _, ot in ipairs(object_types) do
        local cm = META.classes[ot.name] or {}
        w("    [" .. lua_quote(ot.name) .. "] = {")
        w("      color = " .. lua_quote(ot.color) .. ",")
        if cm.category    then w("      category    = " .. lua_quote(cm.category) .. ",") end
        if cm.description then w("      description = " .. lua_quote(cm.description) .. ",") end
        w("      members = {")
        for _, p in ipairs(ot.members) do
            local merged = merge_member_meta(ot, p)
            w("        " .. serialize_value(merged, "        ") .. ",")
        end
        w("      },")
        w("    },")
    end
    w("  },")
    w("}")
    return table.concat(lines, "\n")
end

-- ----------------------------------------------------------------------
local CATEGORY_ORDER = {
    appearance = 1, dialogue = 2, gameplay = 3, advanced = 4,
}

local function md_escape(s)
    if type(s) ~= "string" then return "" end
    s = s:gsub("|", "\\|"):gsub("\n", "<br>")
    return s
end

local function fmt_default(v)
    if v == nil then return "" end
    local t = type(v)
    if t == "string"  then
        if v == "" then return "`\"\"`" end
        return "`" .. v .. "`"
    end
    if t == "boolean" then return v and "true" or "false" end
    if t == "number"  then return tostring(v) end
    return "`" .. md_escape(tostring(v)) .. "`"
end

local function fmt_type(p)
    local base = p.type or "any"
    if p.propertyType then
        return base .. " (" .. p.propertyType .. ")"
    end
    return base
end

local function category_of(ot_name, p)
    local pm = (META.properties[ot_name] or {})[p.name] or {}
    if pm.category then return pm.category end
    local cm = META.classes[ot_name] or {}
    return cm.category
end

local function required_of(ot_name, p)
    local pm = (META.properties[ot_name] or {})[p.name] or {}
    return pm.required == true
end

local function description_of(ot_name, p)
    local pm = (META.properties[ot_name] or {})[p.name] or {}
    return pm.description or ""
end

local function conditional_of(ot_name, p)
    local pm = (META.properties[ot_name] or {})[p.name] or {}
    local out = pm.conditional
    if pm.dependsOn then
        local d = pm.dependsOn
        local expr
        if d.equals ~= nil then
            expr = "`" .. d.property .. "` == `" .. tostring(d.equals) .. "`"
        elseif d.oneOf then
            local parts = {}
            for _, x in ipairs(d.oneOf) do
                parts[#parts+1] = "`" .. tostring(x) .. "`"
            end
            expr = "`" .. d.property .. "` in {" .. table.concat(parts, ", ") .. "}"
        else
            expr = "`" .. d.property .. "` is set"
        end
        out = (out and (out .. " ") or "") .. "Only meaningful when " .. expr .. "."
    end
    return out
end

local function build_reference_md()
    local lines = {}
    local function w(s) lines[#lines+1] = s or "" end

    w("# Tiled Reference")
    w("")
    w("Auto-generated from `generate-ezlibs-tiled.lua`. Do not edit by hand.")
    w("")

    w("## Enums")
    w("")
    local enum_names = {}
    for name in pairs(Enums) do enum_names[#enum_names+1] = name end
    table.sort(enum_names)
    for _, name in ipairs(enum_names) do
        w("### " .. name)
        w("")
        for _, v in ipairs(Enums[name].values) do
            w("- `" .. tostring(v) .. "`")
        end
        w("")
    end

    w("## Classes")
    w("")
    for _, ot in ipairs(object_types) do
        local cm = META.classes[ot.name] or {}
        w("### " .. ot.name)
        if cm.category then w("**Category:** " .. cm.category) end
        if cm.description then w(cm.description) end
        w("")

        local sorted = {}
        for i, p in ipairs(ot.members) do sorted[i] = p end
        table.sort(sorted, function(a, b)
            local ca = CATEGORY_ORDER[category_of(ot.name, a) or ""] or 99
            local cb = CATEGORY_ORDER[category_of(ot.name, b) or ""] or 99
            if ca ~= cb then return ca < cb end
            return a.name < b.name
        end)

        w("| Property | Type | Required | Default | Category | Description |")
        w("|---|---|---|---|---|---|")
        for _, p in ipairs(sorted) do
            w(string.format("| `%s` | %s | %s | %s | %s | %s |",
                p.name,
                fmt_type(p),
                required_of(ot.name, p) and "yes" or "",
                fmt_default(p.value),
                category_of(ot.name, p) or "",
                md_escape(description_of(ot.name, p))))
        end
        w("")

        if cm.numberedTemplates and #cm.numberedTemplates > 0 then
            local parts = {}
            for _, prefix in ipairs(cm.numberedTemplates) do
                parts[#parts+1] = "`" .. prefix .. "N`"
            end
            w("**Template properties:** " .. table.concat(parts, ", ")
                .. " — add additional numbered instances manually in Tiled.")
            w("")
        end

        local has_cond = false
        for _, p in ipairs(sorted) do
            local note = conditional_of(ot.name, p)
            if note and note ~= "" then
                if not has_cond then
                    w("**Conditional properties**")
                    w("")
                    has_cond = true
                end
                w("- `" .. p.name .. "`: " .. note)
            end
        end
        if has_cond then w("") end
    end

    return table.concat(lines, "\n")
end

-- ----------------------------------------------------------------------
-- Directory helpers
-- ----------------------------------------------------------------------
local function dirname(p)
    return p:match("^(.*[/\\])") or ""
end

local function script_dirname()
    local a = arg and arg[0]
    if type(a) == "string"
        and (a:find("generate%-ezlibs%-tiled%.lua")
             or a:find("generate_tiled_types_json.lua")) then
        local d = a:match("^(.*[/\\])")
        if d and d ~= "" then return d end
        return "./"
    end
    return nil
end

local function main(output_path, pretty)
    output_path = output_path or "ezlibs-tiled-types.json"
    pretty = pretty or false

    local ok, errors = validate_schema()
    if not ok then
        io.stderr:write("Schema validation failed:\n")
        for _, e in ipairs(errors) do
            io.stderr:write("  - " .. e .. "\n")
        end
        error("aborting due to schema errors")
    end

    local types = build_tiled_types()
    do
        local f, err = io.open(output_path, "w")
        if not f then
            error("Could not open " .. output_path .. " for writing: " .. tostring(err))
        end
        f:write(json.encode(types, pretty))
        f:close()
        print("Generated Tiled types: " .. output_path)
    end

    local json_dir = dirname(output_path)
    if json_dir == "" then json_dir = "./" end
    local script_dir = script_dirname() or json_dir

    do
        local path = script_dir .. "ezlibs-tiled-schema.lua"
        local f = assert(io.open(path, "w"))
        f:write(build_schema_lua())
        f:write("\n")
        f:close()
        print("Generated runtime schema: " .. path)
    end

    do
        local path = script_dir .. "ezlibs-tiled-reference.md"
        local f = assert(io.open(path, "w"))
        f:write(build_reference_md())
        f:write("\n")
        f:close()
        print("Generated reference doc: " .. path)
    end
end

if arg and arg[0] and (arg[0]:find("generate%-ezlibs%-tiled%.lua")
                       or arg[0]:find("generate_tiled_types_json.lua")) then
    if arg[1] == "--update-trains" then
        main(arg[2])
        local python = package.config:sub(1,1) == "\\" and "python" or "python3"
        local ok = os.execute(python .. " scripts/ezlibs-scripts/update-indy-trains.py --apply")
        if ok ~= true and ok ~= 0 then error("Train map migration failed") end
    elseif arg[1] == "--update-party-regions" then
        main(arg[2])
        local ok = os.execute("python3 scripts/ezlibs-scripts/update-liberation-party-regions.py --apply")
        if ok ~= true and ok ~= 0 then error("Party region map migration failed") end
    else
        main(arg[1])
    end
else
    return { generate = main }
end