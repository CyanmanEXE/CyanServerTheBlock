# 📄 `scripts/player-interface/camera-focus.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../player-interface/camera-focus.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 9 | `current(pid)` |
| 18 | `M.acquire(pid, owner, options)` |
| 35 | `M.is_current(lease)` |
| 40 | `call_net(name, ...)` |
| 47 | `M.release(lease)` |
| 67 | `M.get_current(pid)` |
| 71 | `M.get_debug_state(pid)` |
| 80 | `M.cleanup_player(pid)` |

## 🔗 Dependencies and runtime integration

No literal `require` imports detected.

No literal Net event subscriptions detected.

Net API references: `camera`

> Static source scan: 85 lines, SHA-256 prefix `cd863b3c36eef7ea`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
