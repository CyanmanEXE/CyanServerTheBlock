# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/free_camera.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/liberations/free_camera.lua)

Active liberators open free camera with tile button 1. Completed liberators may survey with a fresh virtual ShoulderL press while another active teammate has not completed their turn. Their existing `liberation:turn` capture remains held; the camera takes an independent capture. B/Cancel exits the camera; L opens the live tracking menu. Battle, widget, unrelated capture/owner, shared cinematics, and the enemy phase block activation. The human boss instead uses the [commander root](../commander/index.md) for free camera during both sides' turns.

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
health, and other players' HUDs are unaffected. On B/Cancel, automatic close,
parent closure, or failed overlay initialization, the owned resources
are restored/released. A player leaving the mission does not redraw its
gauge or digits in the destination area. Generic overworld free camera
and ordinary mission menus do not acquire this overlay.

## Controls and live tracking

| Context | Lower-left prompt | L | B |
|---|---|---|---|
| Eligible liberator / idle commander | Press L To Activate Free-Cam | Enter survey | Normal input |
| Survey with eligible targets | Press B To Exit Free-Cam; Press L To Target Entity | Open Track target | Exit survey |
| Survey with no targets | Press B To Exit Free-Cam | No action | Exit survey |
| Tracking menu | Press B To Return To Free-Cam | No action | Return to manual survey |

`can_activate(mission, session, player_id)` is the shared shortcut and hint eligibility predicate, including the exit guard. `update_hint(mission, player_id, available, dt)` displays the eligibility prompt; `remove_hint(mission, player_id)` removes it.

The [hint](../free_camera_hint/index.md) uses the same gold palette as
the arrows. The [tracking roster](../free_camera_tracking/index.md) is
a compact MenuAPI child with four visible rows. Liberators see only other
liberators. Boss players see liberators, other bosses, and their linked
Dark Hole and Dark Hole Buffed Virus bots. The viewer’s nickname is the first selectable row when the roster is available. Highlighting that nickname or Cancel centers the coordinate preview on the viewer. Highlighting an external actor follows that actor using short, non-overlapping coordinate slides; no native actor target is installed while surveying, because a stale target can pull manual movement back on affected ONB clients. B in the tracking menu freezes the highlighted target’s latest valid location and returns to manual movement from that location; A on Cancel returns to manual movement at the viewer. A on another target keeps the list open. The handoff does not issue a native unlock or self-tracking request on the coordinate-only path. The tracking prompt is hidden when no eligible external actor exists; if the last external target disappears, the menu closes and manual free-cam begins at the last valid tracked position. A fresh B from manual free-cam exits and restores native tracking of the viewing player. Directional arrows hide while tracking and return
to their aligned resting positions upon closing the menu.

The camera retains its exclusive lease and capture while the tracking
child owns logical input. `on_shoulder_l` is an opt-in PlayerInterface
entry point; other activities retain normal L/B exit behavior.
A shared cinematic, enemy phase, incoming managed camera, newly acquired
unrelated input capture, native battle/widget, transfer, disconnect or
mission finish closes the owned survey resources. Returning from the
tracking child uses PlayerControl's release guard. Arbitrary raw camera
commands outside the managed lifecycle must explicitly suspend or close
the survey before taking control.

## Source-declared functions

| Line | Signature |
|---:|---|
| 6 | `M.update_hint(mission,pid,available,dt)` |
| 14 | `M.remove_hint(mission,pid)` |
| 20 | `M.close(player_id,mission,keep_camera_position)` |
| 29 | `M.close_all(mission)` |
| 36 | `M.suspend(mission)` |
| 47 | `M.finish(mission)` |
| 52 | `waiting_for_teammate(mission, session)` |
| 62 | `M.activate_survey(mission, player_id, options)` |
| 119 | `M.can_activate(mission, session, player_id)` |
| 142 | `activate(mission, session, player_id)` |
| 153 | `M.arm_waiting(player_id)` |
| 161 | `M.poll_waiting(mission, session, player_id)` |
| 169 | `M.handle(mission, session, player_id, button)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/player-interface/main`, `scripts/ezlibs-custom/nebulous-liberations/liberations/free_camera_hint`, `scripts/ezlibs-custom/nebulous-liberations/liberations/free_camera_overlay`, `scripts/ezlibs-custom/nebulous-liberations/liberations/free_camera_tracking`, `scripts/logger/logger`

No literal Net event subscriptions detected.

Net API references: `get_player_area`, `is_player`, `is_player_battling`, `is_player_in_widget`, `is_player_input_locked`

> Static source scan: 177 lines, SHA-256 prefix `28435b12051196ab`. Named declarations include internal helpers; they are not necessarily public exports.
