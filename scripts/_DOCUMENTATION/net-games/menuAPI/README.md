# MenuAPI

> 📡 **Current-source update · 2026-11-11:** This authored guide is retained from the uploaded `internal_test_server(2).zip`. Its existing narrative/examples have **not** been exhaustively rewritten. For refreshed function signatures, parameters, dependencies, table initializers, and source line numbers, see the [regenerated module index](index.md) and current systems guide. If older instructions here conflict with the current Lua implementation, follow the linked source references.


MenuAPI is a small BN-style menu layer built on net-games **Displayer**, **InputController**, and `ui-safe.lua`. It handles menu stacks, input locking, held-button handoffs, scrolling lists, profile cards, confirmation prompts, safe sprite cleanup, and partial redraws.

```lua
local MenuAPI = require("scripts/net-games/menuAPI/main")

MenuAPI.open(player_id, {
  type = "scroll_list",
  title = "Choose one",
  rows = {
    { id="a", text="Alpha", right="10" },
    { id="b", text="Beta" },
  },
  on_select = function(row, index)
    print("picked", row.id, index)
  end,
})
```

Built-in types are `scroll_list`, `info_window`, `compact_menu`, `confirm_prompt`, and `profile_list`. Most visual values can be overridden with `layout = { ... }`; rows may also provide `icon_texture`, `icon_anim`, `icon_state`, `enabled=false`, `right`, and `on_select`.

Useful calls:

```lua
MenuAPI.is_open(player_id)
MenuAPI.get_state(player_id)
MenuAPI.set_rows(player_id, rows, true) -- true keeps matching row.id selected
MenuAPI.set_profile(player_id, profile)
MenuAPI.refresh(player_id)
MenuAPI.close(player_id)
MenuAPI.close_all(player_id)
```

`confirm_prompt` uses `default_selection = 1` (Yes) or `2` (No), `lines = {...}`, and `on_result = function(yes) ... end`.

Default art is expected under `/server/assets/ui/menuAPI/` (`menu1.png`, `menu2.png`, `menu3.png`, `cursor.png`, `scroll.png`). Copy that asset folder from `shadis_hp`, or override texture paths in each menu's `layout`.

## 🎮 Managed controller ownership (November 2026)

MenuAPI opens a `PlayerControl` session for the root menu and a child session for each pushed menu. Only the top session polls the shared InputController. A foreign focus owner cannot be displaced or reclaimed from the server tick. Each closed menu removes its own UI through `session:on_close`, including on player disconnect.

`MenuAPI.open(player_id, spec)` returns `nil, reason` when another unrelated PlayerControl root is active. For a menu opened intentionally from an already managed parent, pass `spec.parent_session=parent_session`. Native input settling is applied by `session:guard_input(...)`.

`MenuAPI.close(player_id,{keep_locked=true})` and `close_all(...,{keep_locked=true})` preserve the former option by acquiring a named PlayerControl engine capture before releasing the menu. Opening a new MenuAPI root or closing without `keep_locked` releases that retained capture. For new code, prefer an explicitly owned PlayerControl capture scope instead.


## PlayerInterface input-owner handoff (2026-11-20)

`MenuAPI` receives the active controller **and** its ownership token from
`st.control_session:input()`. Both returned values must be assigned directly:

```lua
local ctrl, owner
if st and st.control_session then
    ctrl, owner = st.control_session:input()
end
```

Never write `local ctrl, owner = st and st.control_session and
st.control_session:input()`; a Lua logical expression collapses a multiple-result
call to one value, dropping `owner`. When the controller has been claimed by
PlayerInterface, `ctrl:is_action_pressed(action, nil)` intentionally returns
`false`, so menus render but ignore buttons.

Gold Prog shops use `MenuAPI.open()` from inside an eznpcs native movement
capture. The input session is allowed to claim logical controller input without
releasing the NPC's movement lock. For a welcome textbox, open the shop only
from its completion callback after the textbox's PlayerInterface session closes.

