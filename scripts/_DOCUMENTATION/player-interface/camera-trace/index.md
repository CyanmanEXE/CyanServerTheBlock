# 📄 `scripts/player-interface/camera-trace.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../player-interface/camera-trace.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 6 | `runtime_id()` |
| 15 | `pack(...)` |
| 16 | `safe(v)` |
| 17 | `emit(s)` |
| 27 | `player(pid)` |
| 31 | `area(pid)` |
| 34 | `flush(pid,p)` |
| 42 | `M.mark_authority()` |
| 45 | `M.install()` |
| 52 | `wrapper(...)` |

## 🔗 Dependencies and runtime integration

No literal `require` imports detected.

Net event subscriptions: `virtual_input`, `tile_interaction`, `tick`, `player_disconnect`

Net API references: `get_player_area`, `on`

> Static source scan: 87 lines, SHA-256 prefix `d1c752e941af1f0c`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
