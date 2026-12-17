# 📄 `scripts/net-games/menuAPI/main.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../net-games/menuAPI/main.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 37 | `tint_copy(src)` |
| 53 | `MenuAPI.get_palette(name)` |
| 64 | `copy_table(src)` |
| 72 | `merge(dst, src)` |
| 80 | `resolve_type(value)` |
| 89 | `stack_for(player_id, create)` |
| 94 | `active(player_id)` |
| 101 | `retained_owner(pid)` |
| 104 | `retain_input(pid)` |
| 109 | `release_retained_input(pid)` |
| 119 | `guard_input(st)` |
| 120 | `fresh_press(st, ctrl, owner, action)` |
| 123 | `play_sfx(player_id, path)` |
| 136 | `invoke(fn, ...)` |
| 146 | `notify_close(st)` |
| 151 | `flush_close(player_id)` |
| 159 | `move_selection(st, direction)` |
| 177 | `confirm(st)` |
| 204 | `handle_cancel(st)` |
| 214 | `MenuAPI.open(player_id, spec)` |
| 385 | `MenuAPI.close(player_id,opts)` |
| 404 | `MenuAPI.close_all(player_id,opts)` |
| 425 | `MenuAPI.is_open(player_id)` |
| 426 | `MenuAPI.get_state(player_id)` |
| 427 | `MenuAPI.get_stack(player_id)` |
| 429 | `MenuAPI.refresh(player_id)` |
| 436 | `MenuAPI.set_rows(player_id, rows, preserve_selection)` |
| 452 | `MenuAPI.set_profile(player_id, profile)` |
| 462 | `MenuAPI.scroll_profile(player_id, delta)` |
| 473 | `MenuAPI.set_title(player_id, title)` |
| 480 | `MenuAPI.handle_cancel(player_id)` |
| 562 | `MenuAPI.select(player_id, spec)` |
| 573 | `finish(value)` |
| 577 | `spec.on_select(row,index,st)` |
| 581 | `spec.on_result(yes,st)` |
| 585 | `spec.on_cancel(st)` |
| 589 | `spec.on_close(reason,st)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/net-games/main`, `scripts/displayer/displayer`, `scripts/player-interface/main`, `scripts/net-games/ui-safe`, `scripts/net-games/logging`, `scripts/net-games/menuAPI/themes`, `scripts/net-games/menuAPI/input`, `scripts/net-games/menuAPI/rows`, `scripts/net-games/menuAPI/renderer`, `scripts/net-games/menuAPI/layouts/dynamic`, `scripts/net-games/menuAPI/layouts/slice_fit`

Net event subscriptions: `tick`, `player_area_transfer`, `player_disconnect`

Net API references: `is_player`, `on`, `play_sound_for_player`

> Static source scan: 598 lines, SHA-256 prefix `f04e0af719b3a5e4`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
