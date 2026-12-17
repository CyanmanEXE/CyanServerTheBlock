# 📄 `scripts/hp_manager/background_manage.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../hp_manager/background_manage.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 24 | `canonical_background_asset_path(path)` |
| 35 | `provide_background_assets(area_id, texture_path, animation_path)` |
| 93 | `background_description(data)` |
| 102 | `disk_background_record(area_id)` |
| 123 | `live_background_description(area_id)` |
| 137 | `load_background_data()` |
| 175 | `save_background_data()` |
| 253 | `background_asset_exists(asset_path)` |
| 271 | `apply_background_data()` |
| 312 | `hide_background_manage_ui(player_id, session)` |
| 313 | `remove(kind, id)` |
| 341 | `copy_background(bg)` |
| 348 | `set_session_background(session, background)` |
| 356 | `restore_original_background(session)` |
| 368 | `finish_background_session(player_id, session, action)` |
| 438 | `find_backgrounds()` |
| 486 | `BackgroundManage.open(player_id, return_to_hp, options)` |
| 610 | `handle_manager_input(event)` |
| 862 | `abandon_background_editor(player_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/net-games/main`, `scripts/player-interface/main`, `scripts/logger/logger`, `scripts/displayer/text-layout`, `scripts/hp_manager/constants/constants`

Net event subscriptions: `tick`, `player_disconnect`, `player_area_transfer`

Net API references: `get_background`, `get_background_parallax`, `get_background_velocity`, `get_player_area`, `list_areas`, `message_player`, `on`, `provide_asset`, `set_background`

> Static source scan: 910 lines, SHA-256 prefix `92d988a29670cb3d`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
