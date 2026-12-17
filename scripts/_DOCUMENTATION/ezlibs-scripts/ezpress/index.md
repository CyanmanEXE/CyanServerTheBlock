# 📄 `scripts/ezlibs-scripts/ezpress.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../ezlibs-scripts/ezpress.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 72 | `is_true(value)` |
| 82 | `normalize_size_mode(value)` |
| 92 | `normalize_size_mode_scope(value)` |
| 101 | `emit_event(name, payload)` |
| 106 | `ezpress:on(event_name, callback)` |
| 111 | `ezpress:once(event_name, callback)` |
| 120 | `ezpress.get_area_scale_state(area_id)` |
| 130 | `ezpress.get_area_size_mode_scope(area_id)` |
| 144 | `animate_scale(player_id, scale, immediate)` |
| 157 | `ezpress.set_scale_state(player_id, state, immediate, metadata)` |
| 203 | `ezpress.get_scale_state(player_id)` |
| 208 | `ezpress.is_compressed(player_id)` |
| 212 | `ezpress.is_enlarged(player_id)` |
| 216 | `ezpress.compress(player_id, immediate, metadata)` |
| 220 | `ezpress.decompress(player_id, immediate, metadata)` |
| 224 | `ezpress.enlarge(player_id, immediate, metadata)` |
| 232 | `animate_bot_scale(bot_id, scale, immediate)` |
| 254 | `ezpress.set_bot_scale_state(bot_id, state, immediate, metadata)` |
| 296 | `ezpress.get_bot_scale_state(bot_id)` |
| 305 | `position_matches_trigger(pos, trigger)` |
| 316 | `get_matching_tile(area_id, pos)` |
| 334 | `ezpress.get_tile_state_at(area_id, pos)` |
| 344 | `ezpress.check_and_apply(player_id, area_id, pos, immediate)` |
| 367 | `reconcile_from_current_position(player_id, source, immediate)` |
| 387 | `on_trigger_transition(area_id, trigger, transition, event)` |
| 414 | `apply_bot_area_fallback(bot_id, area_id, immediate, source)` |
| 431 | `reconcile_bot_from_position(bot_id, area_id, pos, source, immediate)` |
| 465 | `on_bot_trigger_transition(area_id, trigger, transition, event)` |
| 497 | `add_area_trigger(area_id, object_id, obj, target_state)` |
| 577 | `read_tile_state_from_properties(props)` |
| 591 | `ezpress.apply_area_scale_to_bots(area_id, immediate, metadata)` |
| 644 | `ezpress.apply_map_property(player_id, area_id, immediate, extra_metadata)` |
| 665 | `ezpress.handle_bot_created(bot_id, area_id, x, y, z)` |
| 709 | `ezpress.handle_bot_removed(bot_id)` |
| 734 | `ezpress.handle_player_join(player_id)` |
| 750 | `ezpress.handle_player_transfer(player_id)` |
| 764 | `ezpress.handle_player_move(player_id, x, y, z)` |
| 787 | `ezpress.handle_player_disconnect(player_id)` |
| 798 | `scan_areas()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/logger/logger`, `scripts/ezlibs-scripts/eztriggers/eztriggers`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/ezemitter`

No literal Net event subscriptions detected.

Net API references: `animate_bot_properties`, `animate_player_properties`, `get_area_custom_property`, `get_bot_area`, `get_bot_position`, `get_object_by_id`, `get_player_area`, `get_player_position`, `list_areas`, `list_objects`, `play_sound_for_player`, `provide_asset_for_player`, `set_bot_scale`

> Static source scan: 829 lines, SHA-256 prefix `5e2ae85ba5823349`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
