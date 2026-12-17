# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/player_selection.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/liberations/player_selection.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 9 | `is_dark_hole_panel(panel)` |
| 19 | `includes(table, value)` |
| 29 | `resolve_selection_direction(player_pos, panel_object)` |
| 38 | `PlayerSelection:new(instance, player_id)` |
| 54 | `filter(x, y, z)` |
| 103 | `PlayerSelection:select_panel(panel_object)` |
| 115 | `PlayerSelection:set_include_all_liberatable_panels(enabled)` |
| 119 | `PlayerSelection:set_shape(shape, shape_offset_x, shape_offset_y)` |
| 125 | `PlayerSelection:get_panels()` |
| 140 | `PlayerSelection:clear()` |
| 145 | `PlayerSelection:count_panels()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-custom/nebulous-liberations/liberations/selection`, `scripts/libs/direction`, `scripts/ezlibs-custom/nebulous-liberations/liberations/panel_registry`, `scripts/ezlibs-custom/nebulous-liberations/liberations/constants`

No literal Net event subscriptions detected.

Net API references: `get_player_position`, `get_tileset`

> Static source scan: 152 lines, SHA-256 prefix `dfab60b65926aa2a`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
