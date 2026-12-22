# 📄 `scripts/player-interface/input/input-controller.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../player-interface/input/input-controller.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 46 | `normalize_state(value)` |
| 58 | `normalize_events(events)` |
| 91 | `rebuild_action_tables(self)` |
| 112 | `sanitize_delay(value, fallback)` |
| 122 | `InputController.new(player_id, button_mappings, direction_raw_names, config)` |
| 128 | `InputController:_init(player_id, button_mappings, direction_raw_names, config)` |
| 180 | `InputController.extend(overrides)` |
| 188 | `subclass.new(player_id, button_mappings, direction_raw_names, config)` |
| 199 | `InputController:clone(player_id)` |
| 217 | `InputController:is_active()` |
| 221 | `InputController:activate()` |
| 226 | `InputController:deactivate()` |
| 231 | `InputController:reset()` |
| 236 | `InputController:reload(button_mappings, direction_raw_names)` |
| 249 | `InputController:_clear_transient_state()` |
| 267 | `InputController:destroy()` |
| 293 | `InputController:set_repeat_delays(first_repeat_delay, repeat_delay)` |
| 308 | `InputController:restore_repeat_delays()` |
| 321 | `InputController:set_owned_repeat_delays(owner, first, repeat_delay)` |
| 335 | `InputController:clear_owned_repeat_delays(owner)` |
| 344 | `InputController:get_default_repeat_delays()` |
| 350 | `InputController:_notify(event, payload)` |
| 358 | `InputController:get_repeat_delays()` |
| 366 | `InputController:on(event, callback)` |
| 373 | `InputController:off(event, callback)` |
| 380 | `InputController:remove_listener(event, callback)` |
| 387 | `InputController:claim_input(owner, force)` |
| 425 | `InputController:release_input(owner)` |
| 452 | `InputController:has_input_control(owner)` |
| 456 | `InputController:get_input_owner()` |
| 460 | `InputController:_swallowing()` |
| 464 | `InputController:_emit_edge(kind, action, state)` |
| 491 | `raw_is_down(state)` |
| 495 | `direction_is_physically_down(self, direction)` |
| 504 | `note_physical_press(self, action)` |
| 509 | `InputController:handle_raw_input(events)` |
| 598 | `InputController:_set_action_down(action, down)` |
| 611 | `InputController:_update_logical_states()` |
| 630 | `InputController:_update_direction()` |
| 659 | `InputController:_synthesize_non_direction_releases()` |
| 673 | `InputController:_process_holds(dt)` |
| 694 | `InputController:tick(delta_time)` |
| 712 | `can_access_input(self, owner)` |
| 719 | `InputController:is_action_down(action, owner)` |
| 727 | `InputController:peek_action_pressed(action, owner)` |
| 734 | `InputController:peek_action_released(action, owner)` |
| 741 | `InputController:peek_action_repeated(action, owner)` |
| 748 | `InputController:is_action_pressed(action, owner)` |
| 757 | `InputController:is_action_released(action, owner)` |
| 766 | `InputController:is_action_repeated(action, owner)` |
| 776 | `InputController:begin_camera_guard(seconds, owner)` |
| 794 | `InputController:get_camera_direction(owner)` |
| 807 | `resolve_axis(negative, positive)` |
| 820 | `InputController:end_camera_guard()` |
| 831 | `InputController:get_physical_input_snapshot(owner)` |
| 854 | `InputController:get_active_direction(owner)` |
| 865 | `InputController:require_release(actions, owner)` |
| 877 | `InputController:swallow(seconds, owner)` |
| 885 | `InputController:consume(owner)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/utils/utility`, `scripts/player-interface/input/d-pad`

No literal Net event subscriptions detected.

No direct Net API references detected.

> Static source scan: 893 lines, SHA-256 prefix `9f7503e58b9677a0`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.

## Physical input snapshot

`controller:get_physical_input_snapshot(owner)` returns a non-consuming,
owner-scoped snapshot (nil if the caller cannot access the controller).

| Field | Meaning |
|---|---|
| `held` | Independent raw cardinal held states (Left, Right, Up, Down). |
| `presses` | Monotonic press serial per action, including cardinal transitions. |
| `button_releases` | Count of explicit non-direction releases per action; duplicate release packets are ignored. |
| `button_presses` | Latest non-direction press record per action: `serial`, `at` (controller time), and `releases` (explicit release count when the press arrived). |
| `time` | Current controller clock in seconds. |
| `swallow_until` | Current controller swallow deadline. |

Only explicit Pressed packets can increment non-direction press serials.
A Held or Scroll packet, a synthetic release, or a logical diagonal change
cannot manufacture a new physical button press. Release counts advance
only on actual protocol releases, not the 60 ms synthetic timeout.
Press/release history is kept separate from logical polling edges so a
managed menu may recognize a short tap between UI ticks. Existing logical
input, repeat, camera and ownership APIs retain their behavior.

## Free-camera direction sampling

`begin_camera_guard(seconds, owner)` starts the camera-only press-order
history and release guard. `get_camera_direction(owner)` reads held
cardinal axes not blocked by that guard. A newly active opposing axis
wins over an older held axis; simultaneous presses within the same input
batch cancel that pair. Held packets and aliases do not promote an old
held axis. On release the other axis can resume if still held. Physical
direction packets are not timed out or replayed. `end_camera_guard()`
clears camera-only history. These rules do not mutate the generic logical
direction, ownership, button edges or physical-input snapshots.
