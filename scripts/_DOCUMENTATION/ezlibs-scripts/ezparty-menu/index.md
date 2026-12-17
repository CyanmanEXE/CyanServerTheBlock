# 📄 `scripts/ezlibs-scripts/ezparty-menu.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../ezlibs-scripts/ezparty-menu.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 3 | `safe(name,...)` |
| 7 | `label(pid)` |
| 10 | `M.rows(candidates,opts)` |
| 34 | `signature(rows)` |
| 53 | `M.select(pid,candidates,opts)` |
| 60 | `finish(v)` |
| 66 | `rows()` |
| 72 | `refresh()` |
| 89 | `on_confirm(row,_,st)` |
| 102 | `on_confirm(r)` |
| 127 | `on_select(r)` |
| 128 | `on_close(reason)` |
| 138 | `on_close(reason)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/net-games/menuAPI/main`

Net event subscriptions: `tick`

Net API references: `on`

> Static source scan: 142 lines, SHA-256 prefix `03a6c98110cd0810`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
