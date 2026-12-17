# 📄 `scripts/animation-engine/animation-engine.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../animation-engine/animation-engine.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 33 | `now()` |
| 37 | `copy_table(src)` |
| 43 | `log(message)` |
| 49 | `generate_animation_id()` |
| 54 | `generate_sequence_id()` |
| 59 | `remove_from_tag_sets(collection, id)` |
| 63 | `owner_tag(owner)` |
| 68 | `add_tag(collection, tag, id)` |
| 74 | `AnimationEngine.get_time()` |
| 78 | `AnimationEngine.interpolate(start, target, t, easing, discrete)` |
| 113 | `normalized_loop(loop_value)` |
| 121 | `AnimationEngine.animate(start_values, target_values, duration, options)` |
| 180 | `complete_animation(id, anim, interrupted)` |
| 189 | `AnimationEngine.update(_dt)` |
| 242 | `AnimationEngine.stop_animation(id)` |
| 250 | `AnimationEngine.stop_animations_by_tag(tag)` |
| 260 | `AnimationEngine.tween(object, target_props, duration, options)` |
| 263 | `read_prop(key)` |
| 269 | `apply_prop(key, value)` |
| 288 | `on_update(values, t, phase)` |
| 292 | `on_complete(_, interrupted)` |
| 298 | `resolve_sequence_value(seq, step_index, value)` |
| 308 | `AnimationEngine.create_sequence(steps, options)` |
| 330 | `AnimationEngine.start_sequence(id)` |
| 342 | `resolve_step_table(seq, step_index, source)` |
| 364 | `AnimationEngine._execute_sequence_step(seq_id)` |
| 385 | `on_complete(values, interrupted)` |
| 396 | `done()` |
| 419 | `AnimationEngine._sequence_step_complete(seq_id)` |
| 441 | `AnimationEngine.update_sequences(_dt)` |
| 456 | `AnimationEngine.stop_sequence(id)` |
| 466 | `AnimationEngine.stop_sequences_by_tag(tag)` |
| 476 | `AnimationEngine.animate_discrete_first(start_values, target_values, duration, options)` |
| 488 | `on_update(values, t, phase)` |
| 504 | `AnimationEngine.set_to(object, values)` |
| 528 | `AnimationEngine.delay(duration, callback)` |
| 537 | `AnimationEngine.cancel_delay(id)` |
| 542 | `AnimationEngine.update_callbacks()` |
| 558 | `AnimationEngine.get_active_count()` |
| 564 | `AnimationEngine.get_sequence_count()` |
| 572 | `AnimationEngine.stop_by_owner(owner)` |
| 595 | `AnimationEngine.clear_all()` |
| 609 | `AnimationEngine.tick(dt)` |
| 619 | `AnimationEngine.set_debug(enabled)` |
| 623 | `AnimationEngine.set_max_tick_dt(seconds)` |
| 628 | `AnimationEngine.set_interpolation_speeds(position, ro, color, scale)` |
| 635 | `AnimationEngine.add_easing_function(name, func)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/animation-engine/animation-enums`, `scripts/animation-engine/math-utils`, `scripts/animation-engine/animation-sequences`

Net event subscriptions: `tick`

Net API references: `on`

> Static source scan: 647 lines, SHA-256 prefix `d841a22db32c3ffa`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
