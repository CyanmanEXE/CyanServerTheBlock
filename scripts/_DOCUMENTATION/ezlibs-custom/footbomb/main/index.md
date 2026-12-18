# 📄 `scripts/ezlibs-custom/footbomb/main.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../ezlibs-custom/footbomb/main.lua)

FootBomb's match controller coordinates activity lobbies, instance
creation, actor setup, PlayerControl sessions, guarded UI, power-ups,
round results and teardown.

## Lifecycle

1. The source referee opens the managed setup menu. The host's rules
   are carried through ActivityAPI's lobby settings to the private instance.
2. Match preparation validates the Tiled spawn points, Navi animation
   states and the three bomb animation states before transferring players.
3. Players choose skins; once all confirm, roles are assigned.
4. During fade-out, round choices reset. If enabled, the controller opens
   three-choice menus for all humans before awaiting the shared barrier.
   Actual NPC slots choose independently from their own role-specific
   offers before the barrier awaits humans. A disconnected human is not
   treated as an NPC. The native promise subscription uses dot syntax.
5. The controller positions the actors and spawns Small-Bomb or Big-Bomb
   using the kicker's selected texture/animation, then settles role poses
   before reveal. Directions use the guarded custom selector.
6. The resolver determines the actual shot lane, defender response,
   winning role, and configured score value. Result motion preserves
   authored catch alignment. The score is committed once after response
   completion and displayed after fade.
7. Grace and win threshold are evaluated against cumulative scores.
   Otherwise roles swap and the next round starts with fresh power-ups.
8. Transfer, disconnect or match completion closes owned UI/controls and
   eventually removes the match instance and actors. A closed or stale
   power-up selection aborts the round instead of starting it with
   incomplete choices.

## Public entry points

| Function | Purpose |
|---|---|
| `get_area_role(area_id)` | Source/template/instance role lookup. |
| `get_area_diagnostic(area_id)` | Area observer diagnostics. |
| `handle_player_join(player_id)` | Initial area observation and assets. |
| `handle_actor_interaction(player_id, actor_id, button)` | Referee interaction dispatcher. |
| `handle_player_transfer(player_id)` | Transfer and match representation cleanup. |
| `handle_player_disconnect(player_id)` | Match representation and instance departure cleanup. |

The module owns its existing tick listener and uses the shared ActivityAPI,
PlayerControl, MenuAPI, Displayer, Boom, WorldAttachment and logger.
Power-up logic and fixed role-panel geometry are kept in separate
[powerups](../powerups/index.md) and [role_panel_layout](../role_panel_layout/index.md)
modules. Referee menus use the opt-in settings policy in the shared
MenuAPI and InputController. NPC selections are recorded in the
POWERUP_FLOW log with the match instance, round, role and ability.
