# 📄 `scripts/ezlibs-scripts/ezmystery.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../ezlibs-scripts/ezmystery.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 26 | `is_property_true(val)` |
| 40 | `resource_name(cost_type)` |
| 47 | `object_is_mystery_data(object)` |
| 53 | `fetch_player_avatar_and_details(player_id)` |
| 92 | `ezmystery.handle_player_disconnect(player_id)` |
| 96 | `ezmystery.hide_random_data(player_id)` |
| 133 | `ezmystery.handle_player_transfer(player_id)` |
| 137 | `ezmystery.handle_player_join(player_id)` |
| 141 | `run_quiz_from_list(player_id, area_id, quiz_list_id, failure_message)` |
| 201 | `try_collect_datum(player_id, area_id, object)` |
| 308 | `read_datum_information(area_id, object)` |
| 323 | `collect_datum(player_id, object, datum_id_override, is_quiz)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/logger/logger`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/ezcache`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/ezlocks`, `scripts/ezlibs-scripts/condition`, `scripts/ezlibs-scripts/ezencounters/main`, `math`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/avatar_utils/main`, `scripts/ezlibs-scripts/avatar_utils/avatar_utils`

Net event subscriptions: `player_join`, `avatar_change`, `object_interaction`

Net API references: `get_area_custom_property`, `get_object_by_id`, `get_player_area`, `get_player_direction`, `get_player_secret`, `list_objects`, `on`

> Static source scan: 398 lines, SHA-256 prefix `0cfb11326e25b5ab`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
