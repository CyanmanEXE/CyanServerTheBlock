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
| 404 | `CameraController:handle_input()` |
| 426 | `CameraController:activate(mode, lock_player_input, options)` |
| 546 | `CameraController:deactivate(keep_camera_position, user_exit)` |
| 609 | `CameraController:clear_exit_guard()` |
| 615 | `CameraController:destroy()` |
| 625 | `CameraController:returnToPlayer()` |
| 640 | `CameraController:setMode(new_mode, custom_handlers)` |
| 663 | `CameraController:setCustomHandlers(handlers)` |
| 671 | `unlock_tracking(self)` |
| 679 | `CameraController:moveTo(x, y, z, duration)` |
| 711 | `CameraController:trackActor(actor_id)` |
| 741 | `CameraController:stopTracking(p)` |
| 761 | `CameraController:resumeManualAt(p)` |
| 785 | `CameraController:relativeMoveTo(dx, dy, dz)` |
| 792 | `CameraController:pan(dx, dy, dz)` |
| 794 | `CameraController:setPosition(new_x, new_y, new_z)` |
| 803 | `CameraController:getPosition()` |
| 807 | `CameraController:getPendingPosition()` |
| 814 | `CameraController:hasPendingMove()` |
| 819 | `CameraController:slideTo(x, y, z, duration)` |
| 845 | `update_view(self, dt, direction)` |
| 860 | `CameraController:tick(delta_time, event_token)` |
| 918 | `CameraController:fadePlayerCamera(color, durationInSeconds)` |
| 923 | `CameraController:shakePlayerCamera(strength, durationInSeconds)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/player-interface/control`, `scripts/player-interface/camera-focus`, `scripts/player-interface/input/api`, `scripts/enum/predefined-enums`

No literal Net event subscriptions detected.

Net API references: `fade_player_camera`, `get_player_area`, `get_player_position`, `move_player_camera`, `shake_player_camera`, `slide_player_camera`, `track_with_player_camera`, `unlock_player_camera`

> Static source scan: 927 lines, SHA-256 prefix `71484fd83e13ed3c`. Named declarations include internal helpers; they are not necessarily public exports.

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
and removed on closure. The callback must be non-yielding and must not consume input. In manual mode it is presentation-only. Optional `on_shoulder_l(camera)` replaces L exit in PlayerControlled mode and may synchronously open one direct input-only child. Only that child is authorized to suspend manual movement without closing the camera; the frame hook may use the retained camera lease to follow a target. Returning from the child re-arms the release and settle guard. Loss of delegated focus or the camera lease closes the survey without restoring over the incoming owner. An exception closes the free-camera session to restore
capture and HUD. Neither option is enabled by the default overworld
camera path.

## Native actor following

`trackActor(actor_id)` uses the current active camera lease and sends one
`Net.track_with_player_camera(player_id, actor_id)` command for external
players or bots. To preview the viewer, it unlocks the previous native
tracker and uses the default `Net.track_with_player_camera(player_id)`
form. It returns true on a successful native call, or false and an
error/result on rejection. The caller may use `setPosition` to keep
the cached world position current without repositioning the engine camera.
`stopTracking(position?)` requests a native camera unlock with
`Net.unlock_player_camera(player_id)`, then pins the supplied position
(or the cached position when omitted). Both `moveTo` and `slideTo`
request an unlock first if this controller owns an active native
tracker. Native lock cancellation is best-effort: affected ONB clients
have been observed to continue tracking a remote actor even after an
unlock. Liberation surveys deliberately never call `trackActor`; use
coordinate following when reliable manual handoff is required.
PlayerControlled activation also unlocks before starting, including a
survey with an explicit piece start position.
Deactivation freezes a tracked view before releasing a borrowed/retained
camera if the lease still owns the view and the player is still in its area.
Ordinary root release restores self-tracking through CameraFocus.
Manual free-camera motion and input timing otherwise remain unchanged.


`resumeManualAt(position)` is the preview-to-manual handoff for an
active PlayerControlled session after its delegated menu closes.
It requires the original session to own input and the camera lease.
The caller supplies the frozen target position. Normal coordinate-only
surveys issue only a zero-duration move to pin that position; a
best-effort `stopTracking(position)` is reserved for callers that
previously installed native actor following. No self-tracking is
requested by this handoff.
The existing manual input release/settle guard is rearmed.
No player transfer, session closure, or HUD change is performed.

A deliberate full exit of a nested survey restores default native
self-tracking before releasing the child camera lease, and marks
`session.survey_user_exit` so the returning commander menu can avoid
overwriting that view. Root survey exit continues to use CameraFocus's
existing native self-tracking restoration. Forced preemption is unchanged.
