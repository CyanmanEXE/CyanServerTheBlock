# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/team_selection.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/liberations/team_selection.lua)

## Shared lobby integration

`open(lobby, on_ready)` opens one guarded MenuAPI menu per reserved participant. All roles start unassigned. Selecting a team enforces the shared limits, clears that player's readiness and refreshes the exact menus. The host can join either team. Ready can be toggled. A single boss and 1–8 liberators must all be ready before the callback runs. The finalized `commander_id` is stored in ActivityAPI lobby settings. No separate party or activity authority is introduced.

Cancellation, closure, roster changes, and the shared 120-second waiting timeout release the reserved menus. The caller supplies the timeout and callback; the callback is responsible for beginning and committing the lobby. The menu uses ordinary row `right` values for read-only team and ready counts, with reserved label/value widths. The optional legacy `aligned_values` configuration must be a descriptor table, not a boolean, and is not needed here. `open` returns `true` or `false, reason`. If any menu fails to open, all already-open menus and lobby reservations are released before the error is reported. A draw error during initial opening is distinguished from a later cancellation. Setup errors are logged through the shared logger in `scripts/_DEBUGGING/nebulous-liberations/_TEAM_SELECTION.log` and `_FULL-log.log`; the main launcher reports one failure message to the host.

See [mission admission](../../main/index.md) and [Versus guide](../../VERSUS_LIBERATIONS.md).

## Source-declared functions

| Line | Signature |
|---:|---|
| 9 | `get_menu()` |
| 12 | `counts(d,current)` |
| 22 | `active(d)` |
| 32 | `close(d)` |
| 47 | `cancel(d,reason)` |
| 52 | `rows(d,pid,current)` |
| 71 | `refresh(d,current)` |
| 77 | `apply(d,pid,choice)` |
| 119 | `T.open(lobby,on_ready)` |
| 141 | `on_select(row)` |
| 145 | `on_cancel()` |
| 146 | `on_close(reason)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/activityAPI/lobby`, `scripts/ezlibs-custom/nebulous-liberations/liberations/constants`, `scripts/logger/logger`, `scripts/net-games/menuAPI/main`

No literal Net event subscriptions detected.

Net API references: `get_player_name`

> Static source scan: 189 lines, SHA-256 prefix `1b89bf4d484a01a4`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
