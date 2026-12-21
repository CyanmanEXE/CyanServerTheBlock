# 📄 `scripts/net-games/menuAPI/option_menu.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../net-games/menuAPI/option_menu.lua)

The legacy facade leaves generated row-position counters off unless `config.counter=true` is supplied. Authored title text is retained.

## Source-declared functions

| Line | Signature |
|---:|---|
| 5 | `OptionMenu.select(player_id, options, title, config)` |
| 19 | `finish(value)` |
| 20 | `rows()` |
| 25 | `call(handler, index, delta, st)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/net-games/menuAPI/layouts/slice_fit`, `scripts/net-games/menuAPI/main`

No literal Net event subscriptions detected.

No direct Net API references detected.

> Static source scan: 60 lines, SHA-256 prefix `2df7a8561128cfb6`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
