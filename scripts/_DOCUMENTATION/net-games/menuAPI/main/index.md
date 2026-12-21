# 📄 `scripts/net-games/menuAPI/main.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../net-games/menuAPI/main.lua)

## Dynamic overflow policy

`MenuAPI.open` records whether a dynamic list permits a scrollbar in `scrollbar_enabled`; `scrollable` now represents actual track visibility after layout. The default is automatic, with `scrollbar=false` available as a visual opt-out. See [MenuAPI guide](../README.md#automatic-scrollbar-visibility-and-width) for the outer-width contract.

## Source-declared functions

| Line | Signature |
|---:|---|
| 39 | `tint_copy(src)` |
| 55 | `MenuAPI.get_palette(name)` |
| 66 | `copy_table(src)` |
| 74 | `merge(dst, src)` |
| 82 | `resolve_type(value)` |
| 91 | `stack_for(player_id, create)` |
| 96 | `active(player_id)` |
| 103 | `retained_owner(pid)` |
| 106 | `retain_input(pid)` |
| 111 | `release_retained_input(pid)` |
| 120 | `guard_input(st)` |
| 122 | `play_sfx(player_id, path)` |
| 135 | `invoke(fn, ...)` |
| 145 | `notify_close(st)` |
| 150 | `flush_close(player_id)` |
| 158 | `move_selection(st, direction)` |
| 176 | `confirm(st)` |
| 203 | `handle_cancel(st)` |
| 213 | `MenuAPI.open(player_id, spec)` |
| 400 | `MenuAPI.close(player_id,opts)` |
| 419 | `MenuAPI.close_all(player_id,opts)` |
| 440 | `MenuAPI.is_open(player_id)` |
| 441 | `MenuAPI.get_state(player_id)` |
| 442 | `MenuAPI.get_stack(player_id)` |
| 444 | `MenuAPI.refresh(player_id)` |
| 451 | `MenuAPI.set_rows(player_id, rows, preserve_selection)` |
| 467 | `MenuAPI.set_profile(player_id, profile)` |
| 477 | `MenuAPI.scroll_profile(player_id, delta)` |
| 488 | `MenuAPI.set_title(player_id, title)` |
| 495 | `MenuAPI.handle_cancel(player_id)` |
| 583 | `MenuAPI.select(player_id, spec)` |
| 594 | `finish(value)` |
| 598 | `spec.on_select(row,index,st)` |
| 602 | `spec.on_result(yes,st)` |
| 606 | `spec.on_cancel(st)` |
| 610 | `spec.on_close(reason,st)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/net-games/main`, `scripts/displayer/displayer`, `scripts/player-interface/main`, `scripts/net-games/ui-safe`, `scripts/net-games/logging`, `scripts/net-games/menuAPI/themes`, `scripts/net-games/menuAPI/input`, `scripts/net-games/menuAPI/rows`, `scripts/net-games/menuAPI/renderer`, `scripts/net-games/menuAPI/layouts/dynamic`, `scripts/net-games/menuAPI/layouts/slice_fit`

Net event subscriptions: `tick`, `player_area_transfer`, `player_disconnect`

Net API references: `is_player`, `on`, `play_sound_for_player`

> Static source scan: 619 lines, SHA-256 prefix `29dc814744d6fc72`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.

## Input handoff

MenuAPI uses [shared input guards](../input/index.md) for every menu
type, with physical A/B baselines captured on entry and on actual
PlayerControl focus return. The optional settings policy retains its
separate directional isolation and repeat cadence.
