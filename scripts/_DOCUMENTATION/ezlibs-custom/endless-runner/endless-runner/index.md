# 📄 `scripts/ezlibs-custom/endless-runner/endless-runner.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../ezlibs-custom/endless-runner/endless-runner.lua)

## Solo entry

Runner uses EzLobby.start_solo with link_party=true; the shared service resolves compatible parties and removes incompatible membership after successful admission. Explicit entry replaces an independent waiting registration for another activity; the automatic area watcher passes switch_activity=false, so it cannot steal players from other parties or queues. Active/launching sessions and linked readiness remain protected. Runner battles pass their exact active reservation to EzEncounters.

## Source-declared functions

| Line | Signature |
|---:|---|
| 83 | `runner_checkpoint(player_id, stage, fields)` |
| 189 | `log_for(player_id, message)` |
| 229 | `clear_log_for(player_id)` |
| 238 | `emit_bus(event_name, payload)` |
| 284 | `ensure_input_locked(player_id, runner, reason)` |
| 299 | `get(pid)` |
| 306 | `set(pid, hp)` |
| 312 | `get_max(pid)` |
| 319 | `set_max(pid, hp)` |
| 331 | `find_object_by_type(area_id, type_name)` |
| 339 | `find_object_by_name(area_id, name)` |
| 347 | `find_object_by_id(area_id, object_id)` |
| 384 | `return_tile_has_terrain(area_id, x, y, z)` |
| 391 | `return_tile_overlaps_warp(x, y, z, objects)` |
| 419 | `choose_runner_return_position(area_id, origin_pos, entry_warp_id)` |
| 488 | `is_choice_waypoint(obj)` |
| 499 | `resolve_object_ref(ref_str, runner)` |
| 522 | `extract_encounter_list(props)` |
| 548 | `extract_choice_options(waypoint, area_id)` |
| 582 | `seamless_warp(player_id, target_area_id, x, y, z)` |
| 603 | `try_position_only(player_id, x, y, z)` |
| 614 | `exclude_bot_from_other_players(bot_id, owner_player_id)` |
| 624 | `wait_for_spawn(area_id, max_ticks)` |
| 634 | `camera_follow_actor(player_id, actor_id)` |
| 642 | `connected_player_area(player_id)` |
| 651 | `camera_follow_player(player_id)` |
| 662 | `fade_to_black(player_id)` |
| 668 | `fade_to_clear(player_id)` |
| 678 | `defend_camera_for(player_id, runner, ticks)` |
| 718 | `runner_apply_hp(runner, new_hp)` |
| 736 | `runner_heal(runner, amount)` |
| 745 | `emit_choice_event(event_name, runner, extra)` |
| 767 | `choice_ui_id(player_id, kind, index)` |
| 775 | `measure_text_width(text, font, scale)` |
| 785 | `draw_cursor_at(player_id, cursor_id, x, y, scale)` |
| 794 | `draw_text_centered(player_id, text_id, text, y, scale)` |
| 802 | `cursor_centered_x(scale)` |
| 807 | `render_choice_ui(runner)` |
| 830 | `render_selected_cursor(runner)` |
| 844 | `cleanup_choice_ui(runner)` |
| 873 | `claim_choice_input(runner)` |
| 910 | `release_choice_input(runner)` |
| 929 | `begin_choice(runner, waypoint_id)` |
| 1014 | `handle_choice_action(runner, action)` |
| 1048 | `resolve_choice(runner, index, reason)` |
| 1216 | `get_floor_def(runner, index)` |
| 1221 | `current_floor(runner)` |
| 1226 | `update_instance_metadata(runner)` |
| 1250 | `normalize_encounter_section(value)` |
| 1263 | `runner_encounter_section(runner, trigger_obj)` |
| 1289 | `load_runner_encounter_table(runner)` |
| 1315 | `pick_weighted_encounter(options)` |
| 1340 | `select_runner_encounter(runner, trigger_obj, trigger_id, encounter_names, pick_mode)` |
| 1398 | `award_runner_monies(runner, raw_amount, source, encounter_name)` |
| 1435 | `apply_floor_rewards(runner, floor_def)` |
| 1460 | `remove_runner_instance(instance_id)` |
| 1495 | `make_on_path_complete(runner, record)` |
| 1523 | `advance_floor(player_id, options)` |
| 1809 | `EndlessRunner.advance_floor(player_id)` |
| 1825 | `runner_uses_minimal_package(definition)` |
| 1838 | `default_encounter_starter(player_id, encounter_name, trigger_obj, runtime_data)` |
| 1918 | `EndlessRunner.start_encounter(player_id, encounter_name, trigger_obj, encounter_section)` |
| 2108 | `register_warp_trigger(runner, trigger_obj)` |
| 2167 | `register_encounter_trigger(runner, trigger_obj, is_ellipse)` |
| 2238 | `unregister_runner_triggers(runner)` |
| 2266 | `do_enter(player_id, base_area_id, options, roster)` |
| 2315 | `fail(msg)` |
| 2591 | `EndlessRunner.enter(player_id, base_area_id, options)` |
| 2633 | `EndlessRunner.stop(player_id, options)` |
| 2789 | `EndlessRunner.is_active(player_id)` |
| 2794 | `EndlessRunner.get(player_id)` |
| 2800 | `EndlessRunner.list()` |
| 2808 | `EndlessRunner.get_state(player_id)` |
| 2827 | `EndlessRunner.get_hp(player_id)` |
| 2833 | `EndlessRunner.set_hp(player_id, hp)` |
| 2839 | `EndlessRunner.heal(player_id, amount)` |
| 2850 | `EndlessRunner.pause_bot(player_id)` |
| 2867 | `EndlessRunner.resume_bot(player_id)` |
| 2882 | `EndlessRunner.choose_option(player_id, index)` |
| 2892 | `EndlessRunner.cancel_choice(player_id)` |
| 2899 | `EndlessRunner.get_choice_state(player_id)` |
| 2908 | `pick(...)` |
| 2916 | `EndlessRunner.handle_custom_warp(event, options)` |
| 2966 | `EndlessRunner.register_custom_warp(wire_fn, options)` |
| 2970 | `handler(event)` |
| 2982 | `normalize_watch_targets(base_area_ids)` |
| 2999 | `EndlessRunner.watch_areas(base_area_ids, options)` |
| 3044 | `EndlessRunner.setup(options)` |
| 3047 | `registered(id)` |
| 3109 | `EndlessRunner.dump_net_functions(filter)` |
| 3127 | `EndlessRunner.diagnose(player_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/player-interface/main`, `scripts/ezlibs-scripts/ezmapinstance`, `scripts/ezlibs-scripts/ezlobby`, `scripts/ezlibs-scripts/ezparty`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/eznpcs/eznpcs`, `scripts/ezlibs-scripts/eztriggers/ezbottriggers`, `scripts/avatar_registry/main`, `scripts/logger/logger`

Net event subscriptions: `tick`, `player_disconnect`, `battle_exit`

Net API references: `exclude_actor_for_player`, `fade_player_camera`, `get_area_name`, `get_object_by_id`, `get_player_area`, `get_player_health`, `get_player_max_health`, `get_player_money`, `get_player_position`, `get_tile`, `is_player_battling`, `list_areas`, `list_objects`, `list_players`, `move_bot`, `on`, `play_sound_for_player`, `provide_asset`, `set_player_health`, `set_player_max_health`, `track_with_player_camera`, `transfer_player`, `unlock_player_camera`

> Static source scan: 3199 lines, SHA-256 prefix `417605dc14e2afb9`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
