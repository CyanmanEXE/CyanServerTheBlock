# 📄 `scripts/ezlibs-custom/footbomb/main.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../ezlibs-custom/footbomb/main.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 63 | `log(message)` |
| 68 | `async(p)` |
| 72 | `await(v)` |
| 80 | `get_footbomb_animation(path)` |
| 133 | `ensure_round_events(instance_id)` |
| 143 | `get_round_events(instance_id)` |
| 148 | `destroy_round_events(instance_id)` |
| 210 | `run_direction_mapping_test()` |
| 242 | `draw_confirm_prompt(player_id, text_id)` |
| 257 | `hide_role_text(player_id, rep)` |
| 272 | `build_role_panel(player_id, rep, role)` |
| 292 | `make_icon_child()` |
| 357 | `draw_role_text(player_id, rep, role)` |
| 409 | `begin_role_text_suppression(player_id)` |
| 424 | `end_role_text_suppression(player_id, rep)` |
| 439 | `await_player_message(player_id, ...)` |
| 446 | `await_player_quiz(player_id, ...)` |
| 453 | `draw_navi_name(player_id, rep, name)` |
| 464 | `as_string(value, fallback)` |
| 469 | `as_number(value, fallback)` |
| 483 | `get_area_role(area_id)` |
| 488 | `FootBomb.get_area_role(area_id)` |
| 491 | `FootBomb.get_area_diagnostic(area_id)` |
| 495 | `ensure_area_refs(area_id)` |
| 500 | `create_ref_npc(area_id, object)` |
| 546 | `register_footbomb_referee(area_id, object)` |
| 558 | `player_is_available(player_id)` |
| 571 | `find_named_spawn_points(area_id)` |
| 628 | `safe_remove_bot(bot_id)` |
| 632 | `set_bot_animation_state(bot_id, animation_state, should_loop)` |
| 643 | `ensure_bot_direction(bot, direction)` |
| 659 | `cancel_hold(bot, reason)` |
| 668 | `create_match_bots(instance, spawn_points, vs_npc)` |
| 723 | `provide_match_assets(player_id)` |
| 726 | `provide(path)` |
| 765 | `transfer_match_players(instance, player_ids, spawn_points)` |
| 798 | `remove_instance_bots(instance_id)` |
| 816 | `cleanup_empty_instance(instance)` |
| 844 | `server_asset_file_exists(path)` |
| 856 | `provide_instance_asset(area_id, path)` |
| 883 | `read_png_dimensions(path)` |
| 897 | `u32(offset)` |
| 909 | `validate_animation_states(path, required_states, label, texture_path)` |
| 996 | `provide_instance_bot_assets(area_id)` |
| 998 | `add(path)` |
| 1065 | `provide_source_area_assets(area_id, reason)` |
| 1103 | `make_instance(roster, source_area_id, object, mode, rules)` |
| 1190 | `move_player_off_map(player_id, area_id)` |
| 1213 | `hide_bomb_selector_ui(player_id, rep)` |
| 1226 | `direction_cursor_id(rep, direction)` |
| 1233 | `draw_direction_cursor(player_id, rep, direction, y)` |
| 1260 | `show_direction_selector_ui(player_id, rep)` |
| 1270 | `hide_direction_selector_ui(player_id, rep)` |
| 1282 | `update_direction_selector_bob(player_id, rep)` |
| 1298 | `hide_selector_ui(player_id, rep)` |
| 1312 | `show_bomb_selector_ui(player_id, rep)` |
| 1349 | `show_selector_ui(player_id, rep)` |
| 1380 | `remove_representation(player_id)` |
| 1404 | `setup_player_representation(player_id, instance, bot_record)` |
| 1543 | `setup_representations_for_match(instance, player_ids, bots)` |
| 1553 | `launch_match(roster, source_area_id, object, mode)` |
| 1569 | `all_arrived()` |
| 1591 | `return_present()` |
| 1619 | `launch_npc_match(player_id, source_area_id, object, npc, rules)` |
| 1638 | `cycle_player_skin(player_id, direction)` |
| 1728 | `cycle_bomb_skin(player_id, direction)` |
| 1742 | `fade_player_to_black(player_id)` |
| 1755 | `fade_player_to_white(player_id)` |
| 1768 | `fade_player_in(player_id)` |
| 1781 | `focus_player_camera_for_round(player_id, instance_id)` |
| 1807 | `position_bots_for_round(instance_id)` |
| 1841 | `spawn_bomb_bot_for_round(instance_id, human_reps)` |
| 1947 | `set_defender_animation_for_round(instance_id, animation_state, phase)` |
| 1986 | `set_kicker_pose_for_round(instance_id)` |
| 2017 | `apply_round_role_poses(instance_id, phase)` |
| 2039 | `reassert_round_start_poses(instance_id)` |
| 2073 | `prime_round_bot_animations(instance_id)` |
| 2130 | `draw_scoreboard_mug(player_id, rep, bot, ui_id, x)` |
| 2151 | `draw_scoreboard_for_player(player_id, rep, bots)` |
| 2180 | `measure_score(text)` |
| 2205 | `draw_score_number(text_id, score_text, x, y, slot)` |
| 2233 | `update_scoreboard(instance_id)` |
| 2243 | `hide_scoreboard_for_player(player_id, rep)` |
| 2252 | `hide_scoreboard_for_instance(instance_id)` |
| 2260 | `play_sound_for_instance(instance_id, sound_path, reason)` |
| 2288 | `result_tile_dimensions(bot)` |
| 2306 | `move_bot_smoothly(bot, target, speed, phase, animation_state, duration_override)` |
| 2412 | `set_result_animation(bot, animation_state, direction, phase, should_loop)` |
| 2426 | `hold_pose_for(bot, state, direction, hold_seconds, phase, should_loop)` |
| 2480 | `award_round_point(instance_id, kicker, defender, winner)` |
| 2499 | `evaluate_match_point(bots, instance_id)` |
| 2587 | `complete_match_and_return(instance_id)` |
| 2682 | `get_animation_state_duration(bot, state_name)` |
| 2700 | `get_animation_movement_end(bot, state_name)` |
| 2725 | `defender_jump_position_at(start_position, target_position, ratio, movement_speed)` |
| 2757 | `move_defender_jump_arc(bot, target, duration, phase)` |
| 2831 | `animation_frame_at_elapsed(animation, state_name, elapsed)` |
| 2852 | `get_navi_ball_point_offset(bot, state_name, elapsed, child_z)` |
| 2946 | `read_bot_position(bot)` |
| 2972 | `ensure_role_events(instance_id)` |
| 2986 | `destroy_role_events(instance_id)` |
| 2996 | `emit_async(instance_id, role, event, ...)` |
| 3024 | `subscribe_kicker_handlers(bot, emitter, on)` |
| 3037 | `run()` |
| 3087 | `subscribe_defender_handlers(bot, emitter, on)` |
| 3104 | `run()` |
| 3228 | `subscribe_bomb_handlers(bot, emitter, on)` |
| 3239 | `assign_bot_role(bot, new_role, instance_id)` |
| 3250 | `on(emitter, event, fn)` |
| 3273 | `move_bot_follow_keyframe(bot, position, phase, duration)` |
| 3344 | `defender_position_at(t)` |
| 3447 | `resolve_round_winner(instance_id)` |
| 3699 | `launch_ball_event()` |
| 3736 | `mark_response_actor_done(actor, success)` |
| 3973 | `refill_npc_direction_bag(bot)` |
| 3988 | `draw_npc_direction(bot)` |
| 3996 | `finish_direction_selection_if_ready(instance_id)` |
| 4043 | `start_direction_selection(instance_id, human_reps)` |
| 4086 | `begin_next_round(instance_id)` |
| 4178 | `confirm_direction_selection(player_id, rep)` |
| 4281 | `try_begin_match(instance_id)` |
| 4391 | `confirm_bomb_selection(player_id, rep)` |
| 4412 | `confirm_navi_selection(player_id, rep)` |
| 4427 | `representation_is_current()` |
| 4473 | `referee_key(area_id,reference)` |
| 4478 | `join_waiting_match(player_id,source_area_id,reference)` |
| 4517 | `referee_interaction_current(player_id, area_id)` |
| 4522 | `explain_footbomb(player_id, area_id, npc)` |
| 4538 | `begin_interaction(player_id, area_id, reference)` |
| 4556 | `is_current()` |
| 4626 | `FootBomb.handle_player_join(player_id)` |
| 4634 | `FootBomb.handle_actor_interaction(player_id, actor_id, button)` |
| 4646 | `FootBomb.handle_player_transfer(player_id)` |
| 4675 | `FootBomb.handle_player_disconnect(player_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/player-interface/main`, `scripts/logger/logger`, `scripts/ezlibs-scripts/object_registry`, `scripts/ezlibs-scripts/ezmapinstance`, `scripts/ezlibs-scripts/ezlobby`, `scripts/ezlibs-scripts/ezparty`, `scripts/net-games/main`, `scripts/net-games/ui-safe`, `scripts/ezlibs-scripts/ezexplosions`, `scripts/displayer/text-layout`, `scripts/boom/main`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/ezemitter`, `scripts/ezlibs-custom/footbomb/constants`, `scripts/ezlibs-custom/footbomb/referee_menu`, `scripts/ezlibs-custom/footbomb/animation_states`, `scripts/ezlibs-custom/footbomb/navi_options`, `scripts/ezlibs-custom/footbomb/bomb_options`, `scripts/world-attachment`, `scripts/ezlibs-custom/footbomb/result_timeline`, `scripts/ezlibs-custom/footbomb/sfx_driver`, `scripts/displayer/displayer`, `scripts/ezlibs-custom/footbomb/state`, `scripts/ezlibs-custom/footbomb/animation_diagnostics`, `scripts/ezlibs-custom/footbomb/area_observer`

Net event subscriptions: `tick`

Net API references: `animate_bot`, `animate_bot_properties`, `create_bot`, `fade_player_camera`, `get_bot_area`, `get_bot_position`, `get_object_by_id`, `get_player_area`, `get_tile_height`, `get_tile_width`, `is_player`, `list_objects`, `message_player`, `move_bot`, `move_player`, `move_player_camera`, `on`, `play_sound_for_player`, `player_draw_sprite`, `provide_asset`, `provide_asset_for_player`, `remove_bot`, `set_bot_avatar`, `set_bot_direction`, `transfer_player`, `unlock_player_camera`

> Static source scan: 4792 lines, SHA-256 prefix `e01c2d9cf6461c49`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
