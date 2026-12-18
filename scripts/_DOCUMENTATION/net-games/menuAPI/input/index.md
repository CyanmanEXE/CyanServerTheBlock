# 📄 `scripts/net-games/menuAPI/input.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../net-games/menuAPI/input.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 5 | `reset_settings(st, ctrl, owner, raw)` |
| 16 | `settings_sample(st, ctrl, owner, cfg, dt, cancel, accept, raw)` |
| 26 | `fresh(action)` |
| 48 | `axis_action(axis, direction)` |
| 84 | `snapshot(ctrl, owner)` |
| 90 | `reset_buttons(st, raw, seconds)` |
| 102 | `guard_input(st, cfg)` |
| 118 | `fresh_press(st, ctrl, owner, action, cfg, raw)` |
| 156 | `read_navigation(ctrl, owner, allow_released_tap)` |
| 178 | `step(st, ctrl, owner, cfg, dt)` |
| 217 | `navigation_guard(st, ctrl, owner, allowed)` |

## 🔗 Dependencies and runtime integration

No literal `require` imports detected.

No literal Net event subscriptions detected.

No direct Net API references detected.

> Static source scan: 228 lines, SHA-256 prefix `12154931ed0429ba`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.

## Confirm and Cancel

`Input.guard(st, cfg)` snapshots the current owned controller's explicit
button history. `Input.fresh(st, ctrl, owner, action, cfg)` accepts each
new Pressed event at most once, rather than requiring consecutive neutral
polls. During the configured transition, a press is eligible only if
the same button had an explicit release after the guard began. Otherwise,
the first fresh press at or after the transition deadline is accepted.
A longer independent swallow interval is respected.

`Input.step` clears stale directional edges at settle completion but keeps
the A/B baseline. Its ordinary return contract is unchanged:
cancel, accept, direction, pressed, repeated (nil while waiting).
A genuine release and re-press can be dispatched during settling
with no directional navigation. Synthetic button releases and held/repeat
packets alone never count as presses.

`Input.navigation_guard` snapshots A/B at a row/phase navigation gesture,
so the next genuine press works even before another neutral poll.

## Settings input policy

Set `st.input_policy = "settings"` to enable cardinal-axis isolation
and paced repeat for a managed settings surface. `Input.guard(st, cfg)`
resets physical direction samples at entry and settle completion.
`Input.step` consumes logical edges even when this profile uses
physical transition serials as its directional source. Settings menus
still require the D-pad to be released before A/B. Ordinary lists and
custom selectors share the new button arming but keep their own
directional policy.
