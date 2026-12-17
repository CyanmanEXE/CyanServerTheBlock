# 📄 `scripts/ezlibs-custom/endless-runner/endless-runner.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../ezlibs-custom/endless-runner/endless-runner.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 84 | `runner_checkpoint(player_id, stage, fields)` |
| 190 | `log_for(player_id, message)` |
| 230 | `clear_log_for(player_id)` |
| 239 | `emit_bus(event_name, payload)` |
| 285 | `ensure_input_locked(player_id, runner, reason)` |
| 300 | `get(pid)` |
| 307 | `set(pid, hp)` |
| 313 | `get_max(pid)` |
| 320 | `set_max(pid, hp)` |
| 332 | `find_object_by_type(area_id, type_name)` |
| 340 | `find_object_by_name(area_id, name)` |
| 348 | `find_object_by_id(area_id, object_id)` |
| 385 | `return_tile_has_terrain(area_id, x, y, z)` |
| 392 | `return_tile_overlaps_warp(x, y, z, objects)` |
| 420 | `choose_runner_return_position(area_id, origin_pos, entry_warp_id)` |
| 489 | `is_choice_waypoint(obj)` |
| 500 | `resolve_object_ref(ref_str, runner)` |
| 523 | `extract_encounter_list(props)` |
| 549 | `extract_choice_options(waypoint, area_id)` |
| 583 | `seamless_warp(player_id, target_area_id, x, y, z)` |
| 604 | `try_position_only(player_id, x, y, z)` |
| 615 | `exclude_bot_from_other_players(bot_id, owner_player_id)` |
| 625 | `wait_for_spawn(area_id, max_ticks)` |
| 635 | `camera_follow_actor(player_id, actor_id)` |
| 643 | `connected_player_area(player_id)` |
| 652 | `camera_follow_player(player_id)` |
| 663 | `fade_to_black(player_id)` |
| 669 | `fade_to_clear(player_id)` |
| 679 | `defend_camera_for(player_id, runner, ticks)` |
| 719 | `runner_apply_hp(runner, new_hp)` |
| 737 | `runner_heal(runner, amount)` |
| 746 | `emit_choice_event(event_name, runner, extra)` |
| 768 | `choice_ui_id(player_id, kind, index)` |
| 776 | `measure_text_width(text, font, scale)` |
| 786 | `draw_cursor_at(player_id, cursor_id, x, y, scale)` |
| 795 | `draw_text_centered(player_id, text_id, text, y, scale)` |
| 803 | `cursor_centered_x(scale)` |
| 808 | `render_choice_ui(runner)` |
| 831 | `render_selected_cursor(runner)` |
| 845 | `cleanup_choice_ui(runner)` |
| 874 | `claim_choice_input(runner)` |
| 911 | `release_choice_input(runner)` |
| 930 | `begin_choice(runner, waypoint_id)` |
| 1015 | `handle_choice_action(runner, action)` |
| 1049 | `resolve_choice(runner, index, reason)` |
| 1217 | `get_floor_def(runner, index)` |
| 1222 | `current_floor(runner)` |
| 1227 | `update_instance_metadata(runner)` |
| 1251 | `normalize_encounter_section(value)` |
| 1264 | `runner_encounter_section(runner, trigger_obj)` |
| 1290 | `load_runner_encounter_table(runner)` |
| 1316 | `pick_weighted_encounter(options)` |
| 1341 | `select_runner_encounter(runner, trigger_obj, trigger_id, encounter_names, pick_mode)` |
| 1399 | `award_runner_monies(runner, raw_amount, source, encounter_name)` |
| 1436 | `apply_floor_rewards(runner, floor_def)` |
| 1461 | `remove_runner_instance(instance_id)` |
| 1496 | `make_on_path_complete(runner, record)` |
| 1524 | `advance_floor(player_id, options)` |
| 1810 | `EndlessRunner.advance_floor(player_id)` |
| 1826 | `runner_uses_minimal_package(definition)` |
| 1839 | `default_encounter_starter(player_id, encounter_name, trigger_obj, runtime_data)` |
| 1918 | `EndlessRunner.start_encounter(player_id, encounter_name, trigger_obj, encounter_section)` |
| 2108 | `register_warp_trigger(runner, trigger_obj)` |
| 2167 | `register_encounter_trigger(runner, trigger_obj, is_ellipse)` |
| 2238 | `unregister_runner_triggers(runner)` |
| 2266 | `do_enter(player_id, base_area_id, options, roster)` |
| 2315 | `fail(msg)` |
| 2591 | `EndlessRunner.enter(player_id, base_area_id, options)` |
| 2641 | `EndlessRunner.stop(player_id, options)` |
| 2797 | `EndlessRunner.is_active(player_id)` |
| 2802 | `EndlessRunner.get(player_id)` |
| 2808 | `EndlessRunner.list()` |
| 2816 | `EndlessRunner.get_state(player_id)` |
| 2835 | `EndlessRunner.get_hp(player_id)` |
| 2841 | `EndlessRunner.set_hp(player_id, hp)` |
| 2847 | `EndlessRunner.heal(player_id, amount)` |
| 2858 | `EndlessRunner.pause_bot(player_id)` |
| 2875 | `EndlessRunner.resume_bot(player_id)` |
| 2890 | `EndlessRunner.choose_option(player_id, index)` |
| 2900 | `EndlessRunner.cancel_choice(player_id)` |
| 2907 | `EndlessRunner.get_choice_state(player_id)` |
| 2916 | `pick(...)` |
| 2924 | `EndlessRunner.handle_custom_warp(event, options)` |
| 2974 | `EndlessRunner.register_custom_warp(wire_fn, options)` |
| 2978 | `handler(event)` |
| 2990 | `normalize_watch_targets(base_area_ids)` |
| 3007 | `EndlessRunner.watch_areas(base_area_ids, options)` |
| 3049 | `EndlessRunner.setup(options)` |
| 3052 | `registered(id)` |
| 3114 | `EndlessRunner.dump_net_functions(filter)` |
| 3132 | `EndlessRunner.diagnose(player_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/player-interface/main`, `scripts/ezlibs-scripts/ezmapinstance`, `scripts/ezlibs-scripts/ezlobby`, `scripts/ezlibs-scripts/ezparty`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/eznpcs/eznpcs`, `scripts/ezlibs-scripts/eztriggers/ezbottriggers`, `scripts/avatar_registry/main`, `scripts/logger/logger`

Net event subscriptions: `tick`, `player_disconnect`, `battle_exit`

Net API references: `exclude_actor_for_player`, `fade_player_camera`, `get_area_name`, `get_object_by_id`, `get_player_area`, `get_player_health`, `get_player_max_health`, `get_player_money`, `get_player_position`, `get_tile`, `is_player_battling`, `list_areas`, `list_objects`, `list_players`, `move_bot`, `on`, `play_sound_for_player`, `provide_asset`, `set_player_health`, `set_player_max_health`, `track_with_player_camera`, `transfer_player`, `unlock_player_camera`

> Static source scan: 3198 lines, SHA-256 prefix `e1f3133b60e9ca9c`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
