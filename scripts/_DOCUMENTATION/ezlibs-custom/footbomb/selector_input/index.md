# 📄 `scripts/ezlibs-custom/footbomb/selector_input.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../ezlibs-custom/footbomb/selector_input.lua)

| Call | Purpose |
|---|---|
| `bind(rep)` | Select polling and start a pending phase when match focus returns. |
| `activate(rep, phase)` | Start a guarded selector: bomb, navi or direction. |
| `poll(rep, delta_time)` | Returns phase, action, value for one accepted command, or nil. Skin navigation returns ±1, direction navigation returns Left/Up/Right. Fresh B on Navi returns navi, back. Navigation has priority over simultaneous A/B. |
| `deactivate(rep)` | Stop polling, discard edges and close only the exact owned child if alive. |
| `confirm(player_id, rep, title)` | Open guarded child Yes/No menu. Resolves yes, no or nil. |
| `choose_powerup(player_id, rep, role, rows)` | Open a guarded centered child for three offered ability rows. Resolves one row ID or nil on forced closure. B keeps the choice open. |

Both child menu helpers refuse to open over an unrelated menu. The
parent match retains its PlayerControl ownership; closing the child does
not release the match's native capture. Closing or transferring the
match resolves pending child choices and cleans up the menu.

The [MenuAPI selector](../../../net-games/menuAPI/selector/index.md) handles motion and button guards. The FootBomb adapter maps Cancel to Back only in the Navi phase. If a child has focus when a phase starts, only the latest pending phase starts on resume.
Focus return snapshots inherited button history immediately. Direction
navigation discards incompatible inputs, but a subsequent explicit A/B
press needs no additional neutral polling ticks. While settling, a
genuine same-button release and re-press may be accepted without waiting
for the transition timer, provided no directional button is held.
