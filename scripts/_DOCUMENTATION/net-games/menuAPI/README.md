# MenuAPI developer guide

[Module index](index.md) · [Public functions](main/index.md) · [Phase 9 audit and cleanup](../../ezlibs-scripts/phase9.md)

## Choose a starting point

| What you are building | Entry point | Existing example |
|---|---|---|
| Ordinary actions, Ready, Join or Cancel | `Menu.open` for a state or `Menu.select` for a promise | Liberation cooperative ready check and FootBomb referee |
| Changing list with a stable selection | [Menu.live](live/index.md) | Party browser and board menu |
| Custom tile or directional picker | [Menu.selector](selector/index.md) | Commander movement and FootBomb |
| Editable form | [Menu.open_settings](settings/index.md) and [number editor](number_editor/index.md) | Liberation host rules |
| Passive or selectable columns | [Menu.cell_rows](cells/index.md) | Party roster and optional kick grid |
| Actor preview list | [Menu.open_targets](targets/index.md) | Free camera tracking |
| Arrows, prompts or camera previews | [Directional overlay and hints](targets/index.md) | Liberation survey |
| Timed visuals or numeric map labels | [View cleanup and world numbers](visuals/index.md) | Tournament overlays and HP digits |

Examples use either Menu or MenuAPI as a local name for the same module.

## Ownership and input

The game supplies valid actions and targets. ActivityAPI validates membership, roles and launch reservations. Player-interface manages input, camera and HUD sessions. MenuAPI draws the view and interprets actions from its session. Displayer and UISafe handle rendering. World number bots are managed separately.

1. Use normal list input for action rows. Keep vertical_navigation_priority enabled when a direction and Confirm arrive together. Reserve input_policy="settings" for editable fields because it suppresses Confirm and Cancel while an axis is held.
2. Prefer the managed selector for a custom surface. Reuse the current polling session and give each action a single consumer. Do not create another raw virtual_input listener.
3. Use stable IDs for live content and include a membership generation when an actor can leave and return. Recheck permissions on submission. Bind delayed updates to the exact view with view:guard and attach cleanup with view:own or view:defer.
4. Keep gameplay outcomes in the adapter. A closed or interrupted screen must not publish a draft or restore its old camera over another owner.

## First menu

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

## Trailing status icons

Measured dynamic list rows may specify `trailing_icons` to show multiple
right-aligned, non-interactive status sprites after the label and any right
value. They reserve their own layout width, follow text fit scaling, and are
vertically centered against the row text. All groups share the same right edge
before the scroll track. Fixed-art backgrounds and roster cells do not use this
feature.

```lua
local root = "/server/assets/ezlibs-custom/nebulous-liberations/ui/"
local rows = {
    {id="boss", text="Boss: BigBrute 500",
     highlight_tint=MenuAPI.config.highlight_tint,
     trailing_icons={
         {texture_path=root.."move.png", animation_path=root.."move.animation",
          anim_state="ui", width=16, height=16, scale=1.25, enabled=true},
         {texture_path=root.."attack.png", animation_path=root.."attack.animation",
          anim_state="ui", width=16, height=16, scale=1.25, enabled=false},
     }},
}
```

Each icon's `enabled` is independent of cursor selection; it defaults to true,
and a disabled row dims all its icons. Available icons use
`MenuAPI.config.highlight_tint` (the shared blue highlight), unavailable
icons use `MenuAPI.config.disabled_tint`. Per-icon `tint` and
`disabled_tint` override those colors. Icons default to `color_mode=2`
for recoloring the supplied art; an icon may explicitly override
`color_mode`. Width/height are native pixels, and scale defaults to 1.
Normal row selection and input guards are unchanged.

Update `enabled` on the active menu's normalized rows and call
`MenuAPI.refresh(player_id)` when a status changes, or use
`MenuAPI.set_rows(player_id, rows, true)` to replace rows while preserving
a matching ID. The renderer and UISafe own allocation, tint updates, scrolling
and cleanup; do not draw or erase these sprites manually.

## Remember selection across closed menus

By default a newly opened menu starts at its initial cursor. A pushed child
menu already preserves its parent's selection and viewport automatically.
For a workflow that **closes** a list before opening a native textbox or
another independent menu, opt into `selection_memory`:

```lua
local memory = {} -- one per player, per logical menu/interaction
local function open_settings()
    return MenuAPI.select(player_id, {
        type = "option_menu",
        title = "Settings",
        rows = build_settings_rows(), -- stable, unique row.id values
        selection_memory = memory,
        visible_rows = 4,
        input_policy = "settings",
    })
end

-- From an existing async coroutine:
local field = Async.await(open_settings())
if field == "title" then
    local title = Async.await(Async.prompt_player(player_id, 30, current_title))
    if title and title ~= "" then save_title(title) end
    -- Revalidate the activity/host scope before reopening.
    if still_current() then
        field = Async.await(open_settings())
    end
end
```

