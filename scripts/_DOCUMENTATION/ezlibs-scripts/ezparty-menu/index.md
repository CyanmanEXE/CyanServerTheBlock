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
| 85 | `signature(rows,title)` |
| 87 | `value(v)` |
| 90 | `cell(r)` |
| 118 | `kick_targets(pid,opts)` |
| 145 | `M.can_kick(pid,opts)` |
| 149 | `target_key(t)` |
| 152 | `M.kick_menu(pid,opts)` |
| 156 | `settle(value)` |
| 169 | `finish()` |
| 179 | `abort()` |
| 183 | `build()` |
| 210 | `refresh(reset)` |
| 281 | `M.overview(pid,build,valid,opts)` |
| 287 | `finish(v)` |
| 292 | `abort()` |
| 324 | `M.select(pid,candidates,opts)` |
| 331 | `finish(v)` |
| 337 | `current_items()` |
| 338 | `rows()` |
| 345 | `choices(id)` |
| 362 | `abort()` |
| 376 | `refresh(reset_cursor)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/activityAPI/lobby`, `scripts/activityAPI/party`, `scripts/net-games/menuAPI/main`

Net event subscriptions: `tick`

Net API references: `on`

> Static source scan: 456 lines, SHA-256 prefix `74de4c7f2020e60b`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
