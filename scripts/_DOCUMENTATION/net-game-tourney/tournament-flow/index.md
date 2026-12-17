# 📄 `scripts/net-game-tourney/tournament-flow.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../net-game-tourney/tournament-flow.lua)

## Series execution

Actual PvP, NPC encounters and simulated NPC contests use the [match rules](../match-rules/index.md) maximum. Best-of plays its entire initial batch before awarding a winner; a tied score triggers the odd deciding battle. Every real fight starts a fresh timeout. Battle HP applies the selected amount to all human fighters, whether in PvP or a player-versus-NPC encounter. NPC health is untouched. Shared helpers snapshot and temporarily override current/max HP, restore after completion or failed initiation, and skip the override if a restorable HP snapshot is unavailable. Current HP mode neither overrides nor restores health. A timed-out fight retains the temporary HP until the underlying encounter completion callback; the existing individual timeout outcome policies are unchanged.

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
| 332 | `tournament_battle_hp(tournament)` |
| 345 | `apply_battle_hp(player_id,hp)` |
| 363 | `wait_until_players_ready(player_ids)` |
| 386 | `close_board_if_open(player_id)` |
| 395 | `run_player_vs_player(tournament, match)` |
| 419 | `cleanup()` |
| 488 | `run_player_vs_npc(tournament, player, npc)` |
| 502 | `cleanup()` |
| 551 | `TournamentFlow.resolve_npc_battle(tournament_id, round, match_index, match)` |
| 585 | `TournamentFlow.start_player_battle(tournament_id, round, match_index, match)` |
| 630 | `match_should_show_battle_progress(match, tournament)` |
| 637 | `TournamentFlow.run_round_battles(tournament_id, round)` |
| 696 | `current_viewer_jobs(tournament, fn)` |
| 709 | `TournamentFlow.squash_winner_before_move(tournament_id, round, match_index)` |
| 736 | `TournamentFlow.unsquash_winner_after_move(tournament_id, round, match_index)` |
| 764 | `TournamentFlow.greyscale_specific_loser(tournament_id, round, match_index)` |
| 782 | `TournamentFlow.move_winner_for_match(tournament_id, round, match_index)` |
| 830 | `TournamentFlow.spawn_progress_bar_for_match(tournament_id, round, match_index)` |
| 856 | `TournamentFlow.remove_progress_bar_overlays(overlays)` |
| 868 | `TournamentFlow.process_round_one_by_one(tournament_id, round)` |
| 935 | `TournamentFlow.announce_champion(tournament_id)` |
| 955 | `TournamentFlow.run_tournament(tournament_id)` |
| 1022 | `TournamentFlow.handle_player_disconnect(player_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/player-interface/main`, `scripts/net-game-tourney/tournament-constants`, `scripts/net-game-tourney/tournament-core`, `scripts/net-game-tourney/tournament-ui`, `scripts/net-game-tourney/tournament-state`, `scripts/net-game-tourney/host-settings`, `scripts/net-game-tourney/match-rules`

Net event subscriptions: None

Net API references: `get_area_custom_property`, `get_player_area`, `get_player_health`, `get_player_max_health`, `is_player`, `is_player_battling`, `message_player`, `play_sound_for_player`, `set_player_health`, `set_player_max_health`

> Static source scan: 1031 lines, SHA-256 prefix `175236845b42c890`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
