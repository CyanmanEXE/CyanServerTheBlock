# `referee_menu.lua`

[Documentation home](../../../index.md) · [Parent folder](../index.md) · [Source](../../../../ezlibs-custom/footbomb/referee_menu.lua)

All four referee menus use `scripts/net-games/menuAPI/main` directly through `MenuAPI.select`. MenuAPI owns input focus, transition settling, release guards, rendering and cleanup. The referee refuses to stack over an existing menu.

| Function | Result |
|---|---|
| `select_mode(player_id)` | 0 NPC, 1 Player, 2 Explanation, 3 Cancel |
| `select_join(player_id)` | 0 Join, 1 Cancel |
| `select_waiting(player_id)` | 0 Cancel Match, 1 Keep Waiting |
| `configure(player_id, initial_rules, is_current)` | Rules table on Start Match, otherwise nil |

B or forced closure resolves nil; B never cancels a waiting match. Setup uses native number and toggle rows with fixed width reserves. Score wraps 1–999; Grace toggles with A or Left/Right. Stale interactions cannot submit rules. Explanation textboxes remain native and are awaited before reopening the referee menu.
