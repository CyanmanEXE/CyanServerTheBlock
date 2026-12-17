# 📄 `scripts/ezlibs-scripts/eztriggers.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../ezlibs-scripts/eztriggers.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 10 | `is_button_trigger(trigger_info)` |
| 20 | `eztriggers.add_location_event_trigger(area_id,object)` |
| 68 | `eztriggers.add_interact_trigger(area_id,trigger_object)` |
| 84 | `eztriggers.add_radius_trigger(area_id, trigger_object, diameter_x, diameter_y, center_x, center_y, trigger_id)` |
| 143 | `eztriggers.add_rectangle_trigger(area_id, trigger_object, width, height, trigger_id)` |
| 194 | `eztriggers.handle_object_interaction(player_id,object_id,button)` |
| 211 | `set_player_overlap(trigger_info, player_id, is_inside, reason)` |
| 240 | `eztriggers.handle_player_move(player_id, x, y, z)` |
| 320 | `eztriggers.add_event(event_object)` |
| 335 | `eztriggers.clear_radius_overlaps_for_player(player_id, reason)` |
| 343 | `eztriggers.clear_rectangle_overlaps_for_player(player_id, reason)` |
| 351 | `eztriggers.handle_player_transfer(player_id)` |
| 359 | `eztriggers.handle_player_disconnect(player_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/logger/logger`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/object_registry`

No literal Net event subscriptions detected.

Net API references: `EventEmitter`, `get_player_area`

> Static source scan: 370 lines, SHA-256 prefix `0964d0972cfa9ce2`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.



## 📚 Complete local navigation

| Component | Reference |
|---|---|
| `ezbottriggers` | [Open](ezbottriggers/index.md) |
| `eztriggers` | [Open](eztriggers/index.md) |
