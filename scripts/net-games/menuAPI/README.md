# MenuAPI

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

Built-in types are `scroll_list`, `info_window`, `compact_menu`, `confirm_prompt`, `profile_list`, `option_menu`, and `settings_menu`. Most visual values can be overridden with `layout = { ... }`; rows may also provide `icon_texture`, `icon_anim`, `icon_state`, `enabled=false`, `right`, and `on_select`.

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

Default art is expected under `/server/assets/ui/menuAPI/`. The scroll-list and profile-list default backdrop uses the new header/body/track atlases described below. Information, compact and confirmation menus use plain header/body 9-slices; the separate profile detail panel uses its own dynamic 9-slices; the cursor and scrollbar thumb still use `cursor.png` and `scroll.png`.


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

## Visual stability and teardown (2026-11-30)

All seven menu types share the same reconciliation pass. The initial menu renders
immediately; `refresh`, `set_rows`, `set_title` and `set_profile` update Lua state
immediately and coalesce rendering on the next active tick. Unchanged glyphs and
sprite slots retain their IDs. Removed rows, icons, profile elements and cursor or
scroll indicators are erased. A child menu hides its parent's visuals and restores
them when focus returns. Callbacks that open another menu cannot accidentally
close that new menu through the previous menu's automatic close behavior.

Input handoff defaults: `MenuAPI.config.input_settle_seconds = 0.20`,
`MenuAPI.config.release_ticks_to_arm = 2`. Confirm/Cancel require a fresh edge;
directional navigation retains the existing repeat behavior after settling.
The guard runs on open and focus return, not on each cursor move or refresh.
Area transfer and disconnect close the stack. Existing public calls and callback
signatures are unchanged. The Gold Prog shop requires no local changes.

Nameplates are owned by `net-games/ui/nameplate-service`, not MenuAPI. Textbox
closure/replacement now notifies this service to retire the associated frame,
glyphs and animations; ordinary dialogue waits for its folding animation before
running the completion callback. Forced teardown removes it immediately.

Offline regressions (from server root, using Lua):

```bash
lua scripts/net-games/menuAPI/tests/test_input_owner.lua
lua scripts/net-games/ui/tests/test_nameplate_lifecycle.lua
lua scripts/ezlibs-custom/nebulous-liberations/liberations/tests/test_ability_shop.lua
```

## Shared MenuAPI V2

The old Liberation `option_menu.lua` is a compatibility alias, not an independent menu implementation. All seven menu types share the same input, stack, stable text/sprite renderer, dynamic layout engine and cleanup. The default atlases are shared under `/server/assets/ui/menuAPI/`; the old Liberation-specific panel assets are no longer referenced by the default layout. `option_menu` and `settings_menu` retain bottom-right positioning, a text cursor, a five-row default limit and a counter when scrolling. They use the standard MenuAPI text palettes. The legacy `theme="liberation"` preset opts for bottom-right positioning, a counter and no track unless explicitly enabled. Explicit fixed-texture overrides retain legacy rendering; dynamic layout features apply only to dynamic panels.

The separate profile detail panel uses dynamic profile-header/body and mugshot-backdrop slices. Yes/No confirmation and information windows retain their specialized non-scrolling behavior; they support dynamic sizing, anchoring and mugshots, but not a vertical selection scrollbar. All five vertically selectable types support the same row icons, values, counters, adjustment arrows and optional scrollbar.

### Module index

| Module | Responsibility |
|---|---|
| `main.lua` | Public API, stack/session ownership, callback scheduling, single input dispatch loop |
| `input.lua` | Fresh-press and release guards, direction/repeat consumption |
| `rows.lua` | Normalization, enabled rows, selection, scrolling, automatic Cancel and editable values |
| `renderer.lua` | Stable glyph and sprite reconciliation; cleanup and retry |
| `themes.lua` | Seven built-in menu behavior/layout presets |
| `layouts/dynamic.lua` | Unified measurement, fitting, anchoring, optional track, stable panel resizing, reserved value columns, counters and mugshot geometry |
| `layouts/sliced.lua`, `layouts/scrollable.lua` | Deprecated internal import aliases; no separate renderers |
| `option_menu.lua` | Legacy zero-based promise facade used by Liberation and FootBomb |

