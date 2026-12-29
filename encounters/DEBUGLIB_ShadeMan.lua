-- DEBUGLIB | ShadeMan | Liberation scale tests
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
                    name = "ShadeMan",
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
    minimum_steps_before_encounter = 80,
    persistent_health = false,
    special_encounters = {
        {
            enemies = {
                {
                    max_hp = 600,
                    name = "ShadeMan",
                    rank = 1,
                    starting_hp = 600,
                },
            },
            freedom_mission = {
                enabled = true,
                player_can_flip = false,
                turn_count = 3,
            },
            name = "Hole_ShadeMan_Small",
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
            weight = 1,
        },
        {
            enemies = {
                {
                    max_hp = 1200,
                    name = "ShadeMan",
                    rank = 1,
                    starting_hp = 1200,
                },
            },
            freedom_mission = {
                enabled = true,
                player_can_flip = false,
                turn_count = 3,
            },
            name = "Hole_ShadeMan_Medium",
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
            weight = 1,
        },
        {
            enemies = {
                {
                    max_hp = 2400,
                    name = "ShadeMan",
                    rank = 1,
                    starting_hp = 2400,
                },
            },
            freedom_mission = {
                enabled = true,
                player_can_flip = false,
                turn_count = 3,
            },
            name = "Hole_ShadeMan_Large",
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
            weight = 1,
        },
    },
}
