# 📄 `scripts/hp_manager/warp_manage.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../hp_manager/warp_manage.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 21 | `load_warp_data()` |
| 54 | `save_warp_data()` |
| 127 | `async(func)` |
| 132 | `await(promise)` |
| 137 | `find_warp_controllers(area_id)` |
| 205 | `apply_saved_warps(area_id)` |
| 229 | `WarpManage.open(player_id, return_to_hp, options)` |
| 323 | `still_current()` |
| 326 | `reopen()` |
| 448 | `abandon_warp_editor(pid)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/player-interface/main`, `scripts/logger/logger`, `scripts/hp_manager/constants/constants`

Net event subscriptions: `post_selection`, `board_close`, `player_disconnect`, `player_area_transfer`

Net API references: `close_bbs`, `get_object_by_id`, `get_player_area`, `list_areas`, `list_objects`, `on`, `open_board`, `set_object_custom_property`

> Static source scan: 469 lines, SHA-256 prefix `c7a290c2e777414e`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
