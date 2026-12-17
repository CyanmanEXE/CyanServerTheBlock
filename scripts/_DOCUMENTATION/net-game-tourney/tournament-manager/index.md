# 📄 `scripts/net-game-tourney/tournament-manager.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../net-game-tourney/tournament-manager.lua)

## Host settings API

`set_host_setting(area_id, object_id, pid, key, value)` validates host, board, waiting state and setting. Keys include match_format (single/best_of/first_to), best_of (1,3,5,7,9), first_to (2–5), pvp_hp (100–3000 in 100 steps, false for current HP), force_pvp_hp (boolean), allowed_npc_ids (array of exact catalog IDs), battle_timeout_seconds, theme and title_banner_key. Setting a count selects its match format. Setting pvp_hp enables forcing for human fighters in PvP and NPC encounters; false disables it; nil restores board default. Nil on other keys clears the override. `reset_host_settings(area_id, object_id, pid)` clears all overrides. Returns true or false/reason.

`get_queue(area_id, object_id).effective_settings` returns resolved rules; `lobby.settings` holds overrides. Launch validates the NPC pool before taking the roster and uses only selected NPCs, without duplicates. If insufficient, reports the number of additional NPCs needed, matching the live selector. Settings become immutable in the launch config. See [board menu](../BOARD_MENU.md).

## Source-declared functions

| Line | Signature |
|---:|---|
| 13 | `async(fn)` |
| 18 | `await(value)` |
| 43 | `board_key(area_id, object_id)` |
| 47 | `to_bool_or(value, fallback)` |
| 57 | `clamp_int(value, fallback, min_value, max_value)` |
| 64 | `is_scheduled_based(board_type)` |
| 70 | `should_auto_start_on_full(board_type)` |
| 77 | `apply_board_properties(queue, object)` |
| 187 | `get_or_create_queue(area_id, object_id, object)` |
| 217 | `get_queue_schedule_period(queue)` |
| 223 | `get_queue_schedule_times(queue, now)` |
| 272 | `seconds_until_next_scheduled_tournament(queue)` |
| 278 | `tournament_registration_is_open(queue)` |
| 289 | `format_duration(seconds)` |
| 301 | `lobby_for(queue)` |
| 305 | `effective_settings(queue, lobby)` |
| 310 | `can_edit_settings(queue, pid)` |
| 318 | `TournamentManager.set_host_setting(area_id, object_id, pid, key, value)` |
| 337 | `TournamentManager.reset_host_settings(area_id, object_id, pid)` |
| 343 | `waiting_registration(pid,role)` |
| 349 | `remove_registration(pid,role,quiet)` |
| 358 | `remove_player_from_queue(pid,quiet)` |
| 359 | `remove_waiting_spectator(pid,quiet)` |
| 360 | `prune_busy_queue_participants(queue)` |
| 372 | `message_queue(queue, message)` |
| 388 | `queue_summary(queue)` |
| 408 | `grant_winner_rewards(tournament, champion)` |
| 435 | `finish_queue_tournament(queue_key, tournament_id, champion, error_reason)` |
| 465 | `create_tournament_from_queue(queue, automatic)` |
| 487 | `failed(message,tournament_id)` |
| 556 | `tournament.config.on_complete(id, champion, error_reason)` |
| 573 | `start_queue_tournament(queue, automatic)` |
| 592 | `add_player_to_queue(queue,player_id)` |
| 617 | `add_waiting_spectator(queue,player_id)` |
| 623 | `run_scheduled_start(queue)` |
| 639 | `update_scheduler()` |
| 688 | `scan_tournament_boards()` |
| 705 | `spectate_active_tournament(queue, player_id)` |
| 748 | `TournamentManager.handle_board_interaction(player_id, board_object, area_id)` |
| 753 | `current_interaction()` |
| 756 | `done()` |
| 767 | `still_current()` |
| 773 | `rows()` |
| 797 | `action(id,text)` |
| 823 | `open_settings()` |
| 824 | `waiting()` |
| 828 | `editable()` |
| 919 | `TournamentManager.handle_player_disconnect(player_id)` |
| 934 | `TournamentManager.cleanup_orphaned_tournaments()` |
| 943 | `TournamentManager.cleanup_expired_queues()` |
| 950 | `TournamentManager.handle_battle_result(player_id, battle_data)` |
| 956 | `TournamentManager.configure(values)` |
| 962 | `TournamentManager.scan_tournament_boards()` |
| 966 | `TournamentManager.get_queue(area_id, object_id)` |
| 976 | `TournamentManager.init()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/net-game-tourney/tournament-core`, `scripts/net-game-tourney/tournament-flow`, `scripts/net-game-tourney/tournament-ui`, `scripts/net-game-tourney/tournament-npcs`, `scripts/net-game-tourney/tournament-state`, `scripts/ezlibs-scripts/ezlobby`, `scripts/net-game-tourney/match-rules`, `scripts/net-game-tourney/host-settings`, `scripts/net-game-tourney/board-menu`

Net event subscriptions: `tick`

Net API references: `get_object_by_id`, `get_player_area`, `get_player_money`, `get_player_mugshot`, `get_player_name`, `is_player`, `list_areas`, `list_objects`, `message_player`, `on`, `set_player_money`

> Static source scan: 989 lines, SHA-256 prefix `36613edbe1bb84a3`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