### New menu spec options

| Option | Meaning |
|---|---|
| `type` | Existing types plus `option_menu` / `settings_menu` (numeric IDs 6/7) |
| `visible_rows` | Maximum visible rows; dynamic layout reduces the count to fit the screen |
| `auto_cancel` | Append Cancel if absent, or mark existing Cancel as the cancellation row |
| `hide_on_suspend` | Defaults true; hide visuals when the session loses focus, preserve state and restore on return |
| `silent` | Disable menu navigation/selection/open sounds; compatibility facade uses this to retain old behavior |
| `anchor` | `center`, `bottom_right`, `top_left`, `top_right`, `bottom_left`; default bottom-right for option/settings, otherwise legacy x/y |
| `centered` | Equivalent to center anchor |
| `text_scale` | Common text starting scale for dynamic layouts; shrinks to fit |
| `width_samples` | Array of full label samples to reserve width for changing text |
| `counter` | Defaults true for option/settings; optional on other dynamic lists; show selected/total when overflowing |
| `scrollbar` | Enable/disable the track on vertically selectable dynamic menus; defaults true for scroll/profile, false otherwise |
| `mugshot` | `{texture_path, animation_path, anim_state, width, height, scale}`; dimensions are native pixels |
| `slice_config` | Compatibility table for dynamic options; also `x`, `y` (physical screen pixels), `header_texture`, `header_animation`, `body_texture`, `body_animation`, `title_tint`, `row_tint`, `aligned_values` |
| `on_horizontal` | `function(row,index,delta,state)`; return true to refresh after custom adjustment; index one-based, delta -1/+1 |
| `on_confirm` | `function(row,index,state)`; return true to consume Confirm without submitting |

`MenuAPI.open` returns a state or `nil,error`. `MenuAPI.push` is its alias. `MenuAPI.select(player_id,spec)` returns a Promise resolving to the selected row ID, `true`/`false` for confirmation menus, or `nil` for cancellation/failure/forced closure. A selection uses `close_on_select=true`; adjustable rows do not submit. `info_window` is not an awaitable selection. Existing callbacks and `get_state`, `get_stack`, `set_rows`, `set_title`, `set_profile`, `refresh`, `close`, `close_all`, `handle_cancel`, `get_palette` are retained. `on_close(reason,state)` now executes after PlayerControl has finished closing; externally closed sessions notify on the following tick unless area/disconnect teardown flushes them earlier. This permits immediately opening a follow-up menu from an awaited selection.

```lua
local MenuAPI = require('scripts/net-games/menuAPI/main')
local result = Async.await(MenuAPI.select(player_id, {
    type='settings_menu', title='Settings', anchor='center',
    rows={
        {id='score',text='Winning Score:',value=5,
         adjust={kind='number',min=1,max=999,step=1,wrap=true},
         on_change=function(value,row,state) print(value) end},
        {id='grace',text='Grace:',value=true,adjust={kind='toggle'}},
        {id='mode',text='Mode:',value='Normal',
         adjust={kind='choice',choices={'Easy','Normal','Hard'}}},
        {id='start',text='Start Match'},
    },
}))
```

Number rows use Left/Right; toggles use Left/Right or Confirm; choice rows cycle with Left/Right. `row.on_change(value,row,state)` is optional. All are kept open during editing. `adjust.reserve` can specify an extra width sample. Fixed layouts may use the same input adjustment behavior but do not automatically add aligned arrows. Dynamic backgrounds keep their identifiers when geometry changes. Only changed slices are updated; unchanged geometry is not redrawn. Selection and reserved-value changes do not rebuild backgrounds. Font allocation and draw failures remain observable only through server-side APIs; client-side packet delivery cannot be confirmed by these tests.

### Legacy selection compatibility

```lua
local OptionMenu = require('scripts/net-games/menuAPI/option_menu')
local choice = Async.await(OptionMenu.select(player_id, {'Liberate','Pass Turn'}, 'Liberation'))
```