Regression test from the server root (after installing the Gold Prog shop):

```bash
lua scripts/net-games/menuAPI/tests/test_input_owner.lua
```

The test uses the actual MenuAPI, PlayerInterface, and Gold Prog shop modules,
with ONB rendering and persistent memory mocked. It covers Up/Down/Confirm/Cancel,
all 13 ability rows, Owned refresh, NPC captures, and textbox-to-shop handoff.


## 🎮 Shared guarded polling for custom UI

The [input module](input/index.md) exposes the same transition and edge
policy used internally by MenuAPI. A custom surface can use it with an
existing managed PlayerControl session; it does not have to render a
MenuAPI list.

```lua
local Input = require("scripts/net-games/menuAPI/input")
local cfg = {input_settle_seconds=0.20}
local st = {control_session=session}
session:poll({}) -- choose polling instead of input callbacks
session:on_suspend(function() st.focus_lost = true end)
Input.guard(st, cfg)

-- On each UI tick, only the current session may poll:
local ctrl, owner = session:input()
if ctrl then
    if st.focus_lost then
        st.focus_lost = false
        Input.guard(st, cfg)
    end
    local cancel, confirm, direction, pressed, repeated =
        Input.step(st, ctrl, owner, cfg, delta_time)
    if cancel then
        -- handle cancel
    elseif confirm then
        -- handle confirm
    elseif pressed or repeated then
        -- navigate
    end
else
    st.focus_lost = true
end
```

### Responsive Confirm and Cancel

`Input.guard` discards old edges, snapshots the controller's physical
button history, and starts the short transition interval (0.20 s by
default). A/B now use explicit Pressed events instead of waiting for
neutral polling ticks. A release followed by a new press can be
recognized even between two server ticks. The first fresh press after
the transition is also valid immediately.

During the transition, an ambiguous initial press is still discarded:
it could be the interaction that opened the menu. A genuine release
of the same button followed by a new press can act before the interval
ends; held directional inputs still prevent confirmation during this
interval. Held, scroll/repeat, duplicate release and synthetic release
events do not themselves confirm or cancel anything. A longer separate
controller swallow remains authoritative. Directional settling remains
unchanged.

`Input.step` returns nil while the transition is settling unless a
deliberate button gesture is eligible. On the settle boundary it clears
directional edges, without replacing the button-history baseline.
Once ready, it consumes Confirm, Cancel and every navigation edge in
the current sample, returning both direction-press and repeat information.
The caller chooses one action and performs its own UI/game-state
validation. Do not poll by owner token alone: parent and child
PlayerControl sessions may share that token. Snapshot on the actual
focus-return callback rather than waiting for the next tick.
Do not restart the transition guard on each ordinary selection change;
`Input.navigation_guard` discards incompatible edges and rebases the
A/B history without requiring a neutral poll.

An optional `release_ticks_to_arm` setting is only used by the legacy
logical-edge fallback for a nonstandard controller that cannot provide
physical history. The actual shared InputController uses event-based
arming regardless of that value.

