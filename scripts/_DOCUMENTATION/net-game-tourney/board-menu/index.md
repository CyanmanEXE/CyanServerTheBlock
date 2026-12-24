# 📄 `scripts/net-game-tourney/board-menu.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../net-game-tourney/board-menu.lua)

## API

`select(pid, build, valid, on_action, opts)` returns an Async promise for a selected row ID or nil on cancellation/invalid scope. `build()` returns rows with optional title, visible_rows, fit_all_rows, scroll navigation, scrollbar and input_policy metadata. The width_samples and right_width_samples metadata reserve stable field columns. `valid()` checks scope. Optional `on_action(current_row, menu_state)` returns true to handle selection in place; `opts.on_horizontal(current_row, delta, menu_state)` handles adjustment of an enabled selectable row with `adjust`. Optional `opts.selection_memory` forwards a caller-owned [MenuAPI bookmark](../../net-games/menuAPI/README.md#remember-selection-across-closed-menus) to restore the selected row and viewport after a full close/reopen. The adapter rechecks each row against a fresh build and refreshes changed values without closing the menu. 
   
To open the NPC picker, call `select` from the settings action with `opts.parent=menu_state` (the exact currently active board menu); the child owns input until it closes and the parent resumes at its prior focus and scroll position. Both screens retain scope checks, safeguards and the same 180 virtual-pixel width. See [board menu](../BOARD_MENU.md).

## Source-declared functions

| Line | Signature |
|---:|---|
| 8 | `M.select(pid,build,valid,on_action,opts)` |
| 16 | `finish(v)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/net-games/menuAPI/main`

Live updates use [MenuAPI](../../net-games/menuAPI/live/index.md) and its shared tick.

Net API references: `on`

> Static source scan: 61 lines, SHA-256 prefix `aec2d3efb8ac729f`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
