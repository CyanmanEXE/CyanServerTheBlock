# 📄 `scripts/ezlibs-scripts/ezcutscenes/step_types.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../ezlibs-scripts/ezcutscenes/step_types.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 28 | `resolve_actor_bot(context, actor_ref)` |
| 52 | `resolve_point(context, target_ref)` |
| 64 | `resolve_target(context, props, step_object)` |
| 89 | `resolve_speaker_mugshot(context, props)` |
| 110 | `StepTypes.wait(context, props)` |
| 120 | `StepTypes.move_actor(context, props, step_object)` |
| 154 | `StepTypes.set_pose(context, props)` |
| 180 | `StepTypes.show_message(context, props)` |
| 197 | `StepTypes.ask_quiz(context, props)` |
| 225 | `StepTypes.prompt_player(context, props)` |
| 248 | `StepTypes.play_sound(context, props)` |
| 257 | `StepTypes.fade_camera(context, props)` |
| 273 | `StepTypes.move_camera(context, props, step_object)` |
| 296 | `StepTypes.emit_event(context, props)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/logger/logger`, `scripts/ezlibs-scripts/eznpcs/eznpcs`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/utils/eztiledutils`

No literal Net event subscriptions detected.

Net API references: `fade_player_camera`, `move_player_camera`, `play_sound_for_player`

> Static source scan: 322 lines, SHA-256 prefix `2690889e2a81a3e3`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
