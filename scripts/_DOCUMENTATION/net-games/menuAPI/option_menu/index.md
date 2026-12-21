# 📄 `scripts/net-games/menuAPI/option_menu.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../net-games/menuAPI/option_menu.lua)

## Optional input and redraw policies

`config.vertical_navigation_priority=true` forwards the direction-transition policy to MenuAPI. `config.replace_changed_glyphs=true` opts into replacing changed text glyphs on refresh. Both are opt-in; zero-based selection indices, Cancel and the existing menu input guard are unchanged.

## Source-declared functions

| Line | Signature |
|---:|---|
| 5 | `OptionMenu.select(player_id, options, title, config)` |
| 19 | `finish(value)` |
| 20 | `rows()` |
| 25 | `call(handler, index, delta, st)` |
| 49 | `on_horizontal(_,index,delta,st)` |
| 50 | `on_confirm(_,index,st)` |
| 51 | `on_select(_,index)` |
| 52 | `on_cancel()` |
| 53 | `on_close(reason)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/net-games/menuAPI/layouts/slice_fit`, `scripts/net-games/menuAPI/main`

No literal Net event subscriptions detected.

No direct Net API references detected.

> Static source scan: 60 lines, SHA-256 prefix `37e6e7e47d237abd`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
