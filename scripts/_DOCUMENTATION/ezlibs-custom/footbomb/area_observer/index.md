# 📄 `scripts/ezlibs-custom/footbomb/area_observer.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../ezlibs-custom/footbomb/area_observer.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 16 | `string_value(value, default)` |
| 21 | `source_summary(sources)` |
| 34 | `AreaObserver.new(options)` |
| 45 | `AreaObserver:register_source(area_id, object)` |
| 90 | `AreaObserver:describe(area_id)` |
| 119 | `AreaObserver:role(area_id)` |
| 123 | `AreaObserver:observe_player(event_name, player_id, area_id)` |
| 151 | `AreaObserver:forget_player(player_id)` |

## 🔗 Dependencies and runtime integration

No literal `require` imports detected.

No literal Net event subscriptions detected.

Net API references: `list_areas`, `list_objects`

> Static source scan: 155 lines, SHA-256 prefix `8314b9e264bfe7b4`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
