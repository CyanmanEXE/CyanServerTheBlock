# 📄 `scripts/ezlibs-scripts/ezrushroads.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../ezlibs-scripts/ezrushroads.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 17 | `async(p)` |
| 24 | `get_table_length(tbl)` |
| 31 | `get_anim_state_from_direction(direction)` |
| 66 | `get_food_item_id(player_id)` |
| 73 | `get_player_rush_memory(player_id)` |
| 83 | `update_food_item(player_id, count)` |
| 98 | `ezrushroads.get_food(player_id)` |
| 103 | `ezrushroads.add_food(player_id, amount)` |
| 112 | `ezrushroads.remove_food(player_id, amount)` |
| 128 | `group_rush_roads_in_area(area_id)` |
| 140 | `dfs(start_id, group_id)` |
| 183 | `create_permanent_bot(area_id, road_id, linked_obj, direction)` |
| 241 | `process_rush_road(area_id, object)` |
| 315 | `ezrushroads.init()` |
| 339 | `update_visibility_for_player(player_id, area_id)` |
| 372 | `create_temp_bots_for_player(player_id)` |
| 411 | `remove_temp_bots_for_player(player_id)` |
| 424 | `clear_active_animation(player_id)` |
| 482 | `ezrushroads.handle_player_join(player_id)` |
| 506 | `ezrushroads.handle_player_disconnect(player_id)` |
| 527 | `ezrushroads.handle_player_transfer(player_id)` |
| 535 | `ezrushroads.handle_object_interaction(player_id, object_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/player-interface/main`, `scripts/logger/logger`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/eztriggers/eztriggers`, `scripts/ezlibs-scripts/ezbus`

No literal Net event subscriptions detected.

Net API references: `animate_bot_properties`, `create_bot`, `create_item`, `exclude_actor_for_player`, `exclude_object_for_player`, `get_object_by_id`, `get_player_area`, `get_player_name`, `give_player_item`, `include_actor_for_player`, `include_object_for_player`, `list_areas`, `list_objects`, `message_player`, `move_bot`, `remove_bot`, `remove_player_item`

> Static source scan: 676 lines, SHA-256 prefix `f16ced90e0dacfae`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
