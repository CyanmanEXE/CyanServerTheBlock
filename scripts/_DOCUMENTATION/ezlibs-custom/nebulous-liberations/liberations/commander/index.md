# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/commander.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Versus guide](../../VERSUS_LIBERATIONS.md)

PlayerControl root and MenuAPI child menus; piece list, legal movement, targeting and cleanup. Selecting Move suspends the visual menu while the existing root polls guarded world-selection input; yellow tiles show legal destinations and the red tile/arrow mark the candidate. A opens Move/Change/Back. Change returns to world selection; B or Back returns to the roster.

## API

`prepare(m)`, `run(m)`, `tick(m, dt)`, `clear(m)`, `stop(m)`, `controlled(m,e)`. Used only by the versus mission lifecycle. The root captures the boss across both teams’ turns; no new Net listener. The mission tick resolves the world selector and handles timeout/ownership loss. The selector revalidates routes before execution; warp uses one transition, smooth follows the BFS steps.
