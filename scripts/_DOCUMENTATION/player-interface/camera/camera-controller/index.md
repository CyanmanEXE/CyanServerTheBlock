# 📄 `scripts/player-interface/camera/camera-controller.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../player-interface/camera/camera-controller.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 27 | `log(message, data)` |
| 38 | `camera_area(self)` |
| 43 | `report(self, force)` |
| 59 | `sample(self, dt)` |
| 84 | `dbg(...)` |
| 93 | `handle_player_controlled_movement(self, dt)` |
| 193 | `emitter_off(emitter, event, cb)` |
| 208 | `CameraController:new(player_id, opts)` |
| 272 | `CameraController:_bind_input()` |
| 281 | `make_handler(kind)` |
| 299 | `CameraController:_unbind_input()` |
| 316 | `CameraController:_apply_repeat_delays()` |
| 324 | `CameraController:_restore_repeat_delays()` |
| 330 | `CameraController:set_camera_repeat_delays(first_repeat_delay, repeat_delay)` |
| 342 | `CameraController:has_input_control()` |
| 349 | `CameraController:_on_input_event(kind, ev)` |
| 391 | `CameraController:handle_input()` |
| 413 | `CameraController:activate(mode, lock_player_input, options)` |
| 509 | `CameraController:deactivate(keep_camera_position, user_exit)` |
| 542 | `CameraController:clear_exit_guard()` |
| 548 | `CameraController:destroy()` |
| 558 | `CameraController:returnToPlayer()` |
| 573 | `CameraController:setMode(new_mode, custom_handlers)` |
| 596 | `CameraController:setCustomHandlers(handlers)` |
| 603 | `CameraController:moveTo(x, y, z, duration)` |
| 624 | `CameraController:relativeMoveTo(dx, dy, dz)` |
| 631 | `CameraController:pan(dx, dy, dz)` |
| 633 | `CameraController:setPosition(new_x, new_y, new_z)` |
| 642 | `CameraController:getPosition()` |
| 646 | `CameraController:getPendingPosition()` |
| 653 | `CameraController:hasPendingMove()` |
| 658 | `CameraController:slideTo(x, y, z, duration)` |
| 677 | `update_view(self, dt, direction)` |
| 689 | `CameraController:tick(delta_time, event_token)` |
| 737 | `CameraController:fadePlayerCamera(color, durationInSeconds)` |
| 742 | `CameraController:shakePlayerCamera(strength, durationInSeconds)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/enum/predefined-enums`, `scripts/player-interface/camera-focus`, `scripts/player-interface/control`, `scripts/player-interface/input/api`

No literal Net event subscriptions detected.

Net API references: `fade_player_camera`, `get_player_area`, `get_player_position`, `move_player_camera`, `shake_player_camera`, `slide_player_camera`, `track_with_player_camera`, `unlock_player_camera`

> Static source scan: 746 lines, SHA-256 prefix `36138f3d44785ba3`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.

## PlayerControlled movement

The `movement_speed` option defaults to 5 world units per second for the
existing cardinal steps. Screen-diagonal steps are scaled by `2 / math.sqrt(5)`
for consistent projected travel in the 2:1 isometric view. A single movement
command uses at most 0.075 seconds of tick delta. Direction changes and
movement starts request zero duration, and sustained motion requests no
more than both the tick movement delta and `interpolation_seconds`
(default 0.03). There is no direction smoothing/inertia or pending manual
slide. Explicit `moveTo`, `slideTo`, and Custom mode keep their existing
public signatures and timing. Clearing or replacing the controlled
position also resets the sustained-motion direction state.

See [PlayerInterface guide](../../README.md#player-controlled-motion).
Native rendering responsiveness requires live verification.

## Optional survey presentation

`activate(mode, lock_player_input, options)` accepts `hud="hidden"` to
request the session's reference-counted engine HUD lease, and optionally
`on_frame(dt, direction)` in PlayerControlled mode. The callback uses the
same de-duplicated tick after camera movement; direction is nil while
settling, neutral, or a scripted slide is pending. It is session-bound
and removed on closure. The callback must be presentation-only and
non-yielding. An exception closes the free-camera session to restore
capture and HUD. Neither option is enabled by the default overworld
camera path.
