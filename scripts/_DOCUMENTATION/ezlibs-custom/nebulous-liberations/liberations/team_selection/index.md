# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/team_selection.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/liberations/team_selection.lua)

## Shared lobby integration

`open(lobby, on_ready)` opens one guarded MenuAPI menu per reserved participant, based on the authoritative lobby setting `mode`.

### Cooperative (PvE)

**Mission Ready Check** supports 1–8 players. All participants, including a solo host, start unready. The Ready/Not Ready row displays the live ready count over the roster size. Read-only rows display each nickname and Ready or Waiting; the host name is green, other names blue, and ready statuses green. The roster can be browsed without selecting its rows; overflowing content uses the usual fixed-thumb scrollbar. No teams, commander, HP settings, or rule editor are shown. The callback runs after every member is ready, without rewriting lobby settings or resetting readiness. The host can kick a waiting member via the same managed submenu used for PvP; confirming a kick cancels the frozen lobby so the host can select the mission again with the updated party.

### Versus (PvP)

All roles start unassigned. Selecting a team enforces the shared limits, clears that player's readiness and refreshes the exact menus. The host can join either team. Ready can be toggled. The top two passive rows display Boss Max HP and Liberator Max HP; browse navigation keeps them readable and included in viewport scroll calculations. The viewport uses the native fixed-aspect-ratio scrollbar thumb; counted rows change the scroll travel and counter rather than stretching the thumb. Only the host sees Edit Rules. Editing suspends the host menu as a managed parent, disables ready actions during the draft, and preserves role selections. Confirming changed HP calls the authoritative lobby settings API (all readiness reset); Cancel or unchanged HP retains readiness. Both host and guests use settings-mode guards, including fresh input after publication. The draft checks the lobby revision and cannot overwrite a newer settings revision. A single boss and 1–8 liberators must all be ready before the callback runs. The finalized `commander_id` is stored in ActivityAPI lobby settings. No separate party or activity authority is introduced.

### Shared lifecycle

Cancellation, closure, roster changes, and the shared 120-second waiting timeout release the reserved menus. The caller supplies the timeout and callback; the callback is responsible for beginning and committing the lobby. The menu uses ordinary row `right` values for read-only team and ready counts, with reserved label/value widths. The optional legacy `aligned_values` configuration must be a descriptor table, not a boolean, and is not needed here. `open` returns `true` or `false, reason`. If any menu fails to open, all already-open menus and lobby reservations are released before the error is reported. A draw error during initial opening is distinguished from a later cancellation. Setup errors are logged through the shared logger in `scripts/_DEBUGGING/nebulous-liberations/_TEAM_SELECTION.log` and `_FULL-log.log`; the main launcher reports one failure message to the host.

See [mission admission](../../main/index.md) and [Versus guide](../../VERSUS_LIBERATIONS.md).

## Source-declared functions

| Line | Signature |
|---:|---|
| 15 | `get_menu()` |
| 18 | `counts(d,current)` |
| 28 | `active(d)` |
| 38 | `close(d)` |
| 53 | `cancel(d,reason)` |
| 58 | `rows(d,pid,current)` |
| 104 | `refresh(d,current,guard)` |
| 116 | `edit_rules(d,pid,current)` |
| 125 | `is_current()` |
| 129 | `done(result,reason)` |
| 161 | `apply(d,pid,choice)` |
| 229 | `T.open(lobby,on_ready)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/activityAPI/lobby`, `scripts/ezlibs-custom/nebulous-liberations/liberations/constants`, `scripts/ezlibs-custom/nebulous-liberations/liberations/host_settings`, `scripts/ezlibs-scripts/ezparty-menu`, `scripts/logger/logger`, `scripts/net-games/menuAPI/main`

No literal Net event subscriptions detected.

Net API references: `get_player_name`

> Static source scan: 308 lines, SHA-256 prefix `92a6c6f561bc8ec4`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
