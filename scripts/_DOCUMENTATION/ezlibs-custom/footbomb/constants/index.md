# 📄 `scripts/ezlibs-custom/footbomb/constants.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../ezlibs-custom/footbomb/constants.lua)

The configuration module is data-only and grouped by system.

| Setting | Default | Use |
|---|---:|---|
| DEFAULTS.POINTS_TO_WIN | 10 | Default win target (may be overridden by Tiled) |
| DEFAULTS.GRACE_ENABLED | true | Final-chance rule |
| DEFAULTS.POWERUPS_ENABLED | true | Three-choice per-role round menus |
| DEFAULTS.SMALL_BOMB_POINTS | 1 | Small-bomb round value |
| DEFAULTS.BIG_BOMB_POINTS | 3 | Big-bomb round value |
| GAMEPLAY.MAX_BOMB_POINTS | 99 | Setup value clamp |
| GAMEPLAY.POWER_KICK_FLIGHT_SECONDS | 0.18 | Fast uncaught Power Kick flight |
| UI.ROLE_TEXT_SCALE | 2 | Thick role text |
| UI.ROLE_ICON_SCALE | 2 | Native role-icon scale |
| UI.ROLE_PANEL_PADDING | horizontal=6, vertical=8 | Outer physical-pixel padding |
| UI.ROLE_PANEL_CHILD_PADDING | 2 | Physical-pixel padding per child per side |
| UI.ROLE_ICON_GAP | 8 | Minimum physical-pixel gap |
| UI.ROLE_PANEL_Y | 268 | Preferred physical-pixel top; clamped to fit |
| UI.ROLE_PANEL_SLICE_SCALE | 2 | Role backdrop slice scale |

The full source contains asset paths, selector labels, scoreboard dimensions,
input settle/release settings, animation and diagnostics clocks. See
[Result timing](../TIMING.md) and [Role layout](../role_panel_layout/index.md).
