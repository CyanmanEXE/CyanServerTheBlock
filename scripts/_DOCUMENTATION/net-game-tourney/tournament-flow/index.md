# 📄 `scripts/net-game-tourney/tournament-flow.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../net-game-tourney/tournament-flow.lua)

## Series execution

Actual PvP, NPC encounters and simulated NPC contests use the [match rules](../match-rules/index.md) maximum. Best-of plays its entire initial batch before awarding a winner; a tied score triggers the odd deciding battle. Every real fight starts a fresh timeout. Forced PvP HP applies the selected amount to both players and restores original HP/max HP on completion. Existing individual timeout result policy is unchanged.

## Source-declared functions

| Line | Signature |
|---:|---|
| 10 | `async(fn)` |
| 15 | `await(value)` |
| 26 | `for_each_viewer(tournament, callback)` |
| 51 | `viewer_is_in_active_match(tournament, player_id)` |
| 65 | `participant_for_player(tournament, player_id)` |
| 74 | `open_board_for_player(player_id, tournament)` |
| 115 | `TournamentFlow.close_board_for_player(player_id, keep_locked)` |
| 156 | `TournamentFlow.show_board_to_all(tournament_id)` |
| 174 | `TournamentFlow.hide_board_from_all(tournament_id, keep_locked)` |
| 197 | `close_live_boards_for_tournament(tournament_id)` |
| 211 | `message_viewers(tournament, message)` |
| 217 | `round_key(round)` |
| 223 | `await_with_timeout(promise, timeout_seconds)` |
| 260 | `enemy_survived(stats)` |
| 272 | `stats_says_player_won_encounter(stats)` |
| 293 | `get_hp_state(player_id)` |
| 313 | `restore_hp(player_id, state)` |
| 330 | `force_pvp_hp(player_id, hp)` |
| 335 | `tournament_should_force_pvp_hp(tournament)` |
| 344 | `wait_until_players_ready(player_ids)` |
| 367 | `close_board_if_open(player_id)` |
| 376 | `run_player_vs_player(tournament, match)` |
| 407 | `cleanup()` |
| 471 | `run_player_vs_npc(tournament, player, npc)` |
| 484 | `cleanup()` |
| 527 | `TournamentFlow.resolve_npc_battle(tournament_id, round, match_index, match)` |
| 561 | `TournamentFlow.start_player_battle(tournament_id, round, match_index, match)` |
| 606 | `match_should_show_battle_progress(match, tournament)` |
| 613 | `TournamentFlow.run_round_battles(tournament_id, round)` |
| 672 | `current_viewer_jobs(tournament, fn)` |
| 685 | `TournamentFlow.squash_winner_before_move(tournament_id, round, match_index)` |
| 712 | `TournamentFlow.unsquash_winner_after_move(tournament_id, round, match_index)` |
| 740 | `TournamentFlow.greyscale_specific_loser(tournament_id, round, match_index)` |
| 758 | `TournamentFlow.move_winner_for_match(tournament_id, round, match_index)` |
| 806 | `TournamentFlow.spawn_progress_bar_for_match(tournament_id, round, match_index)` |
| 832 | `TournamentFlow.remove_progress_bar_overlays(overlays)` |
| 844 | `TournamentFlow.process_round_one_by_one(tournament_id, round)` |
| 911 | `TournamentFlow.announce_champion(tournament_id)` |
| 931 | `TournamentFlow.run_tournament(tournament_id)` |
| 998 | `TournamentFlow.handle_player_disconnect(player_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/player-interface/main`, `scripts/net-game-tourney/tournament-constants`, `scripts/net-game-tourney/tournament-core`, `scripts/net-game-tourney/tournament-ui`, `scripts/net-game-tourney/tournament-state`, `scripts/net-game-tourney/host-settings`, `scripts/net-game-tourney/match-rules`

Net event subscriptions: None

Net API references: `get_area_custom_property`, `get_player_area`, `get_player_health`, `get_player_max_health`, `is_player`, `is_player_battling`, `message_player`, `play_sound_for_player`, `set_player_health`, `set_player_max_health`

> Static source scan: 1007 lines, SHA-256 prefix `ef74cb61bbc4c6d7`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
