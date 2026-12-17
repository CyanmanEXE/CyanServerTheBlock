# 📄 `scripts/net-game-tourney/tournament-manager.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../net-game-tourney/tournament-manager.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 11 | `async(fn)` |
| 16 | `await(value)` |
| 41 | `board_key(area_id, object_id)` |
| 45 | `to_bool_or(value, fallback)` |
| 55 | `clamp_int(value, fallback, min_value, max_value)` |
| 62 | `is_scheduled_based(board_type)` |
| 68 | `should_auto_start_on_full(board_type)` |
| 75 | `apply_board_properties(queue, object)` |
| 185 | `get_or_create_queue(area_id, object_id, object)` |
| 215 | `get_queue_schedule_period(queue)` |
| 221 | `get_queue_schedule_times(queue, now)` |
| 270 | `seconds_until_next_scheduled_tournament(queue)` |
| 276 | `tournament_registration_is_open(queue)` |
| 287 | `format_duration(seconds)` |
| 299 | `lobby_for(queue)` |
| 302 | `waiting_registration(pid,role)` |
| 308 | `remove_registration(pid,role,quiet)` |
| 317 | `remove_player_from_queue(pid,quiet)` |
| 318 | `remove_waiting_spectator(pid,quiet)` |
| 319 | `prune_busy_queue_participants(queue)` |
| 331 | `message_queue(queue, message)` |
| 347 | `queue_summary(queue)` |
| 367 | `grant_winner_rewards(tournament, champion)` |
| 394 | `finish_queue_tournament(queue_key, tournament_id, champion, error_reason)` |
| 424 | `create_tournament_from_queue(queue, automatic)` |
| 440 | `failed(message,tournament_id)` |
| 503 | `tournament.config.on_complete(id, champion, error_reason)` |
| 520 | `start_queue_tournament(queue, automatic)` |
| 539 | `add_player_to_queue(queue,player_id)` |
| 556 | `add_waiting_spectator(queue,player_id)` |
| 562 | `run_scheduled_start(queue)` |
| 578 | `update_scheduler()` |
| 627 | `scan_tournament_boards()` |
| 644 | `spectate_active_tournament(queue, player_id)` |
| 687 | `TournamentManager.handle_board_interaction(player_id, board_object, area_id)` |
| 692 | `current_interaction()` |
| 695 | `done()` |
| 706 | `still_current()` |
| 712 | `rows()` |
| 736 | `action(id,text)` |
| 781 | `TournamentManager.handle_player_disconnect(player_id)` |
| 796 | `TournamentManager.cleanup_orphaned_tournaments()` |
| 805 | `TournamentManager.cleanup_expired_queues()` |
| 812 | `TournamentManager.handle_battle_result(player_id, battle_data)` |
| 818 | `TournamentManager.configure(values)` |
| 824 | `TournamentManager.scan_tournament_boards()` |
| 828 | `TournamentManager.get_queue(area_id, object_id)` |
| 837 | `TournamentManager.init()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/net-game-tourney/tournament-core`, `scripts/net-game-tourney/tournament-flow`, `scripts/net-game-tourney/tournament-ui`, `scripts/net-game-tourney/tournament-npcs`, `scripts/net-game-tourney/tournament-state`, `scripts/ezlibs-scripts/ezlobby`, `scripts/net-game-tourney/board-menu`

Net event subscriptions: `tick`

Net API references: `get_object_by_id`, `get_player_area`, `get_player_money`, `get_player_mugshot`, `get_player_name`, `is_player`, `list_areas`, `list_objects`, `message_player`, `on`, `set_player_money`

> Static source scan: 850 lines, SHA-256 prefix `b2dd17027f4875a7`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
