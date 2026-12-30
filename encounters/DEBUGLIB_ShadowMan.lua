-- DEBUGLIB | ShadowMan | Liberation scale tests
return {
    bosses = {},
    encounter_chance_per_step = 0.05,
    encounters = {
        {
            enemies = {
                {
                    name = "ShadowManPoN",
                    rank = 1,
                },
            },
            freedom_mission = {
                enabled = true,
                player_can_flip = false,
                turn_count = 3,
            },
            name = "Encounter1",
            no_battle_rewards = true,
            obstacles = {},
            parser = "liberation",
            path = "/server/assets/ezlibs-assets/ezencounters/ezencounters.zip",
            player_positions = {
                {0, 0, 0, 0, 0, 0},
                {0, 1, 0, 0, 0, 0},
                {0, 0, 0, 0, 0, 0},
            },
            positions = {
                {0, 0, 0, 1, 0, 0},
                {0, 0, 0, 0, 0, 0},
                {0, 0, 0, 0, 0, 0},
            },
            weight = 10,
        },
    },
    minimum_steps_before_encounter = 80,
    persistent_health = false,
    special_encounters = {
        {
            enemies = {
                {
                    name = "ShadowManPoN",
                    rank = 1,
                },
            },
            freedom_mission = {
                enabled = true,
                player_can_flip = false,
                turn_count = 3,
            },
            name = "AutoScale_ShadowMan",
            no_battle_rewards = true,
            obstacles = {},
            parser = "liberation",
            path = "/server/assets/ezlibs-assets/ezencounters/ezencounters.zip",
            player_positions = {
                {0, 0, 0, 0, 0, 0},
                {0, 1, 0, 0, 0, 0},
                {0, 0, 0, 0, 0, 0},
            },
            positions = {
                {0, 0, 0, 1, 0, 0},
                {0, 0, 0, 0, 0, 0},
                {0, 0, 0, 0, 0, 0},
            },
            weight = 10,
        },
        {
            enemies = {
                {
                    max_hp = 80,
                    name = "ShadowManPoN",
                    rank = 1,
                    starting_hp = 80,
                },
            },
            freedom_mission = {
                enabled = true,
                player_can_flip = false,
                turn_count = 3,
            },
            name = "Hole_ShadowMan_Small",
            no_battle_rewards = true,
            obstacles = {},
            parser = "liberation",
            path = "/server/assets/ezlibs-assets/ezencounters/ezencounters.zip",
            player_positions = {
                {0, 0, 0, 0, 0, 0},
                {0, 1, 0, 0, 0, 0},
                {0, 0, 0, 0, 0, 0},
            },
            positions = {
                {0, 0, 0, 1, 0, 0},
                {0, 0, 0, 0, 0, 0},
                {0, 0, 0, 0, 0, 0},
            },
            weight = 1,
        },
        {
            enemies = {
                {
                    max_hp = 240,
                    name = "ShadowManPoN",
                    rank = 1,
                    starting_hp = 240,
                },
            },
            freedom_mission = {
                enabled = true,
                player_can_flip = false,
                turn_count = 3,
            },
            name = "Hole_ShadowMan_Medium",
            no_battle_rewards = true,
            obstacles = {},
            parser = "liberation",
            path = "/server/assets/ezlibs-assets/ezencounters/ezencounters.zip",
            player_positions = {
                {0, 0, 0, 0, 0, 0},
                {0, 1, 0, 0, 0, 0},
                {0, 0, 0, 0, 0, 0},
            },
            positions = {
                {0, 0, 0, 1, 0, 0},
                {0, 0, 0, 0, 0, 0},
                {0, 0, 0, 0, 0, 0},
            },
            weight = 1,
        },
        {
            enemies = {
                {
                    max_hp = 1200,
                    name = "ShadowManPoN",
                    rank = 1,
                    starting_hp = 1200,
                },
            },
            freedom_mission = {
                enabled = true,
                player_can_flip = false,
                turn_count = 3,
            },
            name = "Hole_ShadowMan_Large",
            no_battle_rewards = true,
            obstacles = {},
            parser = "liberation",
            path = "/server/assets/ezlibs-assets/ezencounters/ezencounters.zip",
            player_positions = {
                {0, 0, 0, 0, 0, 0},
                {0, 1, 0, 0, 0, 0},
                {0, 0, 0, 0, 0, 0},
            },
            positions = {
                {0, 0, 0, 1, 0, 0},
                {0, 0, 0, 0, 0, 0},
                {0, 0, 0, 0, 0, 0},
            },
            weight = 1,
        },
    },
}
