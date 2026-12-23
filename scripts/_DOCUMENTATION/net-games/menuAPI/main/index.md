# 📄 `scripts/net-games/menuAPI/main.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../net-games/menuAPI/main.lua)

Menu titles are caller-authored by default. Set `counter=true` in the menu spec, layout or slice configuration to explicitly append the scroll position. The liberation theme does not implicitly enable this counter.

Vertical lists may opt into `spec.selection_memory` with a caller-owned table. See [remember selection](../README.md#remember-selection-across-closed-menus).

## Source-declared functions

| Line | Signature |
|---:|---|
| 41 | `tint_copy(src)` |
| 57 | `MenuAPI.get_palette(name)` |
| 68 | `copy_table(src)` |
| 76 | `merge(dst, src)` |
| 84 | `resolve_type(value)` |
| 93 | `stack_for(player_id, create)` |
| 98 | `active(player_id)` |
| 105 | `retained_owner(pid)` |
| 108 | `retain_input(pid)` |
| 113 | `release_retained_input(pid)` |
| 122 | `guard_input(st)` |
| 124 | `play_sfx(player_id, path)` |
| 138 | `hide_ancestor_layers(stack)` |
| 150 | `restore_ancestor_layers(player_id, top)` |
| 178 | `invoke(fn, ...)` |
| 188 | `notify_close(st)` |
| 193 | `flush_close(player_id)` |
| 201 | `move_selection(st, direction)` |
| 223 | `navigate_vertical(st,direction)` |
| 234 | `confirm(st)` |
| 271 | `MenuAPI.open(player_id, spec)` |
| 493 | `MenuAPI.close(player_id,opts)` |
| 512 | `MenuAPI.close_all(player_id,opts)` |
| 533 | `MenuAPI.is_open(player_id)` |
| 534 | `MenuAPI.get_state(player_id)` |
| 535 | `MenuAPI.get_stack(player_id)` |
| 539 | `MenuAPI.guard_inputs(player_id,expected)` |
| 545 | `MenuAPI.refresh(player_id)` |
| 552 | `MenuAPI.set_rows(player_id, rows, preserve_selection)` |
| 586 | `MenuAPI.scroll_rows(player_id,delta)` |
| 594 | `MenuAPI.set_profile(player_id, profile)` |
| 604 | `MenuAPI.scroll_profile(player_id, delta)` |
| 615 | `MenuAPI.set_title(player_id, title)` |
| 622 | `MenuAPI.handle_cancel(player_id)` |
| 715 | `MenuAPI.select(player_id, spec)` |
| 726 | `finish(value)` |
| 753 | `MenuAPI.open_number(player_id,spec,on_done)` |
| 757 | `MenuAPI.select_number(player_id,spec)` |
| 760 | `done(value)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/net-games/main`, `scripts/displayer/displayer`, `scripts/player-interface/main`, `scripts/net-games/ui-safe`, `scripts/net-games/logging`, `scripts/net-games/menuAPI/themes`, `scripts/net-games/menuAPI/input`, `scripts/net-games/menuAPI/rows`, `scripts/net-games/menuAPI/renderer`, `scripts/net-games/menuAPI/layouts/dynamic`, `scripts/net-games/menuAPI/layouts/slice_fit`, `scripts/net-games/menuAPI/number_editor`

Net event subscriptions: `tick`, `player_area_transfer`, `player_disconnect`

Net API references: `is_player`, `on`, `play_sound_for_player`

> Static source scan: 768 lines, SHA-256 prefix `1aa0c1bf5d723cc1`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.

## Modal layers

`hide_ancestors=true` hides all ancestor render layers until the modal is dismissed; retained backgrounds are restored behind the resumed parent. It does not alter PlayerControl ownership or input guards. See [MenuAPI](../README.md).

## Input handoff

MenuAPI uses [shared input guards](../input/index.md) for every menu
type, with physical A/B baselines captured on entry and on actual
PlayerControl focus return. The optional settings policy retains its
separate directional isolation and repeat cadence.

Browse scrolling defaults to the fixed-size thumb, with viewport-based travel. A caller may explicitly opt into proportional height; no shipped built-in menu uses it. See [MenuAPI browsing](../README.md#read-only-browsing-and-independent-scrollbar-counts).
