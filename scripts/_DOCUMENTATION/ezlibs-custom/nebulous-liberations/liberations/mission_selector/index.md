# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/mission_selector.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/liberations/mission_selector.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 25 | `mission_profile()` |
| 55 | `is_base_area(area_id)` |
| 60 | `liberation_metadata(area_id)` |
| 93 | `Selector.available_missions()` |
| 119 | `direction_step(direction)` |
| 135 | `tile_step(value)` |
| 146 | `Selector.return_destination_for_npc(npc, area_id)` |
| 181 | `Selector.register(plugin)` |
| 187 | `action(npc, player_id, dialogue, relay_object)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-scripts/eznpcs/eznpcs`, `scripts/net-games/menuAPI/main`, `scripts/ezlibs-custom/nebulous-liberations/liberations/constants`, `scripts/ezlibs-scripts/direction`, `scripts/logger/logger`

No literal Net event subscriptions detected.

Net API references: `get_area_name`, `get_object_by_id`, `get_player_area`, `is_player`, `list_areas`, `list_objects`

> Static source scan: 263 lines, SHA-256 prefix `010b3ec1d015bb1d`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
