# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/free_camera_overlay.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Free camera](../free_camera/index.md)

## Directional survey overlay

Uses the existing `/server/assets/net-games/cursors/vibrant_text_cursor.png`
and `text_cursor.animation` assets with states `CURSOR_UP`, `CURSOR_RIGHT`,
`CURSOR_DOWN`, `CURSOR_LEFT`. No additional asset pack is required.

| Direction | Virtual anchor (240×160) | Bob direction |
|---|---|---|
| Up | (120, 11) | Up |
| Right | (236, 80) | Right |
| Down | (120, 149) | Down |
| Left | (11, 80) | Left |

All four sprites have scale 2 and draw at z=245. Idle arrows are stationary
with a multiply tint of 144/255. Active arrows pulse between 200 and 255
with a 1.2-second cosine cycle and bob outward by up to 3 virtual pixels.
The right-facing cursor has a 4-pixel virtual edge inset to account for its sprite origin; at maximum bob its anchor remains at x=239. Diagonal motion activates both component arrows. The old arrow returns
to its idle anchor and shade immediately; a still-active component
continues its phase.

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
erases only these four sprites and, if the current area still belongs to the
same mission, restores the previous gauge and live HP indicators. A
previously hidden gauge is not opened. The scoped native HUD lease is
managed by PlayerControl, not by the overlay.

**Verification:** Mocked render, input, ownership, diagonal and reversal,
timing, failure, transfer and cleanup scenarios are tested. Exact sprite
alignment, tint and native HUD coverage still require a live ONB client
check with the existing cursor asset files.

## Source-declared functions

| Line | Signature |
|---:|---|
| 25 | `sprite_id(direction)` |
| 29 | `Overlay.new(mission,player_id)` |
| 33 | `Overlay:_draw(direction,active,phase)` |
| 49 | `Overlay:open()` |
| 71 | `Overlay:update(dt,direction)` |
| 94 | `Overlay:close()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-custom/nebulous-liberations/liberations/hp_indicators`, `scripts/net-games/ui-safe`

No literal Net event subscriptions detected.

Net API references: `get_player_area`, `is_player`

> Static source scan: 115 lines, SHA-256 prefix `95c396c8f8000461`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
