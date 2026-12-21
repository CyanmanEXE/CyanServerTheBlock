# 📄 `scripts/ezlibs-scripts/ezparty-menu.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../ezlibs-scripts/ezparty-menu.lua)

## Live party UI

[Party menu guide](../../PARTY_MENU.md) describes the browser, member markers and overview. `M.rows(candidates, opts)` uses `opts.player_id` or a candidate's `is_own` field to mark and pin the viewer's party. `M.roster_rows(party,pid,opts)` produces nonselectable, fixed two-column roster rows and `M.overview(pid,build,valid)` resolves the selected action ID or nil. `M.select` keeps the four-row browser and opens a live roster/options child. No party membership is stored in the UI.

## Source-declared functions

| Line | Signature |
|---:|---|
| 7 | `safe(name,...)` |
| 11 | `label(pid)` |
| 14 | `mugshot(row,pid,opts)` |
| 22 | `M.is_own(item,pid)` |
| 33 | `M.roster_rows(party,pid,opts)` |
| 55 | `M.rows(candidates,opts)` |
| 59 | `add(item)` |
| 78 | `signature(rows,title)` |
| 80 | `value(v)` |
| 83 | `cell(r)` |
| 108 | `M.overview(pid,build,valid)` |
| 113 | `finish(v)` |
| 118 | `abort()` |
| 122 | `s.refresh()` |
| 136 | `on_confirm(row)` |
| 145 | `on_close(reason)` |
| 150 | `M.select(pid,candidates,opts)` |
| 157 | `finish(v)` |
| 163 | `current_items()` |
| 164 | `rows()` |
| 179 | `choices(id)` |
| 193 | `abort()` |
| 199 | `refresh(reset_cursor)` |
| 215 | `session.refresh()` |
| 221 | `on_confirm(row,_,st)` |
| 235 | `on_confirm(r)` |
| 258 | `on_select(r)` |
| 259 | `on_close(reason)` |
| 269 | `on_close(reason)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/net-games/menuAPI/main`

Net event subscriptions: `tick`

No direct Net API references detected.

> Static source scan: 273 lines, SHA-256 prefix `90d5ba499da8803a`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
