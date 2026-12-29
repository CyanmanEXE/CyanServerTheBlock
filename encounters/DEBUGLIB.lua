-- DEBUGLIB | Mettaur | Liberation scale tests
return {
    bosses = {
        {
            enemies = {
                {
                    name = "ShadeMan",
                    rank = 1,
                },
            },
            freedom_mission = {
                enabled = true,
                player_can_flip = false,
                turn_count = 3,
            },
            name = "ShadeMan",
            no_battle_rewards = true,
            obstacle_positions = {
                {0, 0, 0, 0, 0, 0},
                {0, 0, 0, 0, 0, 0},
                {0, 0, 0, 0, 0, 0},
            },
            obstacles = {},
            parser = "liberation",
            path = "/server/assets/ezlibs-assets/ezencounters/ezencounters.zip",
            player_positions = {
                {0, 0, 0, 0, 0, 0},
                {0, 1, 0, 0, 0, 0},
                {0, 0, 0, 0, 0, 0},
            },
            positions = {
                {0, 0, 0, 0, 0, 0},
                {0, 0, 0, 0, 1, 0},
                {0, 0, 0, 0, 0, 0},
            },
            teams = {
                {2, 2, 2, 1, 1, 1},
                {2, 2, 2, 1, 1, 1},
                {2, 2, 2, 1, 1, 1},
            },
            tiles = {
                {1, 1, 1, 1, 1, 1},
                {1, 1, 1, 1, 1, 1},
                {1, 1, 1, 1, 1, 1},
            },
            weight = 10,
        },
    },
    encounter_chance_per_step = 0.05,
    encounters = {
        {
            enemies = {
                {
                    name = "Mettaur",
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
                    name = "Mettaur",
                    rank = 1,
                },
            },
            freedom_mission = {
                enabled = true,
                player_can_flip = false,
                turn_count = 3,
            },
            name = "Mettaur",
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
                    max_hp = 40,
                    name = "Mettaur",
                    rank = 1,
                    starting_hp = 40,
                },
            },
            freedom_mission = {
                enabled = true,
                player_can_flip = false,
                turn_count = 3,
            },
            name = "Hole_Mettaur_Small",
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
                    name = "Mettaur",
                    rank = 1,
                    starting_hp = 240,
                },
            },
            freedom_mission = {
                enabled = true,
                player_can_flip = false,
                turn_count = 3,
            },
            name = "Hole_Mettaur_Medium",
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
                    name = "Mettaur",
                    rank = 1,
                    starting_hp = 1200,
                },
            },
            freedom_mission = {
                enabled = true,
                player_can_flip = false,
                turn_count = 3,
            },
            name = "Hole_Mettaur_Large",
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
