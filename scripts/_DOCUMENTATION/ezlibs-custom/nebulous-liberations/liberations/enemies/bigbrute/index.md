# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/enemies/bigbrute.lua`

[🏠 Documentation home](../../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../../ezlibs-custom/nebulous-liberations/liberations/enemies/bigbrute.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 11 | `BigBrute:new(instance, position, direction)` |
| 40 | `BigBrute:spawn(direction)` |
| 63 | `BigBrute:get_death_message()` |
| 67 | `sign(a)` |
| 75 | `find_offset(self, xstep, ystep, limit)` |
| 90 | `attempt_axis_move(self, player, diff, xfilter, yfilter)` |
| 117 | `attempt_move(self)` |
| 156 | `attempt_attack(self)` |
| 216 | `BigBrute:take_turn()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_helpers`, `scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_selection`, `scripts/ezlibs-custom/nebulous-liberations/liberations/preloader`, `scripts/libs/direction`

No literal Net event subscriptions detected.

Net API references: `create_bot`, `get_bot_direction`, `remove_bot`, `set_bot_minimap_color`, `shake_player_camera`

> Static source scan: 224 lines, SHA-256 prefix `4014d360af2157bf`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
