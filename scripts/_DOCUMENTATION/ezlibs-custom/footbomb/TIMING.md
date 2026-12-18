# ⚽ FootBomb result timing and motion

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](index.md)

Round setup waits for the black camera fade, applies role positions and
poses, and spawns the selected bomb animation without visible warp-in.
After the animation settle, the camera fades in. Power-up choices occur
during the opaque transition before new round actors are prepared.

## Result planning

`ResultTimeline.plan_response` computes all motion tracks before
dispatch. Normal misses and catches use the same base flight window
(0.30 seconds), extended when required by the defender's authored
jump contact time. The match uses the actual effective kick/guard lanes
returned by [Powerups.resolve](powerups/index.md). A Wide Guard catch
aligns the defender with the real shot lane; an uncaught Power Kick has
a deliberately shorter 0.18-second flight and does not wait for catch
contact. This is the only power-dependent timing exception.
Power Guard catches preserve the ordinary timing.

The defender's jump movement uses the authored jump state and contact
70% through its movement interval, distinct from the final landing
hold. The Ball attachment point and its movement track are sampled
against the same timeline. The response barrier waits for both actors
and the authored completion before scoring, explosion/hold and fade.

Projected travel calculations use the isometric geometry (half-tile-width
units). All translational tracks use client-interpolated
`Net.animate_bot_properties`, not server-tick position polling.

| Configuration | Default |
|---|---:|
| ROUND_BLACK_SETTLE_SECONDS | 1.05 |
| ROUND_POSE_SETTLE_SECONDS / ROUND_REVEAL_SETTLE_SECONDS | 0.35 / 0.35 |
| RESULT_KICKER_WALK_UR_SPEED / RESULT_KICKER_WALK_U_SPEED | 3 / 3 |
| RESULT_BOMB_MOVE_SPEED | 9 |
| RESULT_FLIGHT_SECONDS | 0.30 |
| POWER_KICK_FLIGHT_SECONDS | 0.18 |
| RESULT_RESPONSE_SECONDS | 0.48 |
| RESULT_CATCH_JUMP_CONTACT_RATIO | 0.70 |
| RESULT_DEFENDER_JUMP_SPEED | 5 |
| RESULT_JUMP_SAMPLE_SECONDS / RESULT_ATTACHMENT_SAMPLE_SECONDS | 0.025 / 0.025 |
| RESULT_END_POSE_REASSERT_SECONDS | 0.08 |
| RESULT_EFFECT_HOLD_SECONDS | 0.30 |
| RESULT_BALL_Z_LIFT | 4 |

See [result_timeline API](result_timeline/index.md). Look for
`TIMING_PLAN:`, `POWERUP_FLOW:`, `ROUND_SETUP:`, and `SCORE_FLOW:` in
FootBomb logs. Offline regressions verify all nine direction pairs and
the intentional fast-goal exception. Actual visual timing and artwork
require live OpenNetBattle client testing.
