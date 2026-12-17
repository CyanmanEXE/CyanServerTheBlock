# 📄 `scripts/animation-engine/animation-sequences.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../animation-engine/animation-sequences.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 148 | `on_update(values, t, phase)` |
| 212 | `on_update(values, t, phase)` |
| 279 | `on_update(values, t, phase)` |
| 311 | `AnimationSequences.attack(object, recoil_offset, lunge_offset, options)` |
| 332 | `on_update(values, t, phase)` |
| 377 | `AnimationSequences.slideIn(object, start_x, start_y, end_x, end_y, options)` |
| 394 | `on_update(values)` |
| 411 | `AnimationSequences.bob(object, options)` |
| 437 | `on_update(values)` |
| 449 | `AnimationSequences.pulse(object, options)` |
| 482 | `on_update(values)` |
| 495 | `AnimationSequences.color_pulse(object, start_color, target_color, options)` |
| 529 | `on_update(values)` |
| 557 | `AnimationSequences.color_pulse_from_current(object, target_color, options)` |
| 572 | `AnimationSequences.shake(object, options)` |
| 593 | `on_update(values, t, phase)` |
| 628 | `AnimationSequences.fade(object, target_alpha, options)` |
| 646 | `on_update(values)` |
| 665 | `AnimationSequences.tint(object, target_r, target_g, target_b, options)` |
| 682 | `on_update(values)` |
| 715 | `on_update(values, t, phase)` |
| 749 | `on_update(values, t, phase)` |
| 765 | `on_update(values, t, phase)` |
| 781 | `AnimationSequences.menuCursor(object, options)` |
| 811 | `AnimationSequences.highlightCard(object, options)` |
| 829 | `on_update(values)` |
| 841 | `AnimationSequences.tween(object, target_props, duration, options)` |
| 850 | `AnimationSequences.move_to(object, target_x, target_y, duration, options)` |
| 858 | `AnimationSequences.scale_to(object, target_scale, duration, options)` |
| 866 | `AnimationSequences.rotate_to(object, target_angle, duration, options)` |
| 874 | `AnimationSequences.fade_to(object, target_alpha, duration, options)` |
| 882 | `AnimationSequences.tint_to(object, target_r, target_g, target_b, duration, options)` |
| 890 | `AnimationSequences.color_pulse_to(object, target_r, target_g, target_b, target_a, duration, easing, on_complete, loop, ping_pong, easing_back, discrete, tag)` |
| 921 | `AnimationSequences.move_to_discrete_first(object, target_x, target_y, duration, options)` |
| 934 | `on_update(values)` |
| 957 | `AnimationSequences.series(objects, animator, options)` |
| 1002 | `run(done)` |
| 1004 | `safe_done()` |
| 1028 | `anim_opts.on_complete(...)` |
| 1076 | `AnimationSequences.marquee(object, distance, duration, options)` |
| 1105 | `on_update(values, t, phase)` |
| 1111 | `on_complete(values, interrupted)` |
| 1129 | `AnimationSequences.typewriter(sprites, options)` |
| 1155 | `on_update(v)` |
| 1169 | `run(done)` |
| 1205 | `on_complete()` |
| 1219 | `AnimationSequences.stopAll(tag)` |
| 1229 | `AnimationSequences.isAnimating(tag)` |
| 1235 | `AnimationSequences.reset(object, initial_values)` |

## 🔗 Dependencies and runtime integration

No literal `require` imports detected.

No literal Net event subscriptions detected.

Net API references: `play_sound_for_player`

> Static source scan: 1250 lines, SHA-256 prefix `cf9a104363e47d5d`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
