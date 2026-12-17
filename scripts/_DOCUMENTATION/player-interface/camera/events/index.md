# 📄 `scripts/player-interface/camera/events.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../player-interface/camera/events.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 13 | `CameraManager:enable_overworld_camera()` |
| 19 | `dbg(...)` |
| 23 | `setupPlayerJoin()` |
| 44 | `setupTileInteraction()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/player-interface/camera/camera-manager`, `scripts/enum/predefined-enums`, `scripts/player-interface/input/api`, `scripts/player-interface/control`, `scripts/player-interface/camera-trace`

Net event subscriptions: `player_join`, `tile_interaction`, `player_area_transfer`, `tick`, `player_disconnect`

Net API references: `get_player_area`, `on`

> Static source scan: 137 lines, SHA-256 prefix `a883e248dc52729d`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
