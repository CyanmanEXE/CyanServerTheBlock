# 📄 `scripts/ezlibs-scripts/ezwarps/default_spawn_guard.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../ezlibs-scripts/ezwarps/default_spawn_guard.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 18 | `read_net(method, ...)` |
| 27 | `valid_position(value)` |
| 34 | `at_empty_default_origin(pos)` |
| 40 | `fallback_position()` |
| 52 | `Guard.ensure_default_spawn()` |
| 83 | `Guard.recover_new_arrival(player_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/logger/logger`

No literal Net event subscriptions detected.

Net API references: `set_player_position`, `set_spawn_position`, `teleport_player`

> Static source scan: 125 lines, SHA-256 prefix `27351ce112eaec89`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
