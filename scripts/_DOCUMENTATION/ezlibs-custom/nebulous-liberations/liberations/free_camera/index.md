# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/free_camera.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/liberations/free_camera.lua)

The ordinary liberator L-button policy applies to active, uncompleted turns only. The human boss instead uses the [commander root](../commander/index.md) for free camera during both sides' turns.

## Source-declared functions

| Line | Signature |
|---:|---|
| 6 | `M.close(player_id)` |
| 12 | `M.close_all(mission)` |
| 16 | `M.handle(mission, session, player_id, button)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/player-interface/main`

No literal Net event subscriptions detected.

Net API references: `get_player_area`, `is_player`, `is_player_battling`, `is_player_in_widget`, `is_player_input_locked`

> Static source scan: 38 lines, SHA-256 prefix `8dcf61ed81c9cf6c`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
