# 📄 `scripts/ezlibs-custom/footbomb/main.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../ezlibs-custom/footbomb/main.lua)

## Referee admission

Confirmed NPC and player matches use EzLobby.start_solo and EzLobby.open respectively; the service can replace an unrelated independent waiting queue. A solo NPC match does not link a mismatched activity party; it removes that old membership only after successful FootBomb admission. Matching and explicitly linked generic social parties are retained; active games and linked ready checks are protected.

## Source-declared functions

| Line | Signature |
|---:|---|
| 62 | `log(message)` |
| 67 | `async(p)` |
| 71 | `await(v)` |
| 79 | `get_footbomb_animation(path)` |
| 132 | `ensure_round_events(instance_id)` |
| 142 | `get_round_events(instance_id)` |
| 147 | `destroy_round_events(instance_id)` |
| 209 | `run_direction_mapping_test()` |
| 241 | `draw_confirm_prompt(player_id, text_id, text)` |
| 259 | `draw_back_prompt(player_id, text_id)` |
| 274 | `hide_role_text(player_id, rep)` |
| 289 | `build_role_panel(player_id, rep, role)` |
| 309 | `make_icon_child()` |
| 374 | `draw_role_text(player_id, rep, role)` |
| 426 | `begin_role_text_suppression(player_id)` |
| 441 | `end_role_text_suppression(player_id, rep)` |
| 456 | `await_player_message(player_id, ...)` |
| 463 | `await_selector_confirmation(player_id, rep, title)` |
| 471 | `representation_is_current(player_id, rep)` |
| 478 | `draw_navi_name(player_id, rep, name)` |
| 489 | `as_string(value, fallback)` |
| 494 | `as_number(value, fallback)` |
| 508 | `get_area_role(area_id)` |
| 513 | `FootBomb.get_area_role(area_id)` |
| 516 | `FootBomb.get_area_diagnostic(area_id)` |
| 520 | `ensure_area_refs(area_id)` |
| 525 | `create_ref_npc(area_id, object)` |
| 571 | `register_footbomb_referee(area_id, object)` |
| 583 | `player_is_available(player_id)` |
| 596 | `find_named_spawn_points(area_id)` |
| 653 | `safe_remove_bot(bot_id)` |
| 657 | `set_bot_animation_state(bot_id, animation_state, should_loop)` |
| 668 | `ensure_bot_direction(bot, direction)` |
| 684 | `cancel_hold(bot, reason)` |
| 693 | `create_match_bots(instance, spawn_points, vs_npc)` |
| 748 | `provide_match_assets(player_id)` |
| 751 | `provide(path)` |
| 790 | `transfer_match_players(instance, player_ids, spawn_points)` |
| 823 | `remove_instance_bots(instance_id)` |
| 841 | `cleanup_empty_instance(instance)` |
| 869 | `server_asset_file_exists(path)` |
| 881 | `provide_instance_asset(area_id, path)` |
| 908 | `read_png_dimensions(path)` |
| 922 | `u32(offset)` |
| 934 | `validate_animation_states(path, required_states, label, texture_path)` |
| 1021 | `provide_instance_bot_assets(area_id)` |
| 1023 | `add(path)` |
| 1090 | `provide_source_area_assets(area_id, reason)` |
| 1128 | `make_instance(roster, source_area_id, object, mode, rules)` |
| 1215 | `move_player_off_map(player_id, area_id)` |
| 1238 | `hide_bomb_selector_ui(player_id, rep)` |
| 1251 | `direction_cursor_id(rep, direction)` |
| 1258 | `draw_direction_cursor(player_id, rep, direction, y)` |
| 1285 | `show_direction_selector_ui(player_id, rep)` |
| 1295 | `hide_direction_selector_ui(player_id, rep)` |
| 1307 | `update_direction_selector_bob(player_id, rep)` |
| 1323 | `hide_selector_ui(player_id, rep)` |
| 1340 | `show_bomb_selector_ui(player_id, rep)` |
| 1377 | `show_selector_ui(player_id, rep)` |
| 1409 | `remove_representation(player_id)` |
| 1434 | `setup_player_representation(player_id, instance, bot_record)` |
| 1569 | `setup_representations_for_match(instance, player_ids, bots)` |
| 1579 | `launch_match(roster, source_area_id, object, mode)` |
| 1595 | `all_arrived()` |
| 1617 | `return_present()` |
| 1645 | `launch_npc_match(player_id, source_area_id, object, npc, rules)` |
| 1658 | `cycle_player_skin(player_id, direction)` |
| 1748 | `cycle_bomb_skin(player_id, direction)` |
| 1762 | `fade_player_to_black(player_id)` |
| 1775 | `fade_player_to_white(player_id)` |
| 1788 | `fade_player_in(player_id)` |
| 1801 | `focus_player_camera_for_round(player_id, instance_id)` |
| 1827 | `position_bots_for_round(instance_id)` |
| 1861 | `spawn_bomb_bot_for_round(instance_id, human_reps)` |
| 1967 | `set_defender_animation_for_round(instance_id, animation_state, phase)` |
| 2006 | `set_kicker_pose_for_round(instance_id)` |
| 2037 | `apply_round_role_poses(instance_id, phase)` |
| 2059 | `reassert_round_start_poses(instance_id)` |
| 2093 | `prime_round_bot_animations(instance_id)` |
| 2150 | `draw_scoreboard_mug(player_id, rep, bot, ui_id, x)` |
| 2171 | `draw_scoreboard_for_player(player_id, rep, bots)` |
| 2200 | `measure_score(text)` |
| 2225 | `draw_score_number(text_id, score_text, x, y, slot)` |
| 2253 | `update_scoreboard(instance_id)` |
| 2263 | `hide_scoreboard_for_player(player_id, rep)` |
| 2272 | `hide_scoreboard_for_instance(instance_id)` |
| 2280 | `play_sound_for_instance(instance_id, sound_path, reason)` |
| 2308 | `result_tile_dimensions(bot)` |
| 2326 | `move_bot_smoothly(bot, target, speed, phase, animation_state, duration_override)` |
| 2432 | `set_result_animation(bot, animation_state, direction, phase, should_loop)` |
| 2446 | `hold_pose_for(bot, state, direction, hold_seconds, phase, should_loop)` |
| 2500 | `award_round_point(instance_id, kicker, defender, winner)` |
| 2519 | `evaluate_match_point(bots, instance_id)` |
| 2607 | `complete_match_and_return(instance_id)` |
| 2705 | `get_animation_state_duration(bot, state_name)` |
| 2723 | `get_animation_movement_end(bot, state_name)` |
| 2748 | `defender_jump_position_at(start_position, target_position, ratio, movement_speed)` |
| 2780 | `move_defender_jump_arc(bot, target, duration, phase)` |
| 2854 | `animation_frame_at_elapsed(animation, state_name, elapsed)` |
| 2875 | `get_navi_ball_point_offset(bot, state_name, elapsed, child_z)` |
| 2969 | `read_bot_position(bot)` |
| 2995 | `ensure_role_events(instance_id)` |
| 3009 | `destroy_role_events(instance_id)` |
| 3019 | `emit_async(instance_id, role, event, ...)` |
| 3047 | `subscribe_kicker_handlers(bot, emitter, on)` |
| 3060 | `run()` |
| 3110 | `subscribe_defender_handlers(bot, emitter, on)` |
| 3127 | `run()` |
| 3251 | `subscribe_bomb_handlers(bot, emitter, on)` |
| 3262 | `assign_bot_role(bot, new_role, instance_id)` |
| 3273 | `on(emitter, event, fn)` |
| 3296 | `move_bot_follow_keyframe(bot, position, phase, duration)` |
| 3367 | `defender_position_at(t)` |
| 3470 | `resolve_round_winner(instance_id)` |
| 3722 | `launch_ball_event()` |
| 3759 | `mark_response_actor_done(actor, success)` |
| 3996 | `refill_npc_direction_bag(bot)` |
| 4011 | `draw_npc_direction(bot)` |
| 4019 | `finish_direction_selection_if_ready(instance_id)` |
| 4067 | `start_direction_selection(instance_id, human_reps)` |
| 4090 | `begin_next_round(instance_id)` |
| 4181 | `confirm_direction_selection(player_id, rep)` |
| 4225 | `try_begin_match(instance_id)` |
| 4336 | `confirm_bomb_selection(player_id, rep)` |
| 4348 | `back_to_bomb_selection(player_id, rep)` |
| 4360 | `confirm_navi_selection(player_id, rep)` |
| 4394 | `referee_key(area_id,reference)` |
| 4399 | `join_waiting_match(player_id,source_area_id,reference)` |
| 4438 | `referee_interaction_current(player_id, area_id)` |
| 4443 | `explain_footbomb(player_id, area_id, npc)` |
| 4459 | `begin_interaction(player_id, area_id, reference)` |
| 4477 | `is_current()` |
| 4541 | `FootBomb.handle_player_join(player_id)` |
| 4549 | `FootBomb.handle_actor_interaction(player_id, actor_id, button)` |
| 4561 | `FootBomb.handle_player_transfer(player_id)` |
| 4590 | `FootBomb.handle_player_disconnect(player_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/player-interface/main`, `scripts/logger/logger`, `scripts/ezlibs-scripts/object_registry`, `scripts/ezlibs-scripts/ezmapinstance`, `scripts/ezlibs-scripts/ezlobby`, `scripts/net-games/main`, `scripts/net-games/ui-safe`, `scripts/ezlibs-scripts/ezexplosions`, `scripts/displayer/text-layout`, `scripts/ezlibs-custom/footbomb/selector_input`, `scripts/boom/main`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/ezemitter`, `scripts/ezlibs-custom/footbomb/constants`, `scripts/ezlibs-custom/footbomb/referee_menu`, `scripts/ezlibs-custom/footbomb/animation_states`, `scripts/ezlibs-custom/footbomb/navi_options`, `scripts/ezlibs-custom/footbomb/bomb_options`, `scripts/world-attachment`, `scripts/ezlibs-custom/footbomb/result_timeline`, `scripts/ezlibs-custom/footbomb/sfx_driver`, `scripts/displayer/displayer`, `scripts/ezlibs-custom/footbomb/state`, `scripts/ezlibs-custom/footbomb/animation_diagnostics`, `scripts/ezlibs-custom/footbomb/area_observer`

Net event subscriptions: `tick`

Net API references: `animate_bot`, `animate_bot_properties`, `create_bot`, `fade_player_camera`, `get_bot_area`, `get_bot_position`, `get_object_by_id`, `get_player_area`, `get_tile_height`, `get_tile_width`, `is_player`, `list_objects`, `message_player`, `move_bot`, `move_player`, `move_player_camera`, `on`, `play_sound_for_player`, `player_draw_sprite`, `provide_asset`, `provide_asset_for_player`, `remove_bot`, `set_bot_avatar`, `set_bot_direction`, `transfer_player`, `unlock_player_camera`

> Static source scan: 4660 lines, SHA-256 prefix `8094b97eb7f5563c`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
