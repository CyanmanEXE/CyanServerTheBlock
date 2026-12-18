# 📄 `scripts/ezlibs-custom/footbomb/referee_menu.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../ezlibs-custom/footbomb/referee_menu.lua)

Referee menus use `MenuAPI.select` directly. MenuAPI owns focus,
transition settling, release guards, rendering and cleanup. The referee
refuses to stack over an existing menu.

| Function | Promise result |
|---|---|
| `select_mode(player_id)` | 0 NPC, 1 Player, 2 Explanation, 3 Cancel |
| `select_join(player_id)` | 0 Join, 1 Cancel |
| `select_waiting(player_id)` | 0 Cancel Match, 1 Keep Waiting |
| `configure(player_id, initial_rules, is_current)` | Rules table on Start Match; otherwise nil |

Rules include points_to_win (1–999), grace_enabled, powerups_enabled,
small_bomb_points and big_bomb_points (1–99). Defaults are in
[constants](../constants/index.md). The menu shows up to four rows,
scrolls over the seven setup entries, reserves numeric widths and uses
balanced cursor padding. A or Left/Right toggles boolean rows; Left/Right
changes number rows. All referee menus opt into `input_policy="settings"`.
Vertical navigation owns diagonal gestures; the horizontal axis must
return to neutral before another adjustment. Toggle rows accept a
single edge only. Number rows and list navigation accept a deliberate
press followed by a 0.42 s initial repeat delay and 0.16 s intervals.
Menu transitions and focus returns discard held inputs. Confirm/Cancel
require fresh presses with the D-pad released. Confirm/Cancel use explicit
physical press history, so a real release and re-press re-arms without
additional neutral polling ticks. B or forced closure resolves nil; B never cancels a waiting
match. Stale interactions cannot submit rules. The lobby shares the host
rules with the instance in both NPC and human modes.
