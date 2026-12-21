# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/mission_selector.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/liberations/mission_selector.lua)

## Player flow and authority

See [Golden Prog mission selector](../../GOLDEN_PROG_MISSIONS.md) for setup and input. The NPC uses ActivityAPI's compatible party snapshot. Players in a compatible party see its live roster, role and capacity. The host selects a mission; members can browse/manage parties but cannot launch. Bound missions are filtered by area ID. A solo player uses the existing profile mission list with a party management entry. The launcher revalidates party ID, revision, leadership and area before invoking the normal mode selection. Cancel returns to the preceding logical screen or closes the NPC conversation. No new party authority or Tiled properties are introduced.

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
| 191 | `action(npc, player_id, dialogue, relay_object)` |
| 194 | `valid()` |
| 198 | `current_party()` |
| 201 | `manage_parties()` |
| 211 | `party_rows()` |
| 225 | `select_mission(party,solo)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-scripts/eznpcs/eznpcs`, `scripts/net-games/menuAPI/main`, `scripts/ezlibs-custom/nebulous-liberations/liberations/constants`, `scripts/ezlibs-scripts/direction`, `scripts/logger/logger`, `scripts/ezlibs-scripts/ezparty-menu`, `scripts/activityAPI/lobby`, `scripts/ezlibs-scripts/ezparty-interactions`

No literal Net event subscriptions detected.

Net API references: `get_area_name`, `get_object_by_id`, `get_player_area`, `is_player`, `list_areas`, `list_objects`

> Static source scan: 312 lines, SHA-256 prefix `5820d7d6ce33f786`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
