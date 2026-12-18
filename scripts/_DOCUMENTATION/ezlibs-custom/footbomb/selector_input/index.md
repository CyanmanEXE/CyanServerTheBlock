# 📄 `scripts/ezlibs-custom/footbomb/selector_input.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../ezlibs-custom/footbomb/selector_input.lua)

## API

| Call | Purpose |
|---|---|
| `bind(rep)` | Bind polling and focus-suspend tracking to rep.control once per representation. |
| `activate(rep, phase)` | Start a guarded selector; phase is bomb, navi or direction. |
| `poll(rep, delta_time)` | Returns phase, action, value for one accepted command, or nil. Skin navigation returns ±1; direction navigation returns Left/Up/Right. A fresh Cancel in the Navi phase returns `navi, back` (no value); Cancel in other base phases is consumed without action. |
| `deactivate(rep)` | Stop polling, discard edges, close only the exact confirmation child if alive. |
| `confirm(player_id, rep, title)` | Open a guarded child Yes/No menu; promise resolves to yes, no, or nil. |

See [selection controls](../README.md#-selection-controls-and-input-handoffs) and [shared MenuAPI input](../../../net-games/menuAPI/input/index.md).

## Source-declared functions

| Line | Signature |
|---:|---|
| 15 | `M.bind(rep)` |
| 22 | `M.activate(rep, phase)` |
| 29 | `M.deactivate(rep)` |
| 40 | `M.poll(rep, dt)` |
| 66 | `M.confirm(player_id, rep, title)` |
| 77 | `on_close(_, st)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/net-games/menuAPI/input`, `scripts/ezlibs-custom/footbomb/constants`, `scripts/net-games/menuAPI/main`

No literal Net event subscriptions detected.

No direct Net API references detected.

> Static source scan: 90 lines, SHA-256 prefix `ac1a9f6e8fdddc51`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
