# 📄 `scripts/player-interface/camera/camera-controller.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../player-interface/camera/camera-controller.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 28 | `log(message, data)` |
| 39 | `camera_area(self)` |
| 44 | `report(self, force)` |
| 60 | `sample(self, dt)` |
| 85 | `dbg(...)` |
| 94 | `handle_player_controlled_movement(self, dt)` |
| 175 | `emitter_off(emitter, event, cb)` |
| 190 | `CameraController:new(player_id, opts)` |
| 254 | `CameraController:_bind_input()` |
| 263 | `make_handler(kind)` |
| 281 | `CameraController:_unbind_input()` |
| 298 | `CameraController:_apply_repeat_delays()` |
| 306 | `CameraController:_restore_repeat_delays()` |
| 312 | `CameraController:set_camera_repeat_delays(first_repeat_delay, repeat_delay)` |
| 324 | `CameraController:has_input_control()` |
| 331 | `CameraController:_on_input_event(kind, ev)` |
| 373 | `CameraController:handle_input()` |
| 395 | `CameraController:activate(mode, lock_player_input, options)` |
| 485 | `CameraController:deactivate(keep_camera_position, user_exit)` |
| 517 | `CameraController:clear_exit_guard()` |
| 523 | `CameraController:destroy()` |
| 533 | `CameraController:returnToPlayer()` |
| 548 | `CameraController:setMode(new_mode, custom_handlers)` |
| 562 | `CameraController:setCustomHandlers(handlers)` |
| 569 | `CameraController:moveTo(x, y, z, duration)` |
| 589 | `CameraController:relativeMoveTo(dx, dy, dz)` |
| 596 | `CameraController:pan(dx, dy, dz)` |
| 598 | `CameraController:setPosition(new_x, new_y, new_z)` |
| 606 | `CameraController:getPosition()` |
| 610 | `CameraController:getPendingPosition()` |
| 617 | `CameraController:hasPendingMove()` |
| 622 | `CameraController:slideTo(x, y, z, duration)` |
| 638 | `CameraController:tick(delta_time, event_token)` |
| 679 | `CameraController:fadePlayerCamera(color, durationInSeconds)` |
| 684 | `CameraController:shakePlayerCamera(strength, durationInSeconds)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/player-interface/control`, `scripts/player-interface/camera-focus`, `scripts/player-interface/input/api`, `scripts/enum/predefined-enums`

No literal Net event subscriptions detected.

Net API references: `fade_player_camera`, `get_player_area`, `get_player_position`, `move_player_camera`, `shake_player_camera`, `slide_player_camera`, `track_with_player_camera`, `unlock_player_camera`

> Static source scan: 688 lines, SHA-256 prefix `5c075dd9f04fcc20`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
