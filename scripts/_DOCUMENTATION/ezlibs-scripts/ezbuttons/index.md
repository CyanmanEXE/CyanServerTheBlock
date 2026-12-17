# 📄 `scripts/ezlibs-scripts/ezbuttons.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../ezlibs-scripts/ezbuttons.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 60 | `async(p)` |
| 65 | `await(v)` |
| 81 | `player_is_alive(player_id)` |
| 89 | `validate_button_object(area_id, object)` |
| 106 | `object_to_tile_pos(object)` |
| 143 | `normalize_ids(ids)` |
| 158 | `find_live_contributor(area_id, group)` |
| 159 | `first_live_from(ids)` |
| 181 | `resolve_transition_player(area_id, group, event_player_id)` |
| 201 | `combo_is_satisfied(area_id, combo)` |
| 223 | `group_is_satisfied(area_id, group)` |
| 253 | `apply_logic_action(area_id, target_id, action, player_id, was_bot)` |
| 289 | `process_logic_event(event)` |
| 333 | `enqueue_logic_event(area_id, object_id, active, player_id, was_bot)` |
| 358 | `hide_button_placeholder_for_player(player_id, area_id, object_id)` |
| 365 | `hide_button_placeholders_for_player(player_id)` |
| 376 | `set_button_animation(bot_id, anim_state, loop)` |
| 385 | `sync_button_animations_for_player(player_id)` |
| 402 | `apply_area_wide_unlocks(player_id, area_id)` |
| 447 | `cleanup_player_state(player_id)` |
| 493 | `ezbuttons.handle_player_disconnect(player_id)` |
| 548 | `is_button_active(area_id, object_id)` |
| 554 | `set_button_active_state(area_id, object_id, bot_id, active_anim, inactive_anim, active)` |
| 564 | `create_button_trigger(area_id, object, width_px, height_px, trigger_id)` |
| 588 | `ezbuttons.camera_release(player_id)` |
| 592 | `ezbuttons.camera_move(player_id, x, y, z)` |
| 596 | `ezbuttons.camera_reattach(player_id)` |
| 601 | `smooth_camera_pan(player_id, from_pos, to_pos, duration)` |
| 721 | `perform_activation(area_id, object_id, player_id, info)` |
| 811 | `perform_deactivation(area_id, object_id, info)` |
| 875 | `reconcile_pending_button_state(area_id, object_id, info)` |
| 896 | `deactivate_button_internal(area_id, object_id, info)` |
| 923 | `finish_deactivation()` |
| 943 | `start_timed_deactivation(area_id, object_id, info)` |
| 967 | `activate_button(area_id, object_id, player_id, was_bot)` |
| 1006 | `deactivate_button(area_id, object_id)` |
| 1017 | `load_custom_script(script_path)` |
| 1039 | `register_button_object(area_id, object, group_member)` |
| 1275 | `resolve_actor_id(event, actor_type)` |
| 1280 | `mark_actor_present(actor_id, actor_type)` |
| 1288 | `clear_actor_present(actor_id, actor_type)` |
| 1296 | `on_button_entered(event, actor_type)` |
| 1350 | `on_button_departed(event, actor_type)` |
| 1418 | `ezbuttons.is_button_active(area_id, object_id)` |
| 1422 | `ezbuttons.activate_button(area_id, object_id, player_id, was_bot)` |
| 1426 | `ezbuttons.deactivate_button(area_id, object_id)` |
| 1430 | `ezbuttons.reset_button(area_id, object_id)` |
| 1442 | `ezbuttons.define_group(area_id, group_id, button_ids, mode, options)` |
| 1469 | `ezbuttons.on_group_change(area_id, group_id, callback)` |
| 1477 | `ezbuttons.add_button_effect(area_id, source_id, event_name, target_id, action)` |
| 1489 | `ezbuttons.add_group_effect(area_id, group_id, event_name, target_id, action)` |
| 1501 | `ezbuttons.refresh_groups(area_id, player_id)` |
| 1511 | `ezbuttons.get_group_state(area_id, group_id)` |
| 1519 | `property_ids(props, prefix)` |
| 1680 | `configure_group_object(area_id, object)` |
| 1715 | `on_change(changed_area_id, changed_group_id, satisfied, player_id, was_bot)` |
| 1758 | `try_configure_pending_groups(area_id)` |
| 1775 | `configure_button_combo_object(area_id, object)` |
| 1818 | `try_configure_pending_combos(area_id)` |
| 1835 | `configure_combo_button_group_object(area_id, object)` |
| 1877 | `callback(changed_area_id, changed_group_id, satisfied, player_id, was_bot)` |
| 1928 | `try_configure_pending_combo_groups(area_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/player-interface/main`, `scripts/logger/logger`, `scripts/ezlibs-scripts/object_registry`, `scripts/ezlibs-scripts/eznpcs/eznpcs`, `scripts/ezlibs-scripts/eztriggers/eztriggers`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/ezcheckpoints`, `scripts/ezlibs-scripts/utils/eztiledutils`

Net event subscriptions: `player_join`, `player_area_transfer`, `player_disconnect`

Net API references: `animate_bot`, `create_bot`, `exclude_object_for_player`, `get_object_by_id`, `get_player_area`, `get_player_position`, `is_player`, `is_player_input_locked`, `list_players`, `move_player_camera`, `on`, `provide_asset`, `track_with_player_camera`, `unlock_player_camera`

> Static source scan: 1980 lines, SHA-256 prefix `52fc32184feaabed`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