- `MenuAPI.open` and `MenuAPI.select` accept the same caller-owned table
  for vertical list menus (scroll list, compact, profile, option and settings).
  `OptionMenu.select` accepts `config.selection_memory` for fixed-order
  legacy lists; its IDs are generated from indices.
- The table is updated on ordinary Select, Cancel or explicit Close before
  the close callback/promise resolves. Reuse the **same table**, not a copy.
  An empty or omitted table starts normally; an existing bookmark overrides
  the initial `cursor`. Replace the table to reset it.
- Row IDs restore the selection and first visible row, even if labels,
  values or row order changed. A removed or disabled selection falls back
  to the nearest selectable row; a previously passive browse viewport can
  remain cursor-free. The offset is clamped to the actual fitted viewport.
  Live `set_rows(..., true)` on opt-in lists also preserves this anchor;
  passing false resets the current list normally.
- No input state, callbacks, UI allocations, or activity state are restored.
  New menu sessions retain all normal entry/held-button safeguards.
  A bookmark is ignored by another player, and forced closes (area change,
  disconnect, invalid scope, draw error or close-all) do not overwrite it.
- Give each distinct list its own table; discard it on interaction end or
  scope change. Do not share it across unrelated players, lobbies, targets,
  or new gameplay choices. Confirm prompts and display-only windows do not
  use this row bookmark. No global selection cache is maintained.

## Managed controller ownership

MenuAPI opens a `PlayerControl` session for the root menu and a child session for each pushed menu. Only the top session polls the shared InputController. A foreign focus owner cannot be displaced or reclaimed from the server tick. Each closed menu removes its own UI through `session:on_close`, including on player disconnect. When PlayerControl closes the UI root for an exclusive tournament board, each menu inherits the interruption reason (`tournament_board`), retires its own sprites/glyphs, and resolves an awaited selection as nil. A callback cannot reopen a managed menu while the exclusive session is alive. Normal menu selection and cancellation are unchanged.

`MenuAPI.open(player_id, spec)` returns `nil, reason` when another unrelated PlayerControl root is active. For a menu opened intentionally from an already managed parent, pass `spec.parent_session=parent_session`. Native input settling is applied by `session:guard_input(...)`.

`MenuAPI.close(player_id,{keep_locked=true})` and `close_all(...,{keep_locked=true})` preserve the former option by acquiring a named PlayerControl engine capture before releasing the menu. Opening a new MenuAPI root or closing without `keep_locked` releases that retained capture. For new code, prefer an explicitly owned PlayerControl capture scope instead.


## PlayerInterface input-owner handoff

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


## Low-level polling for custom UI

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

Use `MenuAPI.set_rows(player_id, rows, true)` to refresh while retaining selection where possible. All selectable rows use the shared blue `MenuAPI.config.highlight_tint` by default when focused. A menu may supply `highlight_tint={...}` or `highlight_tint=false` to override or disable its default. A row may override that color with `row.highlight_tint` (or explicitly opt out with false). Right-hand values and adjustable controls follow the selected row color; `right_highlight_tint` overrides it or false retains their normal tint. Portraits and action-status icons retain their own meaning and colors. `hide_on_suspend=false` retains parent visuals behind a higher-z child. Set `hide_ancestors=true` on a centered modal that would otherwise overlap retained background menus. It temporarily erases every underlying menu layer without closing those menus or changing their selection, scroll position, or input ownership stack. On return, the active parent and previously retained backgrounds are redrawn in stack order, subject to any remaining modal. This option defaults to false; ordinary offset popups keep their existing behavior. `layout.fixed_width`, `row_advance` and `fit_all_rows` support fixed-width adaptive lists. Tournament roster rows use `selectable=false`, `roster=true`, `roster_columns` and optional `second_cell`; the panel and scrollbar variant share the same outer width; no track is drawn if the counted rows fit in one viewport.

See [slice fit](layouts/slice_fit/index.md), [party browser](../../PARTY_MENU.md) and [tournament board](../../net-game-tourney/BOARD_MENU.md).

## Read-only browsing and independent scrollbar counts

Vertical lists (`scroll_list`, `compact_menu`, `option_menu`,
`settings_menu` and `profile_list`) have separate activation, navigation
and scrollbar policies:

