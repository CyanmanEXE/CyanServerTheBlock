# 📄 `scripts/net-games/menuAPI/input.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../net-games/menuAPI/input.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 5 | `reset_settings(st, ctrl, owner)` |
| 16 | `settings_sample(st, ctrl, owner, cfg, dt, cancel, accept)` |
| 82 | `guard_input(st, cfg)` |
| 94 | `fresh_press(st, ctrl, owner, action, cfg)` |
| 112 | `read_navigation(ctrl, owner, allow_released_tap)` |
| 134 | `step(st, ctrl, owner, cfg, dt)` |
| 154 | `navigation_guard(st, ctrl, owner, allowed)` |

## 🔗 Dependencies and runtime integration

No literal `require` imports detected.

No literal Net event subscriptions detected.

No direct Net API references detected.

> Static source scan: 164 lines, SHA-256 prefix `b28f8c6f32863431`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.

## Settings input policy

Set `st.input_policy = "settings"` to enable cardinal-axis isolation
and paced repeat for a managed settings surface. `Input.guard(st, cfg)`
resets physical samples at entry and settle completion. `Input.step`
retains its existing return contract and consumes logical edges even
when the strict profile uses physical transition serials as its source.
Other surfaces retain their existing semantics.
