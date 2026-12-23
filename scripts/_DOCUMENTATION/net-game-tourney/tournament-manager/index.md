# 📄 `scripts/net-game-tourney/tournament-manager.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../net-game-tourney/tournament-manager.lua)

## Host settings API

`set_host_setting(area_id, object_id, pid, key, value, keep_format)` validates host, board, waiting state and setting. Keys include match_format (single/best_of/first_to), best_of (1,3,5,7,9), first_to (2–5), pvp_hp (100–3000 in 100 steps, false for current HP), force_pvp_hp (boolean), allowed_npc_ids (array of exact catalog IDs), battle_timeout_seconds, theme, grid_key, bracket_style, topper_style, frame_style, overlay_style, title_banner_key, banner_color and title. See [board appearance](../BOARD_MENU.md#board-appearance) for values. Setting a count normally selects its match format. The inline host menu passes optional `keep_format=true` to adjust the count independently of its separate Match format row; omitted or false retains the existing API behavior. Setting pvp_hp enables forcing for human fighters in PvP and NPC encounters; false disables it; nil restores board default. Nil on other keys clears the override. `reset_host_settings(area_id, object_id, pid)` clears all overrides. Returns true or false/reason.

`get_queue(area_id, object_id).effective_settings` returns resolved rules; `lobby.settings` holds overrides. Launch validates the NPC pool before taking the roster and uses only selected NPCs, without duplicates. If insufficient, reports the number of additional NPCs needed, matching the live selector. Settings become immutable in the launch config. See [board menu](../BOARD_MENU.md).

## Source-declared functions

| Line | Signature |
|---:|---|
| 42 | `board_key(area_id, object_id)` |
| 46 | `to_bool_or(value, fallback)` |
| 56 | `clamp_int(value, fallback, min_value, max_value)` |
| 63 | `is_scheduled_based(board_type)` |
| 69 | `should_auto_start_on_full(board_type)` |
| 76 | `apply_board_properties(queue, object)` |
| 201 | `get_or_create_queue(area_id, object_id, object)` |
| 231 | `get_queue_schedule_period(queue)` |
| 237 | `get_queue_schedule_times(queue, now)` |
| 286 | `seconds_until_next_scheduled_tournament(queue)` |
| 292 | `tournament_registration_is_open(queue)` |
| 303 | `format_duration(seconds)` |
| 315 | `lobby_for(queue)` |
| 319 | `effective_settings(queue, lobby)` |
| 324 | `can_edit_settings(queue, pid)` |
| 332 | `TournamentManager.set_host_setting(area_id, object_id, pid, key, value, keep_format)` |
| 358 | `TournamentManager.reset_host_settings(area_id, object_id, pid)` |
| 364 | `waiting_registration(pid,role)` |
| 370 | `remove_registration(pid,role)` |
| 375 | `remove_player_from_queue(pid)` |
| 376 | `remove_waiting_spectator(pid)` |
| 377 | `prune_busy_queue_participants(queue)` |
| 381 | `grant_winner_rewards(tournament, champion)` |
| 407 | `finish_queue_tournament(queue_key, tournament_id, champion, error_reason)` |
| 433 | `create_tournament_from_queue(queue, automatic)` |
| 455 | `failed(message,tournament_id)` |
| 547 | `start_queue_tournament(queue, automatic)` |
| 566 | `add_player_to_queue(queue,player_id)` |
| 590 | `add_waiting_spectator(queue,player_id)` |
| 595 | `run_scheduled_start(queue)` |
| 611 | `update_scheduler()` |
| 650 | `scan_tournament_boards()` |
| 667 | `spectate_active_tournament(queue, player_id)` |
| 700 | `TournamentManager.handle_board_interaction(player_id, board_object, area_id)` |
| 705 | `current_interaction()` |
| 708 | `done()` |
| 719 | `still_current()` |
| 726 | `can_kick_members()` |
| 731 | `append_notice(out, message)` |
| 742 | `rows()` |
| 751 | `action(id,text)` |
| 782 | `open_settings()` |
| 785 | `waiting()` |
| 789 | `editable()` |
| 793 | `valid()` |
| 797 | `apply(key,value,keep_format)` |
| 803 | `open_npcs(parent)` |
| 913 | `TournamentManager.handle_player_disconnect(player_id)` |
| 919 | `TournamentManager.cleanup_orphaned_tournaments()` |
| 928 | `TournamentManager.cleanup_expired_queues()` |
| 935 | `TournamentManager.handle_battle_result(player_id, battle_data)` |
| 941 | `TournamentManager.configure(values)` |
| 947 | `TournamentManager.scan_tournament_boards()` |
| 951 | `TournamentManager.get_queue(area_id, object_id)` |
| 961 | `TournamentManager.init()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/activityAPI/lobby`, `scripts/ezlibs-scripts/ezparty-menu`, `scripts/net-game-tourney/board-menu`, `scripts/net-game-tourney/host-settings`, `scripts/net-game-tourney/match-rules`, `scripts/net-game-tourney/tournament-core`, `scripts/net-game-tourney/tournament-flow`, `scripts/net-game-tourney/tournament-npcs`, `scripts/net-game-tourney/tournament-state`, `scripts/net-game-tourney/tournament-ui`

Net event subscriptions: `tick`

Net API references: `get_object_by_id`, `get_player_area`, `get_player_money`, `get_player_mugshot`, `get_player_name`, `is_player`, `list_areas`, `list_objects`, `on`, `set_player_money`

> Static source scan: 974 lines, SHA-256 prefix `c9dde0ac3d522a65`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
