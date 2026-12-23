# 📄 `scripts/net-game-tourney/tournament-flow.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../net-game-tourney/tournament-flow.lua)

## Series execution

Actual PvP, NPC encounters and simulated NPC contests use the [match rules](../match-rules/index.md) maximum. Best-of plays its entire initial batch before awarding a winner; a tied score triggers the odd deciding battle. Every real fight starts a fresh timeout. Battle HP applies the selected amount to all human fighters, whether in PvP or a player-versus-NPC encounter. NPC health is untouched. Shared helpers snapshot and temporarily override current/max HP, restore after completion or failed initiation, and skip the override if a restorable HP snapshot is unavailable. Current HP mode neither overrides nor restores health. A timed-out fight retains the temporary HP until the underlying encounter completion callback; the existing individual timeout outcome policies are unchanged.

Before each fight, potential match-winning human participants are recalculated using the match rules. Opt-in reward registration occurs only for those participants. NPC encounter payloads hide results unless a qualifying registration succeeds. Native PvP presentation is unchanged. See [Battle rewards](../BATTLE_REWARDS.md).

## Source-declared functions

| Line | Signature |
|---:|---|
| 28 | `viewer_owns(tournament,pid)` |
| 34 | `for_each_viewer(tournament, callback)` |
| 59 | `viewer_is_in_active_match(tournament, player_id)` |
| 73 | `participant_for_player(tournament, player_id)` |
| 82 | `open_board_for_player(player_id, tournament)` |
| 124 | `TournamentFlow.close_board_for_player(player_id, keep_locked)` |
| 165 | `TournamentFlow.show_board_to_all(tournament_id)` |
| 183 | `TournamentFlow.hide_board_from_all(tournament_id, keep_locked)` |
| 206 | `close_live_boards_for_tournament(tournament_id)` |
| 220 | `round_key(round)` |
| 226 | `await_with_timeout(promise, timeout_seconds)` |
| 263 | `enemy_survived(stats)` |
| 275 | `stats_says_player_won_encounter(stats)` |
| 296 | `get_hp_state(player_id)` |
| 316 | `restore_hp(player_id, state)` |
| 335 | `tournament_battle_hp(tournament)` |
| 348 | `apply_battle_hp(player_id,hp)` |
| 366 | `battle_session(tournament)` |
| 370 | `close_board_if_open(player_id,tournament)` |
| 378 | `restore_if_not_switched(tournament,pid,hp)` |
| 384 | `run_player_vs_player(tournament, match, reward_candidates)` |
| 403 | `cleanup()` |
| 487 | `run_player_vs_npc(tournament, player, npc, reward_candidates)` |
| 500 | `cleanup()` |
| 564 | `TournamentFlow.resolve_npc_battle(tournament_id, round, match_index, match)` |
| 598 | `TournamentFlow.start_player_battle(tournament_id, round, match_index, match)` |
| 646 | `match_should_show_battle_progress(match, tournament)` |
| 653 | `TournamentFlow.run_round_battles(tournament_id, round)` |
| 712 | `current_viewer_jobs(tournament, fn)` |
| 725 | `TournamentFlow.squash_winner_before_move(tournament_id, round, match_index)` |
| 752 | `TournamentFlow.unsquash_winner_after_move(tournament_id, round, match_index)` |
| 780 | `TournamentFlow.greyscale_specific_loser(tournament_id, round, match_index)` |
| 798 | `TournamentFlow.move_winner_for_match(tournament_id, round, match_index)` |
| 846 | `TournamentFlow.spawn_progress_bar_for_match(tournament_id, round, match_index)` |
| 872 | `TournamentFlow.remove_progress_bar_overlays(overlays)` |
| 884 | `TournamentFlow.process_round_one_by_one(tournament_id, round)` |
| 959 | `TournamentFlow.announce_champion(tournament_id)` |
| 979 | `TournamentFlow.run_tournament(tournament_id)` |
| 1045 | `TournamentFlow.handle_player_disconnect(player_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/activityAPI/lobby`, `scripts/player-interface/main`, `scripts/net-game-tourney/tournament-constants`, `scripts/net-game-tourney/tournament-core`, `scripts/net-game-tourney/tournament-ui`, `scripts/net-game-tourney/tournament-state`, `scripts/net-game-tourney/host-settings`, `scripts/net-game-tourney/match-rules`, `scripts/net-game-tourney/battle-rewards`

Net event subscriptions: None

Net API references: `get_area_custom_property`, `get_player_area`, `get_player_health`, `get_player_max_health`, `is_player`, `is_player_battling`, `play_sound_for_player`, `set_player_health`, `set_player_max_health`

> Static source scan: 1054 lines, SHA-256 prefix `f5978d70ada5ae0d`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.

## Reveal timing

After spawning the masked progress path and squashing/moving the winning mugshot, the flow waits for the per-tier reveal duration before removing the temporary mask. The final tier requires a longer wait. The fill continues looping until elimination.
