# 📄 `scripts/net-game-tourney/board-menu.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../net-game-tourney/board-menu.lua)

## API

`select(pid, build, valid, on_action)` returns an Async promise for a selected row ID or nil on cancellation/invalid scope. `build()` returns rows with optional title, visible_rows and fit_all_rows metadata; `valid()` checks scope. Optional `on_action(current_row)` returns true to handle selection in place, refreshing changed rows without closing the menu. Used for the NPC toggle list. The adapter keeps 180 virtual-pixel width and preserves valid scroll position on updates. See [board menu](../BOARD_MENU.md).

## Source-declared functions

| Line | Signature |
|---:|---|
| 6 | `signature(rows)` |
| 29 | `M.select(pid,build,valid,on_action)` |
| 33 | `finish(v)` |
| 38 | `s.refresh()` |
| 50 | `on_confirm(row)` |
| 61 | `on_close(reason)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/net-games/menuAPI/main`

Net event subscriptions: `tick`

Net API references: `on`

> Static source scan: 65 lines, SHA-256 prefix `c2c09d32cea3cd47`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