Legacy options are copied; missing Cancel is appended. Result indices remain zero-based, including Cancel; forced closure returns nil. `config.max_visible`, `centered`, `mugshot`, `width_samples`, `aligned_values` and `on_horizontal(index0,delta,options)` / `on_confirm(index0,options)` remain supported. `stable_text` is obsolete and ignored: stable rendering is always enabled. Legacy simultaneous independent root selection is rejected as before. The original Liberation require path remains valid for other scripts. Existing FootBomb callbacks may update the shared `aligned_values` table in place.

### Cleanup behavior

Menu-created glyphs, slice pieces and UISafe assets use owned identifiers. Failed server-side erasure exceptions are retried for up to three subsequent ticks; replacements use distinct slice and sprite allocation generations. Successful unchanged draws are not retransmitted. The retry changes in UISafe and SlicedSprite are limited to MenuAPI-owned resource IDs; other rendering callers retain their old behavior. Textbox/nameplate cleanup is independent, and the prior nameplate patch is included in this drop-in.


## Dynamic scroll-list backdrop (2026-11-30)

`scroll_list` and the list portion of `profile_list` now use two matching
9-slice panels and a vertical 5-slice scrollbar track. The public `open`, `select`,
`set_rows`, `set_title`, `refresh`, `close` and callback signatures are unchanged.
`option_menu` and `settings_menu` use the same plain dynamic layout as `compact_menu`, with their original positioning and selection defaults.

Install the five PNGs described in `README_MENUAPI_SCROLLBAR.md` beside their
animation files in `assets/ui/menuAPI/`. The package includes animations, not PNGs.
The existing `scroll.png` is the 8x13 native thumb.

| Layout property | Meaning |
| --- | --- |
| `header_texture`, `header_animation` | Header 9-slice atlas and animation |
| `body_texture`, `body_animation` | Body 9-slice atlas and animation |
| `track_texture`, `track_animation` | Vertical 5-slice atlas and animation |
| `slice_scale` | Border scale, default 2; snapped to whole virtual pixels |
| `slice_fit_x`, `slice_fit_y` | Opt in to independent horizontal/vertical border compression for both dynamic panels |
| `header_slice_fit_x`, `header_slice_fit_y` | Override the corresponding fit axis for the header only |
| `body_slice_fit_x`, `body_slice_fit_y` | Override the corresponding fit axis for the body only |
| `slice_fit_padding` | Compact padding per enabled axis, in virtual pixels (default 3; clamped to 1 or the normal border padding, whichever bounds apply) |
| `header_slice_fit_padding`, `body_slice_fit_padding` | Optional per-panel compact padding overrides |
| `visible_rows` | Maximum visible rows, reduced to fit screen/content |
| `x`, `y` | Preferred group position in virtual pixels, clamped to screen; explicit x/y override the corresponding anchor coordinate |
| `anchor`, `centered` | Anchor the whole menu + track + optional mugshot group |
| `scrollbar` | Optional track for vertically selectable types; switches default atlas pair automatically |
| `counter` | Show selected/total when the row count exceeds the visible limit; reserves the widest counter |
| `mugshot` | Optional sprite to the left of the panels, with native width/height and scale |
| `text_cursor` | Use a `>` glyph instead of the sprite cursor |
| `row_scale`, `right_scale`, `title_scale` | Preferred text scales, reduced together when necessary |
| `row_advance` | Minimum row spacing |
| `width_samples` | Additional label strings to reserve width for |
| `right_width_samples` | Additional value strings to reserve width for |
| `title_width_samples` | Additional titles to reserve width for |
| `row_icon_width`, `row_icon_height` | Native icon dimensions (default 16x16); row-level `icon_width`, `icon_height` override |
| `scroll_panels = false` | Opt out and use the original fixed layout |

### Independent axis fitting

The stock dynamic themes opt into **header Y fitting only**, which reduces
the title bar's height without changing text scale, menu width, body padding
or screen anchor. Core `SlicedSprite.draw9` has both fit axes off by default;
existing callers outside MenuAPI retain fixed borders. Horizontal center-edge
and vertical center-edge stretching still fill the panel as before.

