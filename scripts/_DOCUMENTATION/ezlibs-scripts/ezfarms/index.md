# 📄 `scripts/ezlibs-scripts/ezfarms.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../ezlibs-scripts/ezfarms.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 105 | `calculate_plant_sell_price(plant_name)` |
| 118 | `calculate_plant_gid(plant_name, growth_stage)` |
| 136 | `determine_growth_stage(plant_name, elapsed_since_planted, elpased_since_water, death_time)` |
| 157 | `update_tile(current_time, loc_string, area_weather)` |
| 256 | `load_farm()` |
| 271 | `update_all_tiles()` |
| 290 | `ezfarms.handle_player_join(player_id)` |
| 299 | `ezfarms.on_tick(delta_time)` |
| 314 | `ezfarms.handle_post_selection(player_id, post_id)` |
| 338 | `ezfarms.handle_board_close(player_id)` |
| 342 | `try_buy_seed(player_id, plant_name)` |
| 355 | `list_plants(player_id)` |
| 373 | `action(npc, player_id, dialogue)` |
| 389 | `ezfarms.list_player_tools(player_id)` |
| 404 | `ezfarms.open_held_item_select(player_id)` |
| 416 | `get_location_string(x, y, z)` |
| 420 | `till_tile(tile, x, y, z, player_id)` |
| 443 | `ezfarms.handle_object_interaction(player_id, object_id)` |
| 468 | `water_tile(tile, tile_loc_string, player_id, safe_secret)` |
| 488 | `plant(tile_loc_string, player_id, seed, current_time)` |
| 505 | `deleet_plant(tile_loc_string, current_time)` |
| 516 | `scythe_plant(tile_loc_string, current_time, prexisting_plant, player_id)` |
| 527 | `harvest(tile_loc_string, player_id, safe_secret, current_time)` |
| 538 | `describe_growth_state(growth_stage)` |
| 542 | `try_harvest(tile_loc_string, prexisting_plant, player_id, safe_secret, current_time)` |
| 559 | `try_plant_seed(tile, tile_loc_string, player_id, seed)` |
| 573 | `ezfarms.handle_tile_interaction(player_id, x, y, z, button)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/logger/logger`, `scripts/ezlibs-scripts/ezconfig`, `scripts/ezlibs-scripts/eznpcs/eznpcs`, `scripts/ezlibs-scripts/ezweather`, `scripts/ezlibs-scripts/ezmemory`, `table`, `scripts/ezlibs-scripts/helpers`

No literal Net event subscriptions detected.

Net API references: `close_bbs`, `create_object`, `get_object_by_id`, `get_object_by_name`, `get_player_area`, `get_player_mugshot`, `get_tile`, `message_player`, `open_board`, `play_sound`, `play_sound_for_player`, `provide_asset_for_player`, `remove_object`, `remove_post`, `set_object_data`, `set_tile`

> Static source scan: 632 lines, SHA-256 prefix `ad718635064ff25a`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
