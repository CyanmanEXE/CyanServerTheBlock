# 📄 `scripts/net-games/menuAPI/option_menu.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../net-games/menuAPI/option_menu.lua)

The legacy facade leaves generated row-position counters off unless `config.counter=true` is supplied. Authored title text is retained. Optional `config.selection_memory` forwards the same table to MenuAPI; reuse it only with the same ordered options (legacy IDs are generated from indices). See [remember selection](../README.md#remember-selection-across-closed-menus).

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

> Static source scan: 61 lines, SHA-256 prefix `8e13c1a0964dd144`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
