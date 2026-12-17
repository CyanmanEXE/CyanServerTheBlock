# 📄 `scripts/ezlibs-scripts/ezpushback.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../ezlibs-scripts/ezpushback.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 27 | `truthy(value, default)` |
| 37 | `number_property(props, name, default, min_value)` |
| 44 | `safe_call(fn, ...)` |
| 49 | `get_area_players(area_id)` |
| 55 | `provide_avatar_to_area(area_id, avatar)` |
| 63 | `set_player_actor_hidden(player_id, area_id, hidden)` |
| 73 | `remove_bot(bot_id)` |
| 77 | `event_for(entry, player_id, extra)` |
| 91 | `emit_entry(entry, name, event)` |
| 126 | `map_vector_to_screen(dx, dy)` |
| 131 | `screen_vector_to_map(sx, sy)` |
| 136 | `atan2(y, x)` |
| 160 | `snap_to_canonical_map(dx, dy)` |
| 171 | `direction_vector(direction)` |
| 193 | `get_push_vector(entry, player_pos, npc_pos, player_direction)` |
| 220 | `calculate_target(entry, player_pos, npc_pos, player_direction)` |
| 247 | `cleanup_push(player_id, state, reason, restore_player)` |
| 268 | `perform_pushback(entry, player_id)` |
| 419 | `update_entry_geometry(entry)` |
| 439 | `register_pushback_npc(area_id, object)` |
| 503 | `ezpushback.get_emitter(area_id, object_id)` |
| 508 | `ezpushback.set_collision_enabled(area_id, object_id, enabled)` |
| 516 | `ezpushback.handle_player_move(player_id, x, y, z)` |
| 521 | `ezpushback.on_tick(delta_time)` |
| 543 | `ezpushback.handle_player_join(player_id)` |
| 555 | `ezpushback.handle_player_transfer(player_id)` |
| 562 | `ezpushback.handle_player_disconnect(player_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/player-interface/main`, `scripts/logger/logger`, `scripts/ezlibs-scripts/eztriggers`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/ezemitter`, `scripts/ezlibs-scripts/object_registry`, `scripts/ezlibs-scripts/eznpcs/eznpcs`

No literal Net event subscriptions detected.

Net API references: `animate_bot`, `animate_bot_properties`, `create_bot`, `exclude_actor_for_player`, `get_bot_position`, `get_player_area`, `get_player_avatar`, `get_player_direction`, `get_player_name`, `get_player_position`, `include_actor_for_player`, `is_player`, `is_player_input_locked`, `list_areas`, `list_players`, `move_bot`, `move_player_camera`, `provide_asset_for_player`, `remove_bot`, `transfer_player`

> Static source scan: 573 lines, SHA-256 prefix `c313b8123a583de5`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
