# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_config.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/liberations/enemy_config.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 12 | `props(object)` |
| 15 | `trim(value)` |
| 18 | `defined(value)` |
| 21 | `numeric(value, allow_zero)` |
| 27 | `reference_object(area_id, source, key, accepted_types)` |
| 57 | `index_area_defaults(area_id)` |
| 83 | `Config.prepare_area(area_id)` |
| 89 | `Config.clear_area(area_id)` |
| 93 | `area_defaults(area_id, category)` |
| 99 | `Config.resolve(area_id, source, legacy_health_property, category)` |
| 108 | `first(layers, key, allow_zero)` |
| 118 | `bot(key)` |
| 119 | `enc(key)` |
| 120 | `positive(key)` |
| 121 | `text(value)` |
| 122 | `bot_text(key)` |
| 123 | `enc_text(key)` |
| 217 | `Config.apply(enemy, cfg)` |
| 248 | `clone(value)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-custom/nebulous-liberations/liberations/logger`

No literal Net event subscriptions detected.

Net API references: `get_object_by_id`, `list_objects`

> Static source scan: 290 lines, SHA-256 prefix `b1eea2557baf041b`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
