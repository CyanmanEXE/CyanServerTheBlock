# 📄 `scripts/net-game-tourney/tournament-flow.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../net-game-tourney/tournament-flow.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 10 | `async(fn)` |
| 15 | `await(value)` |
| 25 | `for_each_viewer(tournament, callback)` |
| 50 | `viewer_is_in_active_match(tournament, player_id)` |
| 64 | `participant_for_player(tournament, player_id)` |
| 73 | `open_board_for_player(player_id, tournament)` |
| 114 | `TournamentFlow.close_board_for_player(player_id, keep_locked)` |
| 155 | `TournamentFlow.show_board_to_all(tournament_id)` |
| 173 | `TournamentFlow.hide_board_from_all(tournament_id, keep_locked)` |
| 196 | `close_live_boards_for_tournament(tournament_id)` |
| 210 | `message_viewers(tournament, message)` |
| 216 | `round_key(round)` |
| 222 | `await_with_timeout(promise, timeout_seconds)` |
| 259 | `enemy_survived(stats)` |
| 271 | `stats_says_player_won_encounter(stats)` |
| 292 | `get_hp_state(player_id)` |
| 312 | `restore_hp(player_id, state)` |
| 329 | `force_pvp_hp(player_id)` |
| 334 | `tournament_should_force_pvp_hp(tournament)` |
| 343 | `wait_until_players_ready(player_ids)` |
| 366 | `close_board_if_open(player_id)` |
| 375 | `run_player_vs_player(tournament, match)` |
| 404 | `cleanup()` |
| 468 | `run_player_vs_npc(tournament, player, npc)` |
| 481 | `cleanup()` |
| 524 | `TournamentFlow.resolve_npc_battle(tournament_id, round, match_index, match)` |
| 557 | `TournamentFlow.start_player_battle(tournament_id, round, match_index, match)` |
| 603 | `match_should_show_battle_progress(match, tournament)` |
| 610 | `TournamentFlow.run_round_battles(tournament_id, round)` |
| 669 | `current_viewer_jobs(tournament, fn)` |
| 682 | `TournamentFlow.squash_winner_before_move(tournament_id, round, match_index)` |
| 709 | `TournamentFlow.unsquash_winner_after_move(tournament_id, round, match_index)` |
| 737 | `TournamentFlow.greyscale_specific_loser(tournament_id, round, match_index)` |
| 755 | `TournamentFlow.move_winner_for_match(tournament_id, round, match_index)` |
| 803 | `TournamentFlow.spawn_progress_bar_for_match(tournament_id, round, match_index)` |
| 829 | `TournamentFlow.remove_progress_bar_overlays(overlays)` |
| 841 | `TournamentFlow.process_round_one_by_one(tournament_id, round)` |
| 908 | `TournamentFlow.announce_champion(tournament_id)` |
| 928 | `TournamentFlow.run_tournament(tournament_id)` |
| 995 | `TournamentFlow.handle_player_disconnect(player_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/player-interface/main`, `scripts/net-game-tourney/tournament-constants`, `scripts/net-game-tourney/tournament-core`, `scripts/net-game-tourney/tournament-ui`, `scripts/net-game-tourney/tournament-state`

No literal Net event subscriptions detected.

Net API references: `get_area_custom_property`, `get_player_area`, `get_player_health`, `get_player_max_health`, `is_player`, `is_player_battling`, `message_player`, `play_sound_for_player`, `set_player_health`, `set_player_max_health`

> Static source scan: 1004 lines, SHA-256 prefix `c9f0a830b7ac6f5c`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
