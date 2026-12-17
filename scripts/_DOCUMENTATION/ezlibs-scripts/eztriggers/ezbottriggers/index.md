# 📄 `scripts/ezlibs-scripts/eztriggers/ezbottriggers.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../ezlibs-scripts/eztriggers/ezbottriggers.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 29 | `resolve_trigger_key(trigger_object, trigger_id)` |
| 35 | `ezbottriggers.add_radius_trigger(area_id, trigger_object, diameter_x, diameter_y, center_x, center_y, trigger_id)` |
| 86 | `ezbottriggers.add_rectangle_trigger(area_id, trigger_object, width, height, trigger_id)` |
| 135 | `set_bot_overlap(trigger_info, bot_id, is_inside, reason, x, y, z)` |
| 166 | `ezbottriggers.handle_bot_move(bot_id, x, y, z, area_id)` |
| 238 | `ezbottriggers.clear_radius_overlaps_for_bot(bot_id, reason)` |
| 246 | `ezbottriggers.clear_rectangle_overlaps_for_bot(bot_id, reason)` |
| 254 | `ezbottriggers.handle_bot_created(bot_id, area_id, x, y, z)` |
| 269 | `ezbottriggers.handle_bot_removed(bot_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/logger/logger`, `scripts/ezlibs-scripts/ezbus`

No literal Net event subscriptions detected.

Net API references: `EventEmitter`, `get_bot_area`, `get_bot_position`

> Static source scan: 292 lines, SHA-256 prefix `a2ce8db5b5762ec1`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