| Menu option | Values | Behavior |
|---|---|---|
| `scroll_navigation` | `selectable` (default), `browse` | Selectable skips inert rows and wraps as before. Browse moves among visible selectable rows and scrolls one physical row through inert spans. It stops at the actual viewport endpoints. |
| `scrollbar_rows` | `all` (default), `selectable` | All includes passive and active rows in scrollbar calculations. Selectable counts only rows that are both selectable and enabled. |
| `scrollbar_position` | `cursor`, `viewport` | Cursor tracks the counted rank of the focused row. Viewport tracks the counted rows scrolled past; excluded rows contribute no movement. Browse defaults to viewport, otherwise cursor. |
| `scrollbar_thumb` | `fixed`, `proportional` | Fixed preserves the existing 8×13 thumb. Proportional uses the largest counted window divided by total counted rows, within the track channel and minimum thumb size. All menus default to fixed, including browse lists. Row counts affect track visibility and travel, not thumb artwork size. Proportional height is an explicit opt-in only. |
| `scrollbar` | `true`, `false` | Enable/disable the visible track independently of navigation. |
| `counter` | `false` (default), `true` | Explicitly opt into a generated row-position or viewport-range suffix on the header. Independent of scrollbar visibility. |

Set `selectable=false` or `enabled=false` on a row to prevent
selection, adjustment and confirmation. Set `scrollbar_include=true` or
`scrollbar_include=false` on any row to override the menu's counting
policy. Counting never hides a row or makes it selectable. A track is
shown only when the counted rows cannot fit together in one actual
viewport; their physical spacing matters. With no counted overflow the
menu still scrolls physically in browse mode, but the track is hidden.
Menu headings show the caller-provided title unchanged by default, even
when the content scrolls. Meaningful titles such as `Your party 2/9 - Host`
and `NPCs 6 (need 1 more)` retain their counts. `Tournament rules` stays
unchanged while scrolling. Set `counter=true` in the menu spec, layout or
legacy OptionMenu configuration only when a generated row-position suffix
is specifically needed; the suffix uses the same counted ranks (a visible
range when following the viewport). No digits are removed from authored titles.

### Entirely read-only rules

```lua
MenuAPI.open(player_id, {
    type = "option_menu",
    title = "Rules",
    visible_rows = 4,
    scroll_navigation = "browse",
    scrollbar_rows = "all",
    rows = {
        {id="r1", text="Best of 5", selectable=false},
        {id="r2", text="1000 HP", selectable=false},
        {id="r3", text="2 minute timeout", selectable=false},
        {id="r4", text="NPCs allowed", selectable=false},
        {id="r5", text="Board defaults", selectable=false},
        {id="back", text="Back"},
    },
    close_on_select=true,
})
```

The first page is shown even if Back is the only actionable row.
Up/Down scroll the content until a selectable action comes into view.
A cannot activate the read-only text; B closes the menu. In browse mode
`st.cursor == 0` means no selectable focus, while `st.top_index` still
identifies the first visible row. Callbacks must check for an existing
selection before accessing `st.rows[st.cursor]`.

### Mixed counted and uncounted content

```lua
MenuAPI.open(player_id, {
    type = "option_menu",
    scroll_navigation = "browse",
    scrollbar_rows = "selectable",
    rows = {
        {id="roster", text="Party member", selectable=false},
        {id="note", text="Important rule", selectable=false,
         scrollbar_include=true},
        {id="start", text="Start"},
        {id="back", text="Back", scrollbar_include=false},
    },
})
```

Here the roster is still visible but excluded, the note is read-only
and counted, Start is actionable and counted, and Back is actionable
but excluded. Use `scrollbar_rows="all"` instead if most passive rows
should count and only a few specific rows opt out.

`MenuAPI.scroll_rows(player_id, delta)` moves a browse viewport by
signed physical rows without activating anything. `on_scroll(top_index,
state)` fires when navigation or this method moves the viewport.
`on_move(index,row,state)` still fires for actual selectable focus
changes only. `set_rows(..., true)` preserves both a surviving selection
and the visible top row's ID when reading without focus. Input ownership,
fresh Confirm/Cancel safeguards and sprite cleanup are unchanged.

See [Tournament board](../../net-game-tourney/BOARD_MENU.md) for the
read-only View Rules application and [row helpers](rows/index.md) for
the underlying counting/viewport logic.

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

## Controller-driven numeric entry

For values that need more precision than a Left/Right adjustable field, use [the integer editor](number_editor/index.md). `MenuAPI.select_number(player_id, spec)` returns a promise resolving to the confirmed integer or nil; `MenuAPI.open_number(player_id, spec, on_done)` returns an exact managed menu state and delivers the value after close. Both work as a root or a child and use guarded settings input.

For specialized settings interactions, `on_vertical(row, index, delta, state)` may return true to replace ordinary Up/Down selection (delta -1 is Up, +1 is Down). Returning false or nil retains the normal cursor navigation. `on_horizontal` receives its existing arguments and settings-mode callbacks now receive the same incompatible-axis/confirm guard as native adjustments. `MenuAPI.guard_inputs(player_id, expected_state)` re-arms a currently visible menu after an external data/rules change; pass the exact state to avoid guarding a newer unrelated menu. It does not close, replace or redraw that menu.