Use the same fit properties in a top-level menu spec, `spec.layout`,
legacy `spec.slice_config`, or the last configuration argument to
`OptionMenu.select`. The compatibility table wins over top-level options,
which win over layout values. Per-panel values win over general values,
including explicit `false`. With no explicit fit settings the stock header
Y preference applies; no body or X fitting is enabled. Fixed-background
(texture-only) menus do not use the dynamic 9-slice sizing options.

```lua
-- Stock compact header (both body axes stay fixed).
MenuAPI.open(player_id, {
    type = "compact_menu", title = "Actions", rows = {"Inspect", "Cancel"},
})

-- Choose axes independently, optionally tighten padding.
MenuAPI.open(player_id, {
    type = "scroll_list", title = "Settings", rows = rows,
    slice_config = {
        header_slice_fit_y = true,
        header_slice_fit_x = true,
        body_slice_fit_x = true,
        body_slice_fit_y = false,
        slice_fit_padding = 2.5,
    },
})

-- Return a menu to the original fixed-border layout.
OptionMenu.select(player_id, {"Liberate", "Pass"}, "Panel interaction", {
    slice_fit_x = false, slice_fit_y = false,
})
```

For detail profiles, the same keys may be specified in the `profile` table
or with a `profile_` prefix in layout (e.g. `profile_header_slice_fit_y`).
The inline mugshot's own backdrop remains unchanged. The 5-slice track
retains its fixed end segments, and its center starts at the actual
header/body seam.

For low-level `SlicedSprite.draw9(..., style, options)`, use `fit_x`,
`fit_y` (both false by default) to allow border compression. Optional
`min_inner_width` / `min_inner_height` reserve the center in **physical
pixels** when the corresponding fit axis is enabled. Explicit
`scale_x` / `scale_y` set independent base border scales; omitted values
use the existing `scale`. TextPanel callers can pass these through
`slice_options`. All nine regions remain aligned to shared integer pixel
boundaries. 3-slice and 5-slice behavior is unchanged.

Width measures every row, including offscreen rows, title and optional value
column. Old fixed `right_x`, `scroll_x`, `scroll_top_y`, `scroll_bottom_y`, and
`scroll_h` are calculated automatically for dynamic lists; supplying an explicit
`texture` (top-level or in `layout`) opts into the legacy fixed renderer.
The thumb follows selected row index, using `(cursor - 1) / (#rows - 1)`
within its available center-slice travel. It moves even within a single viewport.
The track is always present; the thumb is hidden only for zero or one row.
Disabled rows occupy their original index positions; navigation skips them.
Physical pixel snapping may cause adjacent options to share a position in dense lists.
Track height = header height + body height.
The track starts flush with the header top and ends flush with the body bottom. The thumb travels only inside slice 3, starting at the header/body seam
and ending above fixed slices 4 and 5, with its entire 8x13 sprite inside
the center vertically.
The channel is 3 native pixels wide, starting 4 pixels from the track left;
the thumb center is at native x=5.5, using snapped physical coordinates.
The thumb retains its normal scale unless a very short center requires a reduction.
Atlas slices 1, 4 and 5 retain their native dimensions at the configured
slice scale. Slice 2 (`EDGE_1`) stretches to header height minus one scaled
slice; slice 3 (`CENTER`) stretches to body height minus two scaled slices.
The existing draw5 weights allocate these heights; the opt-in `stable_weights`
option keeps object IDs and avoids erasing the track during geometry-only changes.
Track Z = panel Z - 1. It extends behind the right edge of the panels by a small
amount. The thumb is drawn above both panels and overhangs the narrow channel. The track uses pixel-snapped shared
boundaries. The independent profile panel uses the same track geometry when enabled.

Identical refreshes/navigation do not resend any backdrop slices. On genuine size
changes existing slice IDs are repositioned/resized. Suspending/closing the menu
removes all 23 track-layout pieces (18 for plain panels) and visible sprites/glyphs; restoring uses fresh generation
IDs. Gold Prog reserves all potential status/price/title strings so purchases
cannot resize the backdrop. Missing assets fail the open cleanly when detectable.

