# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/team_selection.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/liberations/team_selection.lua)

## Shared lobby integration

`open(lobby, on_ready)` opens one guarded MenuAPI menu per reserved participant. All roles start unassigned. Selecting a team enforces the shared limits, clears that player's readiness and refreshes the exact menus. The host can join either team. Ready can be toggled. The top two passive rows display Boss Max HP and Liberator Max HP; browse navigation keeps them readable and included in viewport scroll calculations. The viewport uses the native fixed-aspect-ratio scrollbar thumb; counted rows change the scroll travel and counter rather than stretching the thumb. Only the host sees Edit Rules. Editing suspends the host menu as a managed parent, disables ready actions during the draft, and preserves role selections. Confirming changed HP calls the authoritative lobby settings API (all readiness reset); Cancel or unchanged HP retains readiness. Both host and guests use settings-mode guards, including fresh input after publication. The draft checks the lobby revision and cannot overwrite a newer settings revision. A single boss and 1–8 liberators must all be ready before the callback runs. The finalized `commander_id` is stored in ActivityAPI lobby settings. No separate party or activity authority is introduced.

Cancellation, closure, roster changes, and the shared 120-second waiting timeout release the reserved menus. The caller supplies the timeout and callback; the callback is responsible for beginning and committing the lobby. The menu uses ordinary row `right` values for read-only team and ready counts, with reserved label/value widths. The optional legacy `aligned_values` configuration must be a descriptor table, not a boolean, and is not needed here. `open` returns `true` or `false, reason`. If any menu fails to open, all already-open menus and lobby reservations are released before the error is reported. A draw error during initial opening is distinguished from a later cancellation. Setup errors are logged through the shared logger in `scripts/_DEBUGGING/nebulous-liberations/_TEAM_SELECTION.log` and `_FULL-log.log`; the main launcher reports one failure message to the host.

See [mission admission](../../main/index.md) and [Versus guide](../../VERSUS_LIBERATIONS.md).

## Source-declared functions

| Line | Signature |
|---:|---|
| 10 | `get_menu()` |
| 13 | `counts(d,current)` |
| 23 | `active(d)` |
| 33 | `close(d)` |
| 48 | `cancel(d,reason)` |
| 53 | `rows(d,pid,current)` |
| 80 | `refresh(d,current,guard)` |
| 92 | `edit_rules(d,pid,current)` |
| 101 | `is_current()` |
| 105 | `done(result,reason)` |
| 137 | `apply(d,pid,choice)` |
| 204 | `T.open(lobby,on_ready)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/activityAPI/lobby`, `scripts/ezlibs-custom/nebulous-liberations/liberations/constants`, `scripts/ezlibs-custom/nebulous-liberations/liberations/host_settings`, `scripts/ezlibs-scripts/ezparty-menu`, `scripts/logger/logger`, `scripts/net-games/menuAPI/main`

No literal Net event subscriptions detected.

Net API references: `get_player_name`

> Static source scan: 281 lines, SHA-256 prefix `8cd764408b3edce0`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
