# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/validation.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/liberations/validation.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 10 | `props(object)` |
| 11 | `present(value)` |
| 12 | `report(level, area, obj, field, message, value, action)` |
| 23 | `check_ref(area, obj, field, expected)` |
| 52 | `check_enums(area, obj)` |
| 74 | `check_numeric(area, obj)` |
| 91 | `check_numbered(area, obj)` |
| 128 | `check_object(area, obj)` |
| 199 | `Validation.validate_area(area)` |
| 264 | `Validation.report(area_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-custom/nebulous-liberations/liberations/constants`, `scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_config`, `scripts/ezlibs-custom/nebulous-liberations/liberations/numbered_properties`, `scripts/ezlibs-custom/nebulous-liberations/liberations/logger`

No literal Net event subscriptions detected.

Net API references: `get_object_by_id`, `list_objects`

> Static source scan: 273 lines, SHA-256 prefix `d39662343ffa5628`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