## Plain dynamic panels (menu2 and Liberation replacement)

`info_window`, `compact_menu`, `confirm_prompt`, `option_menu`, and `settings_menu` default to `options-header.png` and `options-body.png` with matching `.animation` files under `assets/ui/menuAPI/`. Both use a 21x21 atlas of 7x7 slices. The two panels share the measured width; no track is created. Confirmation measures every supplied `lines` entry and both Yes/No labels, and places the choices below the message. Its callbacks and boolean result are unchanged. All three share the dynamic layout cache and cleanup. Explicit `texture` or `layout.plain_panels=false` retains the old fixed layout.


## Unified layout example

```lua
local result = Async.await(MenuAPI.select(player_id, {
    type = "compact_menu",
    title = "Match Setup",
    anchor = "center",
    scrollbar = true,
    counter = true,
    visible_rows = 3,
    rows = {
        {id="score",text="Score",value=5,adjust={kind="number",min=1,max=999,wrap=true}},
        {id="grace",text="Grace",value=true,adjust={kind="toggle"}},
        {id="start",text="Start Match"},
    },
}))
```

The same configuration works for `scroll_list`, `profile_list`, `option_menu` and `settings_menu` (profile lists retain a separate profile panel). `scrollbar=false` selects the plain header/body assets even for scroll/profile lists, while preserving keyboard/controller scrolling. Custom header/body atlases can still be specified using `layout.header_texture`, `layout.header_animation`, `layout.body_texture`, `layout.body_animation`. They must use the same 7x7-slice conventions for the measured panel dimensions. Legacy `slice_config.x/y` are physical screen pixels; normal layout coordinates are virtual pixels. Legacy `aligned_values` is still read by reference so FootBomb's callbacks remain valid. Existing `OptionMenu.select` callers retain zero-based results and Cancel behavior.

The shared PNGs must be installed before opening any dynamic menu, including Liberation. The archive supplies the matching animations, not the PNGs.


## Dynamic profile detail panel

`profile_list` (type 5) no longer uses `menu3.png`. Its list and details are
independently measured, with the profile on the right by default. The new
`profile-header.animation`, `profile-body.animation` and
`mugshot-backdrop.animation` select nine tightly packed atlas frames in the
same row-major state order as the existing options assets. Supply the PNGs
under `assets/ui/menuAPI/` (case-sensitive):

| Texture | Atlas | Each slice |
|---|---|---|
| `profile-header.png` | 21x21 | 7x7 |
| `profile-body.png` | 21x21 | 7x7 |
| `mugshot-backdrop.png` | 12x12 | 4x4 |

```lua
local MenuAPI = require('scripts/net-games/menuAPI/main')
-- mug_texture and mug_animation are your existing asset path variables.
MenuAPI.open(player_id, {
    type = 'profile_list',
    title = 'Navi Profiles',
    rows = {{id='megaman', text='MegaMan'}, {id='cancel', text='Cancel'}},
    profile = {
        title = 'MegaMan',
        mug_texture = mug_texture,
        mug_anim = mug_animation,
        mug_state = 'UI',
        mug_width = 40, mug_height = 48, -- native frame dimensions
        mug_scale = 2,
        lines = {'HP: 100', 'Attack: 1', 'Speed: 1', 'Charge: 1', 'Profile description'},
        scrollbar = true,
        visible_lines = 3,
    },
})
```

