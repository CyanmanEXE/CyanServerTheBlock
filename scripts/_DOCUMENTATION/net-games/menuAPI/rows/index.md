# 📄 `scripts/net-games/menuAPI/rows.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../net-games/menuAPI/rows.lua)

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
| 91 | `layout_ready(st)` |
| 102 | `browse(st,direction)` |
| 132 | `scroll(st,delta)` |
| 143 | `counted(st,row)` |
| 150 | `scroll_metrics(st,visible)` |
| 168 | `scroll_progress(st,metrics)` |
| 179 | `counter(st,metrics)` |
| 193 | `append_cancel(rows)` |
| 199 | `adjust(row,delta)` |

## 🔗 Dependencies and runtime integration

No literal `require` imports detected.

No literal Net event subscriptions detected.

No direct Net API references detected.

> Static source scan: 217 lines, SHA-256 prefix `e441f2b3c16695cd`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
