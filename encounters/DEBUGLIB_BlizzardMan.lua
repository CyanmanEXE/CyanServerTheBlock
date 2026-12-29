-- DEBUGLIB | BlizzardMan | Liberation scale tests
return {
    bosses = {
        {
            enemies = {
                {
                    name = "BlizzardMan",
                    rank = 1,
                },
            },
            freedom_mission = {
                enabled = true,
                player_can_flip = false,
                turn_count = 3,
            },
            name = "BlizzardMan_Base",
            no_battle_rewards = true,
            obstacles = {},
            parser = "liberation",
            path = "/server/assets/ezlibs-assets/ezencounters/ezencounters.zip",
            positions = {
                {0, 0, 0, 0, 0, 0},
                {0, 0, 0, 0, 1, 0},
                {0, 0, 0, 0, 0, 0},
            },
            tiles = {
                {1, 1, 1, 1, 1, 1},
                {1, 1, 1, 1, 1, 1},
                {1, 1, 1, 1, 1, 1},
            },
            weight = 0,
        },
        {
            enemies = {
                {
                    name = "BlizzardMan",
                    rank = 2,
                },
            },
            freedom_mission = {
                enabled = true,
                player_can_flip = false,
                turn_count = 3,
            },
            name = "BlizzardMan_Alpha",
            no_battle_rewards = true,
            obstacles = {},
            parser = "liberation",
            path = "/server/assets/ezlibs-assets/ezencounters/ezencounters.zip",
            positions = {
                {0, 0, 0, 0, 0, 0},
                {0, 0, 0, 0, 1, 0},
                {0, 0, 0, 0, 0, 0},
            },
            tiles = {
                {1, 1, 1, 1, 1, 1},
                {1, 1, 1, 1, 1, 1},
                {1, 1, 1, 1, 1, 1},
            },
            weight = 0,
        },
        {
            enemies = {
                {
                    name = "BlizzardMan",
                    rank = 3,
                },
            },
            freedom_mission = {
                enabled = true,
                player_can_flip = false,
                turn_count = 3,
            },
            name = "BlizzardMan_Beta",
            no_battle_rewards = true,
            obstacles = {},
            parser = "liberation",
            path = "/server/assets/ezlibs-assets/ezencounters/ezencounters.zip",
            positions = {
                {0, 0, 0, 0, 0, 0},
                {0, 0, 0, 0, 1, 0},
                {0, 0, 0, 0, 0, 0},
            },
            tiles = {
                {1, 1, 1, 1, 1, 1},
                {1, 1, 1, 1, 1, 1},
                {1, 1, 1, 1, 1, 1},
            },
            weight = 0,
        },
        {
            enemies = {
                {
                    name = "BlizzardMan",
                    rank = 4,
                },
            },
            freedom_mission = {
                enabled = true,
                player_can_flip = false,
                turn_count = 3,
            },
            name = "BlizzardMan_Omega",
            no_battle_rewards = true,
            obstacles = {},
            parser = "liberation",
            path = "/server/assets/ezlibs-assets/ezencounters/ezencounters.zip",
            positions = {
                {0, 0, 0, 0, 0, 0},
                {0, 0, 0, 0, 1, 0},
                {0, 0, 0, 0, 0, 0},
            },
            tiles = {
                {1, 1, 1, 1, 1, 1},
                {1, 1, 1, 1, 1, 1},
                {1, 1, 1, 1, 1, 1},
            },
            weight = 0,
        },
        {
            enemies = {
                {
                    name = "BlizzardMan",
                    rank = 6,
                },
            },
            freedom_mission = {
                enabled = true,
                player_can_flip = false,
                turn_count = 3,
            },
            name = "BlizzardMan_DS",
            no_battle_rewards = true,
            obstacles = {},
            parser = "liberation",
            path = "/server/assets/ezlibs-assets/ezencounters/ezencounters.zip",
            positions = {
                {0, 0, 0, 0, 0, 0},
                {0, 0, 0, 0, 1, 0},
                {0, 0, 0, 0, 0, 0},
            },
            tiles = {
                {1, 1, 1, 1, 1, 1},
                {1, 1, 1, 1, 1, 1},
                {1, 1, 1, 1, 1, 1},
            },
            weight = 0,
        },
    },
    encounter_chance_per_step = 0.05,
    encounters = {
        {
            enemies = {
                {
                    name = "BlizzardMan",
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
            positions = {
                {0, 0, 0, 0, 0, 0},
                {0, 0, 0, 0, 1, 0},
                {0, 0, 0, 0, 0, 0},
            },
            tiles = {
                {1, 1, 1, 1, 1, 1},
                {1, 1, 1, 1, 1, 1},
                {1, 1, 1, 1, 1, 1},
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
                    max_hp = 400,
                    name = "BlizzardMan",
                    rank = 1,
                    starting_hp = 400,
                },
            },
            freedom_mission = {
                enabled = true,
                player_can_flip = false,
                turn_count = 3,
            },
            name = "Hole_BlizzardMan_Small",
            no_battle_rewards = true,
            obstacles = {},
            parser = "liberation",
            path = "/server/assets/ezlibs-assets/ezencounters/ezencounters.zip",
            positions = {
                {0, 0, 0, 0, 0, 0},
                {0, 0, 0, 0, 1, 0},
                {0, 0, 0, 0, 0, 0},
            },
            tiles = {
                {1, 1, 1, 1, 1, 1},
                {1, 1, 1, 1, 1, 1},
                {1, 1, 1, 1, 1, 1},
            },
            weight = 1,
        },
        {
            enemies = {
                {
                    max_hp = 600,
                    name = "BlizzardMan",
                    rank = 2,
                    starting_hp = 600,
                },
            },
            freedom_mission = {
                enabled = true,
                player_can_flip = false,
                turn_count = 3,
            },
            name = "Hole_BlizzardMan_Medium",
            no_battle_rewards = true,
            obstacles = {},
            parser = "liberation",
            path = "/server/assets/ezlibs-assets/ezencounters/ezencounters.zip",
            positions = {
                {0, 0, 0, 0, 0, 0},
                {0, 0, 0, 0, 1, 0},
                {0, 0, 0, 0, 0, 0},
            },
            tiles = {
                {1, 1, 1, 1, 1, 1},
                {1, 1, 1, 1, 1, 1},
                {1, 1, 1, 1, 1, 1},
            },
            weight = 1,
        },
        {
            enemies = {
                {
                    max_hp = 1200,
                    name = "BlizzardMan",
                    rank = 3,
                    starting_hp = 1200,
                },
            },
            freedom_mission = {
                enabled = true,
                player_can_flip = false,
                turn_count = 3,
            },
            name = "Hole_BlizzardMan_Large",
            no_battle_rewards = true,
            obstacles = {},
            parser = "liberation",
            path = "/server/assets/ezlibs-assets/ezencounters/ezencounters.zip",
            positions = {
                {0, 0, 0, 0, 0, 0},
                {0, 0, 0, 0, 1, 0},
                {0, 0, 0, 0, 0, 0},
            },
            tiles = {
                {1, 1, 1, 1, 1, 1},
                {1, 1, 1, 1, 1, 1},
                {1, 1, 1, 1, 1, 1},
            },
            weight = 1,
        },
    },
}