| Profile field | Behavior |
|---|---|
| `title`, `lines` | Centered header; body lines wrap to fit the space beside the mugshot |
| `mug_texture`, `mug_anim`, `mug_state` | Existing static or animated mugshot configuration |
| `mug_width`, `mug_height` | Optional native pixel dimensions; inferred from first selected animation frame or PNG IHDR when readable, otherwise 32x32 |
| `mug_origin_x`, `mug_origin_y` | Override inferred animation frame origin, in native pixels |
| `mug_scale`, `mug_sx`, `mug_sy` | Physical sprite scale (legacy default 1); explicit axis scales take precedence |
| `mug_padding` | Minimum backdrop padding in virtual pixels; never less than its scaled border plus one pixel |
| `mug_backdrop_scale` | 4px slice scale (default 2) |
| `slice_scale` | Profile 7px panel/track scale (default 2) |
| `font`, `text_scale`, `text_advance`, `tint`, `line_tints` | Body text style; wrapped segments inherit their source line tint |
| `title_font`, `title_scale`, `title_tint` | Title style |
| `scrollbar` | Optional independent track; defaults false. Thumb visible when profile text overflows |
| `visible_lines` | Maximum visible wrapped lines, additionally limited by available screen height |
| `max_width`, `max_body_height` | Optional maximum virtual dimensions; screen bounds still apply |
| `scroll_scale` | Preferred profile thumb scale, reduced only as required to fit its channel |

The body grows to contain the scaled mugshot backdrop and visible text, whichever
requires more height. The mugshot is centered within its backdrop; the text is
placed to the right (or uses the full body width if there is no mugshot). The
layout borrows width from the left list if needed for a larger mugshot; it can
reduce mugshot scale proportionally if the configured bounds/screen still cannot
fit it. For a fixed right-column position use `layout.profile_auto_position=false`.
`layout.profile_x` and `layout.profile_y` remain preferred virtual coordinates.
Legacy fixed `profile_texture`/`profile_anim`/`profile_state`, and absolute
mugshot/text offsets are no longer used by the measured detail panel. Custom
profile atlas paths can be supplied using `layout.profile_header_texture`,
`layout.profile_header_animation`, `layout.profile_body_texture`,
`layout.profile_body_animation`, `layout.mugshot_backdrop_texture` and
`layout.mugshot_backdrop_animation`. Use the same slice sizes. Explicit legacy
fixed main-list layouts must reserve space for the right-hand profile themselves.
For animations with varying frame dimensions or origins, provide explicit stable
frame dimensions/origins; exact per-frame visual centering is not guaranteed.

Up/Down changes the main list selection. Left/Right scrolls profile text one
wrapped line at a time, clamped at the ends, even if the visual scrollbar is
hidden. Existing horizontal callbacks and adjustable rows keep priority. An
explicit `MenuAPI.scroll_profile(player_id, delta)` can move the profile viewport
independently and returns true if its position changed. `MenuAPI.set_profile`
and changing selected rows reset the detail scroll position to the top. The
profile track uses the shared full-height 5-slice renderer; its thumb represents
profile viewport offset rather than the main list selection index. Refresh,
resize, suspension, close, transfer and disconnect use the existing resource
lifecycle. Profile panel IDs are stable during ordinary resizing/scrolling;
changing the enabled track or atlas set rebuilds that panel group.

## Single-panel profile list (inline mode)

Use `profile_layout = "inline"` with `type = "profile_list"` to place the selectable rows beside the mugshot inside a single profile header/body. The default (omitting `profile_layout`) retains the separate detail panel.

```lua
local choice = Async.await(MenuAPI.select(player_id, {
    type = "profile_list",
    profile_layout = "inline",
    title = "Liberations",
    anchor = "center",
    scrollbar = true,
    visible_rows = 5,
    auto_cancel = true,
    rows = {{id="mission", text="Choose Mission"}},
    profile = {
        mug_texture = "/server/assets/ezlibs-assets/eznpcs/mug/prog-gold.png",
        mug_anim = "/server/assets/ezlibs-assets/eznpcs/mug/prog-gold.animation",
        mug_state = "IDLE", mug_width = 40, mug_height = 48, mug_scale = 1.5,
    },
}))
```

The main list uses `profile-header`/`profile-body` with an optional shared track, thumb and 4px mugshot backdrop. `profile.lines` and the profile-detail title are not displayed in this mode; `title` and `rows` define the single panel. `set_profile` updates the mugshot and its sizing; `scroll_profile` returns false because there is no independent detail viewport. `scrollbar=false` hides the track while retaining row navigation. Explicit fixed background overrides are not supported in inline mode. All row labels, icons, values, cursor and adjustment arrows are positioned to the right of the portrait. If needed, the mugshot and text scale down together to fit available screen space.
