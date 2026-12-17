# 📄 `scripts/ezlibs-scripts/eznpcs/ezpushback.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../ezlibs-scripts/eznpcs/ezpushback.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 65 | `number_property(props, name, default, min_value)` |
| 71 | `safe_call(fn, ...)` |
| 76 | `get_area_players(area_id)` |
| 82 | `provide_avatar_to_area(area_id, avatar)` |
| 90 | `remove_bot(bot_id)` |
| 94 | `event_for(entry, player_id, extra)` |
| 108 | `emit_entry(entry, name, event)` |
| 134 | `get_ezpress()` |
| 156 | `set_player_scale_immediate(player_id, sx, sy)` |
| 177 | `read_area_size_mode_state(area_id)` |
| 192 | `resolve_target_scale_state(area_id, pos)` |
| 222 | `restore_player_scale(player_id, area_id)` |
| 293 | `map_vector_to_screen(dx, dy)` |
| 298 | `screen_vector_to_map(sx, sy)` |
| 303 | `atan2(y, x)` |
| 324 | `snap_to_canonical_map(dx, dy)` |
| 335 | `direction_vector(direction)` |
| 350 | `get_push_vector(entry, player_pos, npc_pos, player_direction)` |
| 371 | `calculate_target(entry, player_pos, npc_pos, player_direction)` |
| 391 | `cleanup_push(player_id, state, reason, restore_player)` |
| 422 | `perform_pushback(entry, player_id)` |
| 579 | `update_entry_geometry(entry)` |
| 662 | `ezpushback.attach_behavior(area_id, object_id, props, bot_id, x, y, z, name)` |
| 690 | `register_pushback_npc(area_id, object)` |
| 776 | `ezpushback.get_emitter(area_id, object_id)` |
| 783 | `ezpushback.get_emitter_for_bot(bot_id)` |
| 793 | `ezpushback.set_collision_enabled(area_id, object_id, enabled)` |
| 801 | `ezpushback.handle_player_move(player_id, x, y, z)` |
| 806 | `ezpushback.on_tick(delta_time)` |
| 828 | `ezpushback.handle_player_join(player_id)` |
| 835 | `ezpushback.handle_player_transfer(player_id)` |
| 842 | `ezpushback.handle_player_disconnect(player_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/player-interface/main`, `scripts/logger/logger`, `scripts/ezlibs-scripts/eztriggers/eztriggers`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/ezemitter`, `scripts/ezlibs-scripts/object_registry`, `scripts/ezlibs-scripts/eznpcs/eznpcs`, `scripts/ezlibs-scripts/utils/eztiledutils`

No literal Net event subscriptions detected.

Net API references: `animate_bot`, `animate_bot_properties`, `animate_player_properties`, `create_bot`, `get_area_custom_property`, `get_bot_position`, `get_player_area`, `get_player_avatar`, `get_player_direction`, `get_player_name`, `get_player_position`, `is_player`, `is_player_input_locked`, `list_areas`, `list_players`, `move_bot`, `move_player_camera`, `provide_asset_for_player`, `remove_bot`, `transfer_player`

> Static source scan: 857 lines, SHA-256 prefix `76f10940f3a1f666`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
