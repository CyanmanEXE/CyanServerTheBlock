# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/commander.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Versus guide](../../VERSUS_LIBERATIONS.md)

PlayerControl root and MenuAPI child menus; piece list, legal movement, targeting and cleanup. Selecting Move suspends the visual menu while the existing root polls guarded world-selection input; yellow tiles show legal destinations and the red tile/arrow mark the candidate. A opens Move/Change/Back. Change returns to world selection; B or Back returns to the roster.

## API

`prepare(m)`, `run(m)`, `tick(m, dt)`, `clear(m)`, `close_free_camera(m)`, `stop(m)`, `controlled(m,e)`. Used only by the versus mission lifecycle. The root captures the boss across both teams’ turns; no new Net listener. The mission tick resolves the world selector and handles timeout/ownership loss. The selector revalidates routes before execution; warp uses one transition, smooth follows the BFS steps.


## Free camera

The roster's Free Camera row starts at the boss. A piece action menu's row starts at that piece, including pieces marked Done. During the liberator phase the captured boss uses virtual ShoulderL to enter a spectator view. The [common mission survey](../free_camera/index.md) hides native and mission HUDs and displays the four-arrow directional overlay. The shared PlayerInterface free camera borrows the commander root's input and camera leases with an explicit tile-center start position; B/L releases only that child. The commander recenters and resumes the original menu after the exit guard. The existing 90-second decision clock continues. `close_free_camera(m)` closes only the mission's own survey child; use it before native PvP or an enemy-phase transition. `stop(m)` also closes it during abort/disposal. No additional input or Net listeners are installed.