Custom UI may set `allow_released_tap=true` to accept a single direction
edge released between polling ticks when no direction is active; standard
MenuAPI retains its existing active-direction behavior. FootBomb uses
this helper for all three custom selectors and opens confirmation menus
with `MenuAPI.select(player_id, {parent_session=session, ...})`.
See [FootBomb selection controls](../../ezlibs-custom/footbomb/README.md#-selection-controls-and-input-handoffs).

## 🎨 Panel sizing and live rows

The `layouts/slice_fit.lua` policy accepts `slice_fit_x`, `slice_fit_y`, `slice_fit_padding` and panel-specific `header_` / `body_` variants. Panel-specific settings take precedence over general settings and theme defaults. Built-in themes default to compact vertical header fit; disable with `header_slice_fit_y=false`. The underlying sliced sprite renderer uses opt-in `fit_x` / `fit_y`. Profile overrides are supported by the fit policy.

Use `MenuAPI.set_rows(player_id, rows, true)` to refresh while retaining selection where possible. `row.highlight_tint` overrides selected enabled row tint. `hide_on_suspend=false` retains parent visuals behind a higher-z child. `layout.fixed_width`, `row_advance` and `fit_all_rows` support fixed-width adaptive lists. Party and tournament roster rows use `selectable=false`, `roster=true`, `roster_columns` and optional `second_cell`. Each cell can set its own `tint`; otherwise it inherits the menu row tint. 

### Automatic scrollbar visibility and width

Dynamic vertical menus use the plain header/body when every row fits in the measured viewport. Once the row count exceeds the **actual** visible row count (including Cancel, passive rows and screen-height clamping), MenuAPI switches to the scrollbar artwork and renders the track and thumb. The decision is repeated on live row updates; the next draw removes obsolete slices and thumb sprites without reopening the menu or resetting input ownership.

- `scrollbar = true` (or omitted): automatically display the track and thumb only when needed.
- `scrollbar = false`: keep the plain art even when rows overflow; scrolling input remains available.
- `layout.fixed_width` is the **total visible menu width in virtual pixels**, excluding any separate profile or external mugshot. For example, `fixed_width = 180` means 180 with or without a track, subject to screen bounds and minimum usable width. The width budget includes the scrollbar extension in both states. Without a scrollbar the plain 9-slice fills that area. Auto-sized menus use the same width calculation in both states; changing text or width samples may still change their measured width.
- Roster columns and regular row offsets retain their content-width budget. Menus opting into balanced cursor padding center that content when the track is hidden.
- `fit_all_rows = true` tries to fit all rows without overlapping text; if they cannot fit, it falls back to the normal scrolling viewport.
- Separate profile details retain their existing `profile.scrollbar` opt-in; their track is shown only when wrapped lines overflow. Profile maximum width includes the track extension.
- Explicit custom header/body assets are preserved. A caller-supplied fixed background cannot be swapped automatically; an embedded track remains part of that image.

```lua
MenuAPI.open(player_id, {
    type = "scroll_list",
    title = "Available parties",
    rows = party_rows,
    visible_rows = 4,
    scrollbar = true,
    layout = { fixed_width = 180 },
})
```

`MenuAPI.set_rows(player_id, updated_rows, true)` refreshes this layout in place. No separate menu implementation, new sprites or input cooldown is needed.

For live lists use `replace_changed_glyphs=true` to replace changed glyphs rather than retaining obsolete sprite properties. For lists without adjustable horizontal values, `vertical_navigation_priority=true` gives vertical navigation priority over competing directional edges. Both flags are also available via `OptionMenu.select`'s config. They supplement the normal MenuAPI input settle/release guards; they do not change global guard durations. Gameplay handlers must separately reject reentry when a managed PlayerControl session or a pending gameplay capture owns the player.

See [slice fit](layouts/slice_fit/index.md), [party browser](../../PARTY_MENU.md) and [tournament board](../../net-game-tourney/BOARD_MENU.md).

## Settings menus

Use `input_policy = "settings"` in the menu spec for adjustable rows.
This directional policy is opt-in; ordinary menus retain their original
directional input/repeat behavior. All menus use responsive A/B arming.

- Vertical navigation wins diagonal input. A held horizontal direction
  must be released before it can adjust the newly selected row.
- Opposing directions block their axis until neutral.
- Number adjustments and list navigation repeat after
  `MenuAPI.config.settings_first_repeat_seconds` (default 0.42 s)
  and then at `settings_repeat_seconds` (default 0.16 s).
- Boolean rows with `row.adjust.kind = "toggle"` ignore held repeats.
- Confirm/Cancel require a fresh physical press with the D-pad released.
  They use the shared event-based arming described above; there is no
  extra neutral-tick delay after row changes.

The policy consumes physical-axis snapshots from the active,
owner-checked InputController; it does not claim input or register
new event handlers. For examples see the
[FootBomb referee menu](../../ezlibs-custom/footbomb/referee_menu/index.md).
