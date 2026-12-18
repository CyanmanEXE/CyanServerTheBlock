# 📄 `scripts/ezlibs-custom/footbomb/result_timeline.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../ezlibs-custom/footbomb/result_timeline.lua)

Pure motion math used by FootBomb to schedule client-side actor tracks.

| API | Result |
|---|---|
| `state_timing(state)` | Total duration, movement duration and final frame boundary. |
| `shared_response_duration(options)` | Common completion duration. |
| `projected_distance(a,b,tile_width,tile_height)` | Isometric projected distance. |
| `travel_duration(a,b,speed,tile_width,tile_height,minimum)` | Natural flight duration and distance. |
| `catch_contact_elapsed(jump_movement_duration,ratio)` | Clamped contact time and ratio. |
| `plan_response(options)` | Effective destination, duration, delays, contact and completion timings. |
| `sample_times(first,last,step)` | Uniform sampled times including both endpoints. |

`plan_response` optionally accepts fast_goal_duration, used only for
an uncaught Power Kick. Its flight may bypass the normal contact clock,
but the response still waits for the full defender animation.
Matching and center catches ignore the fast-goal override. All other
shots keep the ordinary shared clock. See [timing](../TIMING.md).
