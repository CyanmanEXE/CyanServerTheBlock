# 📘 PlayerInterface public API — source-verified

[🏠 Documentation home](../index.md) · [🎮 PlayerInterface](README.md)

This page describes **signatures defined in the relocated Lua**. The public
module copies the `InputAPI` and `PlayerControl` methods without adapters or
changes to their arguments. No additional event registry is created.

## Input (direct methods on `Players`)

| Method | Arguments | Behavior |
|---|---|---|
| `get_controller` / `get_input_controller` | `player_id` | Get current shared raw input instance or nil |
| `create_controller` | `player_id, opts` | Idempotent create and register |
| `spawn_controller` | `player_id, opts` | Create without registration |
| `reload_controller` | `player_id, opts` | Reload mappings/directions |
| `set_controller_class` | `class` | Change registry constructor |
| `get_controller_class` | none | Current constructor |
| `get_controller_identity` | `player_id` | Diagnostic table identity |
| `set_repeat_delays` | `player_id, first_repeat_delay, repeat_delay` | Set raw controller default cadence |
| `restore_repeat_delays` | `player_id` | Restore configured raw defaults |
| `activate_controller` / `deactivate_controller` / `destroy_controller` | `player_id` | Input lifecycle operations |

Fields `Players.buttons`, `Players.DPad`, `Players.InputController`,
`Players.default_button_mappings`, and
`Players.default_direction_raw_names` are the original input API exports.
Use a scoped `Players.begin` session for gameplay UI instead of claiming raw
controller ownership manually.

## Sessions, input locks, HUD

| Method | Arguments | Result / ownership |
|---|---|---|
| `begin` | `player_id, options` | `Session` or `nil,err`; close with `:close()` |
| `begin_screen_takeover` | `player_id,owner,reason` | Exclusive full-screen session; safely closes replaceable UI or returns nil,err |
| `is_screen_exclusive` | `player_id` | Screen transition or exclusive screen active? |
| `begin_capture_scope` | `player_id,owner,options` | Input lock + optional HUD, `scope:close()` |
| `acquire_capture` / `release_capture` | `player_id,owner` | Reference-counted named input lock |
| `has_capture` | `player_id,owner` | Named capture held? |
| `suppress_hud` / `restore_hud` | `player_id,owner` | Reference-counted HUD toggle |
| `get_active` | `player_id` | Current scoped session or nil |
| `get_debug_state` | `player_id` | Session stack, captures, camera leases, pending releases |
| `retry_cleanup` / `cleanup_player` | `player_id` | Retry pending state / disconnect-style cleanup |

`begin` options supported in code: `owner`, `profile`, `parent`, `focus`,
`native`, `capture`, `hud`, `camera`, `restore_camera`,
`handoff_free_camera`, `first_repeat_delay`, `repeat_delay`.
Profiles declared in source: `desktop`, `menu`, `music_menu`,
`settings_menu`, `native_ui`, `cinematic`, `capture_only`, `free_camera`,
`minigame`, `mission_transition`.

**Session methods:** `:is_alive()`, `:is_current()`, `:input()`, `:poll(actions)`,
`:on_pressed(action,fn)`, `:on_repeat(action,fn)`, `:on_released(action,fn)`,
`:guard_input(seconds,actions)`, `:begin_native_handoff(options)`,
`:set_repeat_delays(first,interval)`, `:on_close(fn)`, `:on_error(fn)`,
`:on_suspend(fn)`, `:on_resume(fn)`, `:yield_to_native_ui()`,
`:resume_buttons()`, `:suspend_buttons()`, `:child(opts)`, `:camera()`,
`:close(reason?)`. An explicit reason is propagated to descendants before their close callbacks.

`session:camera()` is available for a scripted/exclusive camera session and
returns an object with `:move_to(x,y,z)`, `:slide_to(x,y,z,duration)`, and
`:follow_player()`.

### Exclusive screen handoff

Use `PlayerInterface.begin_screen_takeover(player_id, owner, reason)` for a full-screen presentation which must interrupt existing ordinary custom UI. It closes the entire replaceable UI root (desktop, menu, settings, music menu, or free camera) through its own close handlers. A reference-counted bridge keeps native capture and the hidden HUD in place through the handoff. The new session claims logical input, rejects new root or child sessions during the presentation, and restores its own resources on close. Dispose only the returned session; never call disconnect-style `cleanup_player` for this use case.

Native widgets, native-yielded sessions, active battles, unrelated minigames, scripted cinematics and foreign logical input owners are not interrupted. For unowned dialogue overlays, use Dialogue.force_close after acquiring the exclusive session. MenuAPI.close_all after takeover flushes deferred cancellation notifications and releases any retained MenuAPI input lease. Low-level static HUD labels owned by other modules are not globally erased.

## Player camera

| Method | Arguments | Behavior |
|---|---|---|
| `get_camera_controller` | `player_id` | Registered camera controller; lazily creates it for a connected player when the join handler was loaded late |
| `activate_free_camera` | `player_id,mode,lock_input,options?` | Uses existing controller; optional `parent` (current PlayerControl session), `start_position={x,y,z}`, `hud="hidden"` `on_frame(dt,direction)`, and optional `on_shoulder_l(camera)`; true/false. Parent restores its view on child exit. |
| `deactivate_free_camera` | `player_id,keep_camera_position` | Close free camera; true when already inactive |
| `is_free_camera_active` | `player_id` | Whether free camera is active |
| `move_free_camera` | `player_id,x,y,z` | Immediate camera movement through camera controller |
| `slide_free_camera` | `player_id,x,y,z,duration` | Timed camera slide through camera controller |
| `pan_free_camera` | `player_id,dx,dy,dz` | Relative camera pan |
| `get_free_camera_position` | `player_id` | Camera controller's tracked position |
| `get_pending_free_camera_position` | `player_id` | Queued slide endpoint, if any |
| `has_pending_free_camera_move` | `player_id` | Controller has pending slide? |
| `begin_scripted_camera` | `player_id,owner,options` | Protected `cinematic` session; caller closes |

`begin_scripted_camera` options passed to `Control.begin`: `parent`,
`capture`, `restore_camera`. `Players.CameraMode` is the enum from
`scripts/enum/predefined-enums.lua`.

For a custom survey presentation, `hud="hidden"` acquires the camera
session's native HUD lease. In PlayerControlled mode `on_frame(dt,direction)`
is a non-yielding presentation hook driven by the camera tick, with nil
direction when not moving. Attach feature cleanup to the active
`camera.input_session:on_close(fn)`. Hook errors close the camera.
Optional `on_shoulder_l(camera)` replaces the L exit; B remains unchanged. It can synchronously open a direct input-only child, retaining the parent camera lease and pausing manual motion. The frame hook may follow a target while that child is current. Closing it re-arms the parent release/settle guard. Ordinary free camera leaves these options unset. See
[the controller](camera/camera-controller/index.md#optional-survey-presentation).

## Advanced internals exposed without another require

`Players.Input`, `Players.Control`, `Players.Camera` (colon-method manager),
`Players.CameraFocus`, `Players.UISuppression` expose the **same underlying
module tables**. Their presence is for advanced cases or older integrations;
regular consumers should use the flat methods above. The internal files
must not be loaded as separate plugins or duplicated under old paths.


## Automatic camera bootstrap

`Players.enable_overworld_camera()` enables the automatic tile-interaction handler in the current Lua environment and returns true. Reserved for the EZLibs dispatcher; repeated calls in that environment are idempotent. See [camera authority and diagnostics](README.md#-automatic-camera-authority-and-diagnostics).
