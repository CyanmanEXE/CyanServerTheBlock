# 📄 `scripts/player-interface/main.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../player-interface/main.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 35 | `Interface.get_input_controller(player_id)` |
| 40 | `Interface.get_camera_controller(player_id)` |
| 51 | `Interface.activate_free_camera(player_id, mode, lock_input, options)` |
| 57 | `Interface.deactivate_free_camera(player_id, keep_camera_position)` |
| 62 | `Interface.is_free_camera_active(player_id)` |
| 65 | `Interface.move_free_camera(player_id, x, y, z)` |
| 68 | `Interface.slide_free_camera(player_id, x, y, z, duration)` |
| 71 | `Interface.pan_free_camera(player_id, dx, dy, dz)` |
| 74 | `Interface.get_free_camera_position(player_id)` |
| 77 | `Interface.get_pending_free_camera_position(player_id)` |
| 80 | `Interface.has_pending_free_camera_move(player_id)` |
| 86 | `Interface.begin_scripted_camera(player_id, owner, options)` |
| 98 | `Interface.enable_overworld_camera()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/player-interface/camera-trace`, `scripts/player-interface/input/api`, `scripts/player-interface/control`, `scripts/player-interface/camera/camera-manager`, `scripts/player-interface/camera-focus`, `scripts/player-interface/resources/ui-suppression`, `scripts/enum/predefined-enums`, `scripts/player-interface/camera/events`

No literal Net event subscriptions detected.

Net API references: `is_player`

> Static source scan: 102 lines, SHA-256 prefix `5d0c41b96ce7a2fa`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
