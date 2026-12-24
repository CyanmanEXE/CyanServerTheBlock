# 📄 `scripts/ezlibs-scripts/ezparty-menu.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../ezlibs-scripts/ezparty-menu.lua)

`overview(pid, build, valid, opts)` and `select(pid, candidates, opts)` optionally forward `opts.selection_memory` to MenuAPI. The party browser stays open for live actions; joining or creating deliberately refreshes it around the new membership. Stacked children already preserve their parents.

## Source-declared functions

| Line | Signature |
|---:|---|
| 6 | `safe(name,...)` |
| 10 | `label(pid)` |
| 13 | `mugshot(row,pid,opts)` |
| 21 | `M.is_own(item,pid)` |
| 30 | `member_row(id,leader,online,opts,fallback)` |
| 39 | `M.roster_rows(party,pid,opts)` |
| 54 | `M.lobby_roster_rows(lobby,pid,opts)` |
| 61 | `M.rows(candidates,opts)` |
| 65 | `add(item)` |
| 88 | `kick_targets(pid,opts)` |
| 115 | `M.can_kick(pid,opts)` |
| 119 | `target_key(t)` |
| 122 | `M.kick_menu(pid,opts)` |
| 126 | `settle(value)` |
| 139 | `finish()` |
| 149 | `abort()` |
| 152 | `build()` |
| 179 | `refresh(reset)` |
| 238 | `M.overview(pid,build,valid,opts)` |
| 244 | `finish(v)` |
| 249 | `abort()` |
| 270 | `M.select(pid,candidates,opts)` |
| 277 | `finish(v)` |
| 283 | `current_items()` |
| 284 | `rows()` |
| 291 | `choices(id)` |
| 308 | `abort()` |
| 321 | `refresh(reset_cursor)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/activityAPI/lobby`, `scripts/activityAPI/party`, `scripts/net-games/menuAPI/main`

Live updates use [MenuAPI](../../net-games/menuAPI/live/index.md) and its shared tick.

Net API references: `on`

> Static source scan: 395 lines, SHA-256 prefix `110751779eef2215`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
