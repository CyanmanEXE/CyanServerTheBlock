# 📄 `scripts/net-game-tourney/tournament-flow.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../net-game-tourney/tournament-flow.lua)

## Series execution

Actual PvP, NPC encounters and simulated NPC contests use the [match rules](../match-rules/index.md) maximum. Best-of plays its entire initial batch before awarding a winner; a tied score triggers the odd deciding battle. Every real fight starts a fresh timeout. Battle HP applies the selected amount to all human fighters, whether in PvP or a player-versus-NPC encounter. NPC health is untouched. Shared helpers snapshot and temporarily override current/max HP, restore after completion or failed initiation, and skip the override if a restorable HP snapshot is unavailable. Current HP mode neither overrides nor restores health. A timed-out fight retains the temporary HP until the underlying encounter completion callback; the existing individual timeout outcome policies are unchanged.

## Source-declared functions

| Line | Signature |
|---:|---|
| 11 | `async(fn)` |
| 16 | `await(value)` |
| 27 | `viewer_owns(tournament,pid)` |
| 33 | `for_each_viewer(tournament, callback)` |
| 58 | `viewer_is_in_active_match(tournament, player_id)` |
| 72 | `participant_for_player(tournament, player_id)` |
| 81 | `open_board_for_player(player_id, tournament)` |
| 123 | `TournamentFlow.close_board_for_player(player_id, keep_locked)` |
| 164 | `TournamentFlow.show_board_to_all(tournament_id)` |
| 182 | `TournamentFlow.hide_board_from_all(tournament_id, keep_locked)` |
| 205 | `close_live_boards_for_tournament(tournament_id)` |
| 219 | `round_key(round)` |
| 225 | `await_with_timeout(promise, timeout_seconds)` |
| 262 | `enemy_survived(stats)` |
| 274 | `stats_says_player_won_encounter(stats)` |
| 295 | `get_hp_state(player_id)` |
| 315 | `restore_hp(player_id, state)` |
| 334 | `tournament_battle_hp(tournament)` |
| 347 | `apply_battle_hp(player_id,hp)` |
| 365 | `battle_session(tournament)` |
| 369 | `close_board_if_open(player_id,tournament)` |
| 377 | `restore_if_not_switched(tournament,pid,hp)` |
| 383 | `run_player_vs_player(tournament, match)` |
| 401 | `cleanup()` |
| 480 | `run_player_vs_npc(tournament, player, npc)` |
| 492 | `cleanup()` |
| 543 | `TournamentFlow.resolve_npc_battle(tournament_id, round, match_index, match)` |
| 577 | `TournamentFlow.start_player_battle(tournament_id, round, match_index, match)` |
| 622 | `match_should_show_battle_progress(match, tournament)` |
| 629 | `TournamentFlow.run_round_battles(tournament_id, round)` |
| 688 | `current_viewer_jobs(tournament, fn)` |
| 701 | `TournamentFlow.squash_winner_before_move(tournament_id, round, match_index)` |
| 728 | `TournamentFlow.unsquash_winner_after_move(tournament_id, round, match_index)` |
| 756 | `TournamentFlow.greyscale_specific_loser(tournament_id, round, match_index)` |
| 774 | `TournamentFlow.move_winner_for_match(tournament_id, round, match_index)` |
| 822 | `TournamentFlow.spawn_progress_bar_for_match(tournament_id, round, match_index)` |
| 848 | `TournamentFlow.remove_progress_bar_overlays(overlays)` |
| 860 | `TournamentFlow.process_round_one_by_one(tournament_id, round)` |
| 927 | `TournamentFlow.announce_champion(tournament_id)` |
| 947 | `TournamentFlow.run_tournament(tournament_id)` |
| 1013 | `TournamentFlow.handle_player_disconnect(player_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/player-interface/main`, `scripts/net-game-tourney/tournament-constants`, `scripts/net-game-tourney/tournament-core`, `scripts/net-game-tourney/tournament-ui`, `scripts/net-game-tourney/tournament-state`, `scripts/net-game-tourney/host-settings`, `scripts/net-game-tourney/match-rules`

Net event subscriptions: None

Net API references: `get_area_custom_property`, `get_player_area`, `get_player_health`, `get_player_max_health`, `is_player`, `is_player_battling`, `play_sound_for_player`, `set_player_health`, `set_player_max_health`

> Static source scan: 1024 lines, SHA-256 prefix `ad469a88dfd2d8e0`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
