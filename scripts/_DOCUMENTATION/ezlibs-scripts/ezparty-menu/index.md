# 📄 `scripts/ezlibs-scripts/ezparty-menu.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../ezlibs-scripts/ezparty-menu.lua)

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
| 281 | `M.overview(pid,build,valid)` |
| 286 | `finish(v)` |
| 291 | `abort()` |
| 323 | `M.select(pid,candidates,opts)` |
| 330 | `finish(v)` |
| 336 | `current_items()` |
| 337 | `rows()` |
| 344 | `choices(id)` |
| 361 | `abort()` |
| 375 | `refresh(reset_cursor)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/activityAPI/lobby`, `scripts/activityAPI/party`, `scripts/net-games/menuAPI/main`

Net event subscriptions: `tick`

Net API references: `on`

> Static source scan: 454 lines, SHA-256 prefix `71d672503c33ab2a`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
