# 📄 `scripts/ezlibs-scripts/helpers.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../ezlibs-scripts/helpers.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 9 | `async(p)` |
| 14 | `await(v)` |
| 16 | `first_value_from_table(tbl)` |
| 27 | `get_table_length(tbl)` |
| 31 | `helpers.indexOf(array, value)` |
| 40 | `helpers.extract_numbered_properties(object,property_prefix)` |
| 53 | `helpers.clear_table(tbl)` |
| 60 | `helpers.create_bbs_option(text,id)` |
| 67 | `helpers.deep_copy(orig)` |
| 71 | `helpers.split(string, delimiter)` |
| 79 | `helpers.get_safe_player_secret(player_id)` |
| 85 | `helpers.safe_require(script_path)` |
| 99 | `helpers.date_string_to_timestamp(date_string)` |
| 115 | `helpers.is_now_before_date(date_string)` |
| 124 | `helpers.position_overlaps_something(position,area_id)` |
| 141 | `helpers.get_lock(player_id,lock_id,timeout)` |
| 147 | `release()` |
| 166 | `helpers.read_item_information(area_id, item_object_id)` |
| 193 | `helpers.ensure_directory(path)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/logger/logger`, `scripts/ezlibs-scripts/utils/ezutil`, `scripts/ezlibs-scripts/urlencode`, `scripts/ezlibs-scripts/ezcache`

Net event subscriptions: `player_disconnect`

Net API references: `get_player_position`, `get_player_secret`, `list_players`, `on`

> Static source scan: 238 lines, SHA-256 prefix `9aced88f082b86e5`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
