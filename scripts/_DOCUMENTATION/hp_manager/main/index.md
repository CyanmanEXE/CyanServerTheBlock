# 📄 `scripts/hp_manager/main.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../hp_manager/main.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 84 | `add_desktop_icons()` |
| 129 | `draw_option_name(player_id, option)` |
| 156 | `get_server_os()` |
| 197 | `close_hp_manage(player_id)` |
| 206 | `open_hp_manager(player_id, selected_id)` |
| 297 | `safe_open_hp_manager(player_id, selected_id)` |
| 312 | `resume_desktop(player_id, option_id, expected_control, after_resume)` |
| 313 | `resume()` |
| 358 | `guarded_resume()` |
| 380 | `launch_child(player_id, option_id, callback, abort_child)` |
| 405 | `handle_manager_input(event)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/net-games/main`, `scripts/player-interface/main`, `scripts/logger/logger`, `scripts/displayer/text-layout`, `scripts/hp_manager/warp_manage`, `scripts/hp_manager/background_manage`, `scripts/hp_manager/realtime_manage`, `scripts/hp_manager/constants/constants`

Net event subscriptions: `tick`, `object_interaction`, `player_disconnect`, `player_area_transfer`

Net API references: `fade_player_camera`, `get_object_by_id`, `get_player_area`, `on`

> Static source scan: 688 lines, SHA-256 prefix `da0e78b3474f69e7`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
