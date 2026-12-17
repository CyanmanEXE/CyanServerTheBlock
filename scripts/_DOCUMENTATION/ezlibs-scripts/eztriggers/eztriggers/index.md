# 📄 `scripts/ezlibs-scripts/eztriggers/eztriggers.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../ezlibs-scripts/eztriggers/eztriggers.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 10 | `is_button_trigger(trigger_info)` |
| 26 | `eztriggers.add_location_event_trigger(area_id,object)` |
| 74 | `eztriggers.add_interact_trigger(area_id,trigger_object)` |
| 90 | `eztriggers.add_radius_trigger(area_id, trigger_object, diameter_x, diameter_y, center_x, center_y, trigger_id)` |
| 149 | `eztriggers.add_rectangle_trigger(area_id, trigger_object, width, height, trigger_id)` |
| 204 | `eztriggers.add_tile_interaction_trigger(area_id, object, button, action)` |
| 223 | `eztriggers.remove_tile_interaction_trigger(area_id, object_id)` |
| 228 | `eztriggers.handle_tile_interaction(player_id, x, y, z, button)` |
| 257 | `eztriggers.handle_object_interaction(player_id,object_id,button)` |
| 274 | `set_player_overlap(trigger_info, player_id, is_inside, reason)` |
| 303 | `eztriggers.handle_player_move(player_id, x, y, z)` |
| 383 | `eztriggers.add_event(event_object)` |
| 398 | `eztriggers.clear_radius_overlaps_for_player(player_id, reason)` |
| 406 | `eztriggers.clear_rectangle_overlaps_for_player(player_id, reason)` |
| 414 | `eztriggers.handle_player_transfer(player_id)` |
| 427 | `eztriggers.handle_player_disconnect(player_id)` |
| 452 | `tick_check_player_triggers()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/logger/logger`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/object_registry`

Net event subscriptions: `tick`, `player_disconnect`

Net API references: `EventEmitter`, `get_player_area`, `get_player_position`, `is_player`, `list_areas`, `list_players`, `on`

> Static source scan: 493 lines, SHA-256 prefix `05d15fc2ff629e05`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
