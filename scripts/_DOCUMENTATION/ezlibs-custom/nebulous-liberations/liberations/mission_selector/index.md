# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/mission_selector.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/liberations/mission_selector.lua)

The mission selector uses MenuAPI without a generated scroll-position suffix. The scrollbar remains available for overflowing mission lists.

## Source-declared functions

| Line | Signature |
|---:|---|
| 29 | `mission_profile()` |
| 59 | `is_base_area(area_id)` |
| 64 | `liberation_metadata(area_id)` |
| 97 | `Selector.available_missions()` |
| 123 | `direction_step(direction)` |
| 139 | `tile_step(value)` |
| 150 | `Selector.return_destination_for_npc(npc, area_id)` |
| 185 | `Selector.register(plugin)` |
| 194 | `valid()` |
| 198 | `current_party()` |
| 201 | `manage_parties()` |
| 211 | `party_rows()` |
| 225 | `select_mission(party,solo)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-scripts/eznpcs/eznpcs`, `scripts/net-games/menuAPI/main`, `scripts/ezlibs-custom/nebulous-liberations/liberations/constants`, `scripts/ezlibs-scripts/direction`, `scripts/logger/logger`

No literal Net event subscriptions detected.

Net API references: `get_area_name`, `get_object_by_id`, `get_player_area`, `is_player`, `list_areas`, `list_objects`

> Static source scan: 312 lines, SHA-256 prefix `0793a77d3260d406`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
