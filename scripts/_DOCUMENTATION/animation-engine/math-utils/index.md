# 📄 `scripts/animation-engine/math-utils.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../animation-engine/math-utils.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 13 | `MathUtils.clamp01(t)` |
| 18 | `MathUtils.lerp(a, b, t)` |
| 23 | `MathUtils.quadratic_bezier(p0, p1, p2, t)` |
| 30 | `MathUtils.cubic_bezier(p0, p1, p2, p3, t)` |
| 37 | `MathUtils.map(value, in_min, in_max, out_min, out_max)` |
| 42 | `MathUtils.normalize(value, min, max)` |
| 47 | `MathUtils.round(num, numDecimalPlaces)` |
| 53 | `MathUtils.approximately(a, b, epsilon)` |
| 59 | `MathUtils.deg_to_rad(degrees)` |
| 64 | `MathUtils.rad_to_deg(radians)` |
| 69 | `MathUtils.sign(x)` |
| 81 | `instant(t)` |
| 85 | `linear(t)` |
| 87 | `square(t)` |
| 89 | `cubic(t)` |
| 91 | `ease_in(t)` |
| 93 | `ease_out(t)` |
| 95 | `ease_in_out(t)` |
| 103 | `smoothstep(t)` |
| 105 | `smootherstep(t)` |
| 108 | `elastic_in(t)` |
| 115 | `elastic_out(t)` |
| 122 | `bounce_out(t)` |
| 137 | `bounce_in(t)` |
| 153 | `elastic_in_out(t)` |
| 168 | `sine_in(t)` |
| 172 | `sine_out(t)` |
| 176 | `sine_in_out(t)` |
| 180 | `circ_in(t)` |
| 184 | `circ_out(t)` |
| 189 | `circ_in_out(t)` |
| 199 | `back_in(t)` |
| 204 | `back_out(t)` |
| 210 | `back_in_out(t)` |
| 223 | `MathUtils.ease(t, easing_name)` |
| 232 | `MathUtils.ease_clamped(t, easing_name)` |
| 241 | `MathUtils.calculate_progress(elapsed_time, duration)` |
| 247 | `MathUtils.interpolate_with_easing(start, target, t, easing_name)` |
| 264 | `MathUtils.calculate_shake_offset(time, frequency, intensity, decay)` |
| 273 | `MathUtils.calculate_pulse(time, frequency, min_value, max_value)` |
| 283 | `MathUtils.distance(x1, y1, x2, y2)` |
| 290 | `MathUtils.distance_squared(x1, y1, x2, y2)` |
| 297 | `MathUtils.angle_between(x1, y1, x2, y2)` |
| 302 | `MathUtils.angle_between_degrees(x1, y1, x2, y2)` |
| 307 | `MathUtils.midpoint(x1, y1, x2, y2)` |
| 312 | `MathUtils.point_in_rect(px, py, rect_x, rect_y, rect_width, rect_height)` |
| 322 | `MathUtils.random_float(min, max)` |
| 327 | `MathUtils.random_int(min, max)` |
| 332 | `MathUtils.random_sign()` |
| 337 | `MathUtils.random_element(array)` |
| 347 | `MathUtils.deep_copy(original)` |
| 359 | `MathUtils.merge_tables(t1, t2)` |

## 🔗 Dependencies and runtime integration

No literal `require` imports detected.

No literal Net event subscriptions detected.

No direct Net API references detected.

> Static source scan: 375 lines, SHA-256 prefix `40c354c43bc122a7`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
