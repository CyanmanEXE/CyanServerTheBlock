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
| 118 | `guard_input(st)` |
| 120 | `play_sfx(player_id, path)` |
| 133 | `invoke(fn, ...)` |
| 143 | `notify_close(st)` |
| 148 | `flush_close(player_id)` |
| 156 | `move_selection(st, direction)` |
| 174 | `confirm(st)` |
| 201 | `handle_cancel(st)` |
| 211 | `MenuAPI.open(player_id, spec)` |
| 382 | `MenuAPI.close(player_id,opts)` |
| 401 | `MenuAPI.close_all(player_id,opts)` |
| 422 | `MenuAPI.is_open(player_id)` |
| 423 | `MenuAPI.get_state(player_id)` |
| 424 | `MenuAPI.get_stack(player_id)` |
| 426 | `MenuAPI.refresh(player_id)` |
| 433 | `MenuAPI.set_rows(player_id, rows, preserve_selection)` |
| 449 | `MenuAPI.set_profile(player_id, profile)` |
| 459 | `MenuAPI.scroll_profile(player_id, delta)` |
| 470 | `MenuAPI.set_title(player_id, title)` |
| 477 | `MenuAPI.handle_cancel(player_id)` |
| 553 | `MenuAPI.select(player_id, spec)` |
| 564 | `finish(value)` |
| 568 | `spec.on_select(row,index,st)` |
| 572 | `spec.on_result(yes,st)` |
| 576 | `spec.on_cancel(st)` |
| 580 | `spec.on_close(reason,st)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/net-games/main`, `scripts/displayer/displayer`, `scripts/player-interface/main`, `scripts/net-games/ui-safe`, `scripts/net-games/logging`, `scripts/net-games/menuAPI/themes`, `scripts/net-games/menuAPI/input`, `scripts/net-games/menuAPI/rows`, `scripts/net-games/menuAPI/renderer`, `scripts/net-games/menuAPI/layouts/dynamic`, `scripts/net-games/menuAPI/layouts/slice_fit`

Net event subscriptions: `tick`, `player_area_transfer`, `player_disconnect`

Net API references: `is_player`, `on`, `play_sound_for_player`

> Static source scan: 589 lines, SHA-256 prefix `a266d055b727c95c`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
