# 📄 `scripts/net-games/menuAPI/rows.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../net-games/menuAPI/rows.lua)

`capture(state)` and `restore(state, bookmark)` preserve the row ID and viewport anchor; restore finds the closest valid focus if the previous row is gone. MenuAPI owns the bookmark lifecycle. See [remember selection](../README.md#remember-selection-across-closed-menus).

## Source-declared functions

| Line | Signature |
|---:|---|
| 1 | `copy_table(src)` |
| 7 | `normalize_rows(rows)` |
| 21 | `row_selectable(row)` |
| 25 | `first_selectable(rows)` |
| 30 | `next_selectable(rows, start, direction)` |
| 43 | `bounds(st)` |
| 48 | `first_in_page(st,direction)` |
| 58 | `ensure_visible(st)` |
| 76 | `initial(st,requested)` |
| 93 | `capture(st)` |
| 99 | `restore(st,bookmark)` |
| 122 | `layout_ready(st)` |
| 138 | `browse(st,direction)` |
| 168 | `scroll(st,delta)` |
| 179 | `counted(st,row)` |
| 186 | `scroll_metrics(st,visible)` |
| 204 | `scroll_progress(st,metrics)` |
| 215 | `counter(st,metrics)` |
| 229 | `append_cancel(rows)` |
| 235 | `adjust(row,delta)` |

## 🔗 Dependencies and runtime integration

No literal `require` imports detected.

No literal Net event subscriptions detected.

No direct Net API references detected.

> Static source scan: 253 lines, SHA-256 prefix `4e025409aae853b8`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
