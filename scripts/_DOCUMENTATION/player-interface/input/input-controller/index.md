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
| 174 | `InputController.extend(overrides)` |
| 193 | `InputController:clone(player_id)` |
| 211 | `InputController:is_active()` |
| 215 | `InputController:activate()` |
| 220 | `InputController:deactivate()` |
| 225 | `InputController:reset()` |
| 230 | `InputController:reload(button_mappings, direction_raw_names)` |
| 243 | `InputController:_clear_transient_state()` |
| 258 | `InputController:destroy()` |
| 284 | `InputController:set_repeat_delays(first_repeat_delay, repeat_delay)` |
| 299 | `InputController:restore_repeat_delays()` |
| 312 | `InputController:set_owned_repeat_delays(owner, first, repeat_delay)` |
| 326 | `InputController:clear_owned_repeat_delays(owner)` |
| 335 | `InputController:get_default_repeat_delays()` |
| 341 | `InputController:_notify(event, payload)` |
| 349 | `InputController:get_repeat_delays()` |
| 357 | `InputController:on(event, callback)` |
| 364 | `InputController:off(event, callback)` |
| 371 | `InputController:remove_listener(event, callback)` |
| 378 | `InputController:claim_input(owner, force)` |
| 416 | `InputController:release_input(owner)` |
| 443 | `InputController:has_input_control(owner)` |
| 447 | `InputController:get_input_owner()` |
| 451 | `InputController:_swallowing()` |
| 455 | `InputController:_emit_edge(kind, action, state)` |
| 482 | `raw_is_down(state)` |
| 486 | `direction_is_physically_down(self, direction)` |
| 495 | `note_physical_press(self, action)` |
| 500 | `InputController:handle_raw_input(events)` |
| 565 | `InputController:_set_action_down(action, down)` |
| 578 | `InputController:_update_logical_states()` |
| 597 | `InputController:_update_direction()` |
| 626 | `InputController:_synthesize_non_direction_releases()` |
| 640 | `InputController:_process_holds(dt)` |
| 661 | `InputController:tick(delta_time)` |
| 679 | `can_access_input(self, owner)` |
| 686 | `InputController:is_action_down(action, owner)` |
| 694 | `InputController:peek_action_pressed(action, owner)` |
| 701 | `InputController:peek_action_released(action, owner)` |
| 708 | `InputController:peek_action_repeated(action, owner)` |
| 715 | `InputController:is_action_pressed(action, owner)` |
| 724 | `InputController:is_action_released(action, owner)` |
| 733 | `InputController:is_action_repeated(action, owner)` |
| 743 | `InputController:begin_camera_guard(seconds, owner)` |
| 759 | `InputController:get_camera_direction(owner)` |
| 775 | `InputController:end_camera_guard()` |
| 783 | `InputController:get_physical_input_snapshot(owner)` |
| 795 | `InputController:get_active_direction(owner)` |
| 806 | `InputController:require_release(actions, owner)` |
| 818 | `InputController:swallow(seconds, owner)` |
| 826 | `InputController:consume(owner)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/utils/utility`, `scripts/player-interface/input/d-pad`

No literal Net event subscriptions detected.

No direct Net API references detected.

> Static source scan: 834 lines, SHA-256 prefix `20132badc6f99495`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.

## Physical input snapshot

`controller:get_physical_input_snapshot(owner)` returns a non-consuming
snapshot of raw cardinal held state and per-action press serials:
`{held = {Left, Right, Up, Down}, presses = {...}}`. It returns nil when
the owner cannot access the controller. The serials increment on physical
cardinal transitions or explicit non-direction press events, not on
logical diagonal reconciliation or synthetic release/held packets.
This is additional information for guarded UI; existing logical input,
repeat, camera and ownership APIs are unchanged.
