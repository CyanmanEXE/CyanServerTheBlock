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
| 171 | `InputController.extend(overrides)` |
| 179 | `subclass.new(player_id, button_mappings, direction_raw_names, config)` |
| 190 | `InputController:clone(player_id)` |
| 208 | `InputController:is_active()` |
| 212 | `InputController:activate()` |
| 217 | `InputController:deactivate()` |
| 222 | `InputController:reset()` |
| 227 | `InputController:reload(button_mappings, direction_raw_names)` |
| 240 | `InputController:_clear_transient_state()` |
| 255 | `InputController:destroy()` |
| 281 | `InputController:set_repeat_delays(first_repeat_delay, repeat_delay)` |
| 296 | `InputController:restore_repeat_delays()` |
| 309 | `InputController:set_owned_repeat_delays(owner, first, repeat_delay)` |
| 323 | `InputController:clear_owned_repeat_delays(owner)` |
| 332 | `InputController:get_default_repeat_delays()` |
| 338 | `InputController:_notify(event, payload)` |
| 346 | `InputController:get_repeat_delays()` |
| 354 | `InputController:on(event, callback)` |
| 361 | `InputController:off(event, callback)` |
| 368 | `InputController:remove_listener(event, callback)` |
| 375 | `InputController:claim_input(owner, force)` |
| 413 | `InputController:release_input(owner)` |
| 440 | `InputController:has_input_control(owner)` |
| 444 | `InputController:get_input_owner()` |
| 448 | `InputController:_swallowing()` |
| 452 | `InputController:_emit_edge(kind, action, state)` |
| 479 | `InputController:handle_raw_input(events)` |
| 528 | `InputController:_set_action_down(action, down)` |
| 541 | `InputController:_update_logical_states()` |
| 560 | `InputController:_update_direction()` |
| 589 | `InputController:_synthesize_non_direction_releases()` |
| 603 | `InputController:_process_holds(dt)` |
| 624 | `InputController:tick(delta_time)` |
| 642 | `can_access_input(self, owner)` |
| 649 | `InputController:is_action_down(action, owner)` |
| 657 | `InputController:peek_action_pressed(action, owner)` |
| 664 | `InputController:peek_action_released(action, owner)` |
| 671 | `InputController:peek_action_repeated(action, owner)` |
| 678 | `InputController:is_action_pressed(action, owner)` |
| 687 | `InputController:is_action_released(action, owner)` |
| 696 | `InputController:is_action_repeated(action, owner)` |
| 706 | `InputController:begin_camera_guard(seconds, owner)` |
| 722 | `InputController:get_camera_direction(owner)` |
| 738 | `InputController:end_camera_guard()` |
| 743 | `InputController:get_active_direction(owner)` |
| 754 | `InputController:require_release(actions, owner)` |
| 766 | `InputController:swallow(seconds, owner)` |
| 774 | `InputController:consume(owner)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/utils/utility`, `scripts/player-interface/input/d-pad`

No literal Net event subscriptions detected.

No direct Net API references detected.

> Static source scan: 782 lines, SHA-256 prefix `92302cda7098aa85`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
