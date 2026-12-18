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
| 265 | `InputController:destroy()` |
| 291 | `InputController:set_repeat_delays(first_repeat_delay, repeat_delay)` |
| 306 | `InputController:restore_repeat_delays()` |
| 319 | `InputController:set_owned_repeat_delays(owner, first, repeat_delay)` |
| 333 | `InputController:clear_owned_repeat_delays(owner)` |
| 342 | `InputController:get_default_repeat_delays()` |
| 348 | `InputController:_notify(event, payload)` |
| 356 | `InputController:get_repeat_delays()` |
| 364 | `InputController:on(event, callback)` |
| 371 | `InputController:off(event, callback)` |
| 378 | `InputController:remove_listener(event, callback)` |
| 385 | `InputController:claim_input(owner, force)` |
| 423 | `InputController:release_input(owner)` |
| 450 | `InputController:has_input_control(owner)` |
| 454 | `InputController:get_input_owner()` |
| 458 | `InputController:_swallowing()` |
| 462 | `InputController:_emit_edge(kind, action, state)` |
| 489 | `raw_is_down(state)` |
| 493 | `direction_is_physically_down(self, direction)` |
| 502 | `note_physical_press(self, action)` |
| 507 | `InputController:handle_raw_input(events)` |
| 588 | `InputController:_set_action_down(action, down)` |
| 601 | `InputController:_update_logical_states()` |
| 620 | `InputController:_update_direction()` |
| 649 | `InputController:_synthesize_non_direction_releases()` |
| 663 | `InputController:_process_holds(dt)` |
| 684 | `InputController:tick(delta_time)` |
| 702 | `can_access_input(self, owner)` |
| 709 | `InputController:is_action_down(action, owner)` |
| 717 | `InputController:peek_action_pressed(action, owner)` |
| 724 | `InputController:peek_action_released(action, owner)` |
| 731 | `InputController:peek_action_repeated(action, owner)` |
| 738 | `InputController:is_action_pressed(action, owner)` |
| 747 | `InputController:is_action_released(action, owner)` |
| 756 | `InputController:is_action_repeated(action, owner)` |
| 766 | `InputController:begin_camera_guard(seconds, owner)` |
| 782 | `InputController:get_camera_direction(owner)` |
| 798 | `InputController:end_camera_guard()` |
| 807 | `InputController:get_physical_input_snapshot(owner)` |
| 830 | `InputController:get_active_direction(owner)` |
| 841 | `InputController:require_release(actions, owner)` |
| 853 | `InputController:swallow(seconds, owner)` |
| 861 | `InputController:consume(owner)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/utils/utility`, `scripts/player-interface/input/d-pad`

No literal Net event subscriptions detected.

No direct Net API references detected.

> Static source scan: 869 lines, SHA-256 prefix `6a84acc36024a00c`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.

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
