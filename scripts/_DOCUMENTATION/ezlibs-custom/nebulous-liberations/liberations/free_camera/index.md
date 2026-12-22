# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/free_camera.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/liberations/free_camera.lua)

Active liberators open free camera with tile button 1. Completed liberators may survey with a fresh virtual ShoulderL press while another active teammate has not completed their turn. Their existing `liberation:turn` capture remains held; the camera takes an independent capture. Cancel or L exits only the camera. Battle, widget, unrelated capture/owner, shared cinematics, and the enemy phase block activation. The human boss instead uses the [commander root](../commander/index.md) for free camera during both sides' turns.

- `arm_waiting(player_id)` drops stale L and requires release at the completed-turn handoff.
- `poll_waiting(mission, session, player_id)` is called by the mission tick after checking readiness; it consumes only an unowned fresh ShoulderL press.
- `handle(mission, session, player_id, button)` handles the normal tile L entry and consumes waiting L tile packets without bypassing the virtual-input guard.
- `suspend(mission)` closes surveys during a shared cinematic and returns an idempotent release callback. Nested suspensions remain blocking until all finish.
- `close_all(mission)` closes surveys before enemy-phase or disposal transitions; `finish(mission)` additionally prevents new surveys for a terminal mission outcome.

## Survey UI

Both normal liberators (including those waiting for teammates) and the
human commander call `activate_survey(mission, player_id, options?)`.
The optional `parent` and `start_position` are forwarded to PlayerInterface.
The camera's own session acquires the engine HUD suppression lease, opens
[the four-arrow overlay](../free_camera_overlay/index.md), and borrows the
mission's HUD visibility until that specific session closes.

Only the surveying player loses the order-point gauge and private OW
HP/damage indicators. The mission continues updating order points and
health, and other players' HUDs are unaffected. On B/L, automatic close,
parent closure, or failed overlay initialization, the owned resources
are restored/released. A player leaving the mission does not redraw its
gauge or digits in the destination area. Generic overworld free camera
and ordinary mission menus do not acquire this overlay.

## Source-declared functions

| Line | Signature |
|---:|---|
| 7 | `M.close(player_id)` |
| 13 | `M.close_all(mission)` |
| 19 | `M.suspend(mission)` |
| 30 | `M.finish(mission)` |
| 35 | `waiting_for_teammate(mission, session)` |
| 45 | `M.activate_survey(mission, player_id, options)` |
| 69 | `activate(mission, session, player_id)` |
| 106 | `M.arm_waiting(player_id)` |
| 114 | `M.poll_waiting(mission, session, player_id)` |
| 122 | `M.handle(mission, session, player_id, button)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-custom/nebulous-liberations/liberations/free_camera_overlay`, `scripts/logger/logger`, `scripts/player-interface/main`

No literal Net event subscriptions detected.

Net API references: `is_player_battling`, `is_player_in_widget`, `is_player_input_locked`

> Static source scan: 130 lines, SHA-256 prefix `0aed613f8251a5a3`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
