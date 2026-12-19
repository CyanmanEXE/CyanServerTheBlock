# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/selection.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/liberations/selection.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 5 | `generate_selection_object(self)` |
| 22 | `Selection:new(instance)` |
| 41 | `Selection:set_filter(filter)` |
| 54 | `Selection:set_indicator(indicator)` |
| 59 | `Selection:set_shape(shape, shape_offset_x, shape_offset_y)` |
| 65 | `Selection:move(position, direction)` |
| 72 | `Selection:is_within(x, y, z)` |
| 116 | `Selection:cells()` |
| 162 | `Selection:indicate()` |
| 173 | `Selection:remove_indicators()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/libs/direction`

No literal Net event subscriptions detected.

Net API references: `create_object`, `remove_object`

> Static source scan: 182 lines, SHA-256 prefix `af2c7ea0b1c6874d`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
