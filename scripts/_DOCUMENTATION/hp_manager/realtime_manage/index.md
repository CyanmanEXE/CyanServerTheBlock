# 📄 `scripts/hp_manager/realtime_manage.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../hp_manager/realtime_manage.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 37 | `realtime_description(mode, timezone)` |
| 43 | `disk_realtime_record(area_id)` |
| 59 | `live_realtime_description(area_id)` |
| 69 | `load_realtime_data()` |
| 101 | `save_realtime_data()` |
| 175 | `apply_realtime_data()` |
| 198 | `draw_current_time(player_id, session)` |
| 221 | `draw_setting(player_id, area_id, index, session)` |
| 245 | `hide_settings_ui(player_id)` |
| 259 | `RealtimeManage.open(player_id, return_to_hp, real_day_time, options)` |
| 345 | `restore_original_settings(session)` |
| 359 | `apply_preview(session)` |
| 367 | `finish_realtime_session(player_id, session, action)` |
| 436 | `handle_manager_input(event)` |
| 587 | `abandon_realtime_editor(player_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/net-games/main`, `scripts/player-interface/main`, `scripts/logger/logger`, `scripts/displayer/text-layout`

Net event subscriptions: `tick`, `player_disconnect`, `player_area_transfer`

Net API references: `get_area_custom_property`, `get_player_area`, `list_areas`, `on`, `set_area_custom_property`

> Static source scan: 634 lines, SHA-256 prefix `7c328f7906824df5`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
