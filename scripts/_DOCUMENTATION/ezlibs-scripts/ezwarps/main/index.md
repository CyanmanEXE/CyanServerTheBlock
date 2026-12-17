# 📄 `scripts/ezlibs-scripts/ezwarps/main.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../ezlibs-scripts/ezwarps/main.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 44 | `ezwarps.guard_return_warp(player_id, area_id, warp_object_id, position)` |
| 59 | `update_return_warp_guard(player_id, area, x, y)` |
| 71 | `ezwarps.handle_player_move(player_id, x, y, z)` |
| 75 | `ezwarps.handle_player_disconnect(player_id)` |
| 79 | `table_has_value(table, val)` |
| 89 | `log(message)` |
| 95 | `property_is_true(value)` |
| 99 | `add_landing(area_id, incoming_data, x, y, z, direction, warp_in, arrival_animation)` |
| 117 | `doAnimationForWarp(player_id,animation_name,is_leave_animation,warp_object)` |
| 136 | `add_interact_warp(object, object_id, area_id, area_name)` |
| 149 | `add_radius_warp(object, object_id, area_id, area_name)` |
| 166 | `add_custom_warp(object, object_id, area_id, area_name)` |
| 186 | `process_warp_object(area_id, object)` |
| 211 | `prepare_player_arrival(player_id,x,y,z,special_animation_name)` |
| 228 | `ezwarps.handle_player_request(player_id, data)` |
| 246 | `use_warp(player_id,warp_object,warp_meta)` |
| 362 | `ezwarps.handle_custom_warp(player_id, object_id)` |
| 393 | `ezwarps.handle_player_join(player_id)` |
| 402 | `ezwarps.player_is_in_animation(player_id)` |
| 409 | `ezwarps.handle_player_transfer(player_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/player-interface/main`, `scripts/logger/logger`, `scripts/ezlibs-scripts/json`, `scripts/ezlibs-scripts/ezwarps/arrow_animation_factory`, `scripts/ezlibs-scripts/ezwarps/log_in_animation`, `scripts/ezlibs-scripts/eztriggers/eztriggers`, `scripts/ezlibs-scripts/object_registry`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/ezcache`, `scripts/ezlibs-scripts/ezwarps/default_spawn_guard`, `scripts/ezlibs-scripts/ezwarps/fall_in_animation`, `scripts/ezlibs-scripts/ezwarps/lev_beast_in_animation`, `scripts/ezlibs-scripts/ezwarps/lev_beast_out_animation`, `scripts/ezlibs-scripts/ezwarps/fall_off_2`, `scripts/ezlibs-scripts/ezpress`

No literal Net event subscriptions detected.

Net API references: `get_area_name`, `get_player_area`, `get_player_position`, `transfer_player`, `transfer_server`

> Static source scan: 420 lines, SHA-256 prefix `9e493096eca58ff2`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
