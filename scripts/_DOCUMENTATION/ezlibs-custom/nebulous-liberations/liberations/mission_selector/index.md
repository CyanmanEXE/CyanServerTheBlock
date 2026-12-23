# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/mission_selector.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/liberations/mission_selector.lua)

The mission selector uses MenuAPI without a generated scroll-position suffix. The scrollbar remains available for overflowing mission lists. Selecting a mission in PvE opens the shared [mission ready check](../team_selection/index.md), including solo and DEBUGLIB. All participants must explicitly ready up before transfer. The overview and mission list use separate MenuAPI selection bookmarks scoped to one Prog interaction and party/mission scope.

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
| 231 | `sync_memory(party)` |
| 239 | `select_mission(party,solo)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/activityAPI/lobby`, `scripts/ezlibs-custom/nebulous-liberations/liberations/constants`, `scripts/ezlibs-scripts/direction`, `scripts/ezlibs-scripts/eznpcs/eznpcs`, `scripts/ezlibs-scripts/ezparty-interactions`, `scripts/ezlibs-scripts/ezparty-menu`, `scripts/logger/logger`, `scripts/net-games/menuAPI/main`

No literal Net event subscriptions detected.

Net API references: `get_area_name`, `get_object_by_id`, `get_player_area`, `is_player`, `list_areas`, `list_objects`

> Static source scan: 330 lines, SHA-256 prefix `573b4fd78aa8f5e2`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
