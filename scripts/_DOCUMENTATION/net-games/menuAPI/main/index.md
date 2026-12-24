# 📄 `scripts/net-games/menuAPI/main.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../net-games/menuAPI/main.lua)

Menu titles are caller-authored by default. Set `counter=true` in the menu spec, layout or slice configuration to explicitly append the scroll position. The liberation theme does not implicitly enable this counter.

Vertical lists may opt into `spec.selection_memory` with a caller-owned table. See [remember selection](../README.md#remember-selection-across-closed-menus).

`MenuAPI.selector(session, spec)` opens a [directional selector](../selector/index.md) on an existing polling session.

## Public entry points

[Start with the developer guide](../README.md). The following names come from the Phase 9 module. Imported helpers and aliases are shown by name. Configuration tables are exposed as config, tint_palettes and menu_types.

- `MenuAPI.visual_scope`
- `MenuAPI.cell_rows`
- `MenuAPI.focused_cell`
- `MenuAPI.open_targets(pid,spec)`
- `MenuAPI.selector`
- `MenuAPI.open_settings(player_id,spec,done)`
- `MenuAPI.get_palette(name)`
- `MenuAPI.open(player_id, spec)`
- `MenuAPI.live(pid,spec)`
- `MenuAPI.push`
- `MenuAPI.close(player_id,opts)`
- `MenuAPI.close_all(player_id,opts)`
- `MenuAPI.is_open(player_id)`
- `MenuAPI.get_state(player_id)`
- `MenuAPI.get_stack(player_id)`
- `MenuAPI.guard_inputs(player_id,expected)`
- `MenuAPI.refresh(player_id)`
- `MenuAPI.set_rows(player_id, rows, preserve_selection)`
- `MenuAPI.scroll_rows(player_id,delta)`
- `MenuAPI.set_profile(player_id, profile)`
- `MenuAPI.scroll_profile(player_id, delta)`
- `MenuAPI.set_title(player_id, title)`
- `MenuAPI.handle_cancel(player_id)`
- `MenuAPI.select(player_id, spec)`
- `MenuAPI.open_number(player_id,spec,on_done)`
- `MenuAPI.select_number(player_id,spec)`

## Modal layers

`hide_ancestors=true` hides all ancestor render layers until the modal is dismissed; retained backgrounds are restored behind the resumed parent. It does not alter PlayerControl ownership or input guards. See [MenuAPI](../README.md).

## Input handoff

MenuAPI uses [shared input guards](../input/index.md) for every menu
type, with physical A/B baselines captured on entry and on actual
PlayerControl focus return. The optional settings policy retains its
separate directional isolation and repeat cadence.

Browse scrolling defaults to the fixed-size thumb, with viewport-based travel. A caller may explicitly opt into proportional height; no shipped built-in menu uses it. See [MenuAPI browsing](../README.md#read-only-browsing-and-independent-scrollbar-counts).
