# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/free_camera_overlay.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Free camera](../free_camera/index.md)

## Directional survey overlay

Uses the separate `/server/assets/net-games/cursors/bright_grayscale_text_cursor.png`
and `bright_grayscale_text_cursor.animation` assets with states `CURSOR_UP`,
`CURSOR_RIGHT`, `CURSOR_DOWN`, `CURSOR_LEFT`. Install both assets alongside
the updated Lua module. The animation is a byte-identical copy of the
original, preserving every frame rectangle, duration, origin, and state.
The 45×13 atlas preserves all 337 transparent pixels, 104 opaque black
outline pixels, and the exact geometry of all four sprites.

| Source grayscale (R=G=B) | Bright atlas grayscale | Role |
|---:|---:|---|
| 33 | `sprite_id(direction)` |
| 37 | `Overlay.new(mission,player_id)` |
| 41 | `Overlay:_draw(direction,active,phase)` |
| 59 | `Overlay:open()` |
| 82 | `Overlay:set_tracking(tracking)` |
| 93 | `Overlay:update(dt,direction)` |
| 118 | `Overlay:close()` |

The original shared `vibrant_text_cursor.png` and `text_cursor.animation`
remain unchanged for FootBomb, Endless Runner, and other consumers.

### Tip-based edge alignment

The animation frames have different origins. The overlay compensates for
each origin using the outer edge of the visible black tip, rather than
positioning the frame origin at the screen edge. All offsets are in the
240×160 virtual coordinate system. The half-pixel perpendicular offset
centers the two-display-pixel-wide tip on the exact screen axis.

| Direction | Visible tip offset from origin | Rest anchor | Peak anchor | Peak visible tip |
|---|---|---|---|---|
| Up | (+0.5, −7) | (119.5, 10) | (119.5, 7) | (120, 0) |
| Right | (0, +0.5) | (237, 79.5) | (240, 79.5) | (240, 80) |
| Down | (+0.5, +8) | (119.5, 149) | (119.5, 152) | (120, 160) |
| Left | (−9, +0.5) | (12, 79.5) | (9, 79.5) | (0, 80) |

At rest, every visible tip is exactly 3 virtual pixels (6 pixels at the
480×320 display resolution) from its corresponding edge. At the outward
apex, the tip touches that edge without crossing it. The right and bottom
edge coordinates refer to pixel boundaries, so the rightmost/bottommost
opaque pixel is still inside the screen. The vertical tips share x=120,
and the horizontal tips share y=80 throughout the entire pulse.

All four sprites have scale 2 and draw at z=245. The overlay uses
`color_mode=0`, the original cursor multiplier setting, with a brighter
grayscale source. Both alpha aliases (`a` and `opacity`) remain 255.
Multiplicative tinting is intended to preserve the black outline and
grayscale bevel while producing a saturated gold fill.

| Cursor state | A | R | G | B |
|---|---:|---:|---:|---:|
| Idle — muted gold | 255 | 235 | 185 | 35 |
| Active — gold trough | 255 | 250 | 210 | 45 |
| Active — bright yellow-gold peak | 255 | 255 | 245 | 140 |

Active arrows interpolate the three RGB channels using a shared 1.2-second
cosine cycle, in five-unit increments. An active arrow stays brighter
than the idle color even at its trough. The same pulse retains the
outward bob of up to 3 virtual pixels; idle arrows remain stationary.
The tip-based placement keeps every arrow on its own center axis with
identical travel distance. Diagonal motion activates both component arrows.
The old arrow returns
to its idle anchor and shade immediately; a still-active component
continues its phase.

The [lower-left hint](../free_camera_hint/index.md) shares the
[gold palette](../free_camera_palette/index.md). `set_tracking(true)`
erases the arrows and switches to B/return, while `set_tracking(false)`
restores the four idle arrows and the two-line B/exit and L/target
prompt without releasing the HUD.

The camera's existing tick passes the actual movement direction to
`update(dt, direction)`; no input repeats, separate tick listener, or
movement commands are introduced by this module. The pulse redraw cadence
is at most 15 Hz (direction changes bypass it). UISafe retains separate
stable physical sprite allocations and skips identical draws. Inactive
arrows emit no ongoing updates.

## Lifecycle

`Overlay.new(mission, player_id)` creates an unrendered instance.
`overlay:open()` draws the idle arrows, hides the existing visible gauge,
and acquires the per-viewer HP suppression release callback. The
[free camera policy](../free_camera/index.md) binds `overlay:close()`
to the camera session and owns rollback if initialization fails. Closing
erases these four sprites and the exit/return hint and, if the current area still belongs to the
same mission, restores the previous gauge and live HP indicators. A
previously hidden gauge is not opened. The scoped native HUD lease is
managed by PlayerControl, not by the overlay.

**Verification:** Mocked render, input, ownership, diagonal and reversal,
timing, failure, transfer and cleanup scenarios are tested, including
allocation of the new atlas/animation, exact RGB pulse endpoints, identical
physical tip inset and center-axis coordinates at rest and peak, and the
complete intermediate bob curve for all four directions. A recording of the
previous version confirmed different left/right/down insets; its up arrow
was obscured by the recording watermark. The corrected coordinates were
checked against the atlas pixel geometry, but require an ONB client check.
The new atlas was checked pixel-for-pixel against the source for matching
alpha, dimensions, grayscale mapping, and black outlines, and its
animation is byte-identical. The multiplier preview is an offline
simulation, not an ONB client screenshot; final color blending and HUD
coverage require a live client check.

`set_can_track(available)` controls the contextual manual-survey hint.
When false, only the exit prompt is drawn; while a tracking menu is active
the return prompt remains visible. The roster controller owns eligibility.

## Source-declared functions

| Line | Signature |
|---:|---|
| 33 | `sprite_id(direction)` |
| 37 | `Overlay.new(mission,player_id)` |
| 41 | `Overlay:_draw(direction,active,phase)` |
| 59 | `Overlay:open()` |
| 82 | `Overlay:set_tracking(tracking)` |
| 93 | `Overlay:set_can_track(available)` |
| 102 | `Overlay:update(dt,direction)` |
| 127 | `Overlay:close()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/net-games/ui-safe`, `scripts/ezlibs-custom/nebulous-liberations/liberations/free_camera_palette`, `scripts/ezlibs-custom/nebulous-liberations/liberations/free_camera_hint`, `scripts/ezlibs-custom/nebulous-liberations/liberations/hp_indicators`

No literal Net event subscriptions detected.

Net API references: `get_player_area`, `is_player`

> Static source scan: 149 lines, SHA-256 prefix `c6e21b90330bb7f7`. Named declarations include internal helpers; they are not necessarily public exports.
