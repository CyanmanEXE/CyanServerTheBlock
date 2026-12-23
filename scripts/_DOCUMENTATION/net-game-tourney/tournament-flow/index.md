# 📄 `scripts/net-game-tourney/tournament-flow.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../net-game-tourney/tournament-flow.lua)

## Full-screen board presentation

Each player has one managed exclusive PlayerInterface session for a visible tournament presentation, separate from the named capture used for fights. Before fading into the board, the old custom UI session and its descendants close with reason `tournament_board`. Overlay-only Dialogue is closed immediately, and MenuAPI close callbacks are flushed under the new capture so they cannot reopen over the board. The native HUD stays suppressed until board teardown. Old menus are intentionally cancelled rather than restored; players can reopen them after the board exits.

Native widgets, active battles and unrelated activity/cinematic roots are skipped for that presentation. A transfer, disconnect, draw failure, or lost tournament ownership closes the exact board session and releases its tracked visual IDs, music reference, input focus and HUD lease. A half-second ownership check also retires orphaned presentations. Opening/closing jobs check the exact state and its visual epoch; expired fade or path-overlay work cannot modify a replacement board.

## Series execution

Actual PvP, NPC encounters and simulated NPC contests use the [match rules](../match-rules/index.md) maximum. Best-of plays its entire initial batch before awarding a winner; a tied score triggers the odd deciding battle. Every real fight starts a fresh timeout. Battle HP applies the selected amount to all human fighters, whether in PvP or a player-versus-NPC encounter. NPC health is untouched. Shared helpers snapshot and temporarily override current/max HP, restore after completion or failed initiation, and skip the override if a restorable HP snapshot is unavailable. Current HP mode neither overrides nor restores health. A timed-out fight retains the temporary HP until the underlying encounter completion callback; the existing individual timeout outcome policies are unchanged.

Before each fight, potential match-winning human participants are recalculated using the match rules. Opt-in reward registration occurs only for those participants. NPC encounter payloads hide results unless a qualifying registration succeeds. Native PvP presentation is unchanged. See [Battle rewards](../BATTLE_REWARDS.md).

## Source-declared functions

| Line | Signature |
|---:|---|
| 29 | `presentation_log(message,pid,detail)` |
| 39 | `viewer_owns(tournament,pid)` |
| 45 | `for_each_viewer(tournament, callback)` |
| 70 | `viewer_is_in_active_match(tournament, player_id)` |
| 84 | `participant_for_player(tournament, player_id)` |
| 95 | `finalize_presentation(player_id,state)` |
| 111 | `board_valid(player_id,tournament,state)` |
| 118 | `can_present(player_id)` |
| 124 | `close_interrupted_ui(player_id)` |
| 137 | `release_retained_board(player_id)` |
| 144 | `open_board_for_player(player_id, tournament)` |
| 210 | `TournamentFlow.close_board_for_player(player_id, keep_locked)` |
| 240 | `TournamentFlow.interrupt_board_for_player(player_id,reason)` |
| 249 | `TournamentFlow.cleanup_stale_presentations()` |
| 263 | `TournamentFlow.show_board_to_all(tournament_id)` |
| 281 | `TournamentFlow.hide_board_from_all(tournament_id, keep_locked)` |
| 303 | `close_live_boards_for_tournament(tournament_id)` |
| 317 | `round_key(round)` |
| 323 | `await_with_timeout(promise, timeout_seconds)` |
| 360 | `enemy_survived(stats)` |
| 372 | `stats_says_player_won_encounter(stats)` |
| 393 | `get_hp_state(player_id)` |
| 413 | `restore_hp(player_id, state)` |
| 432 | `tournament_battle_hp(tournament)` |
| 445 | `apply_battle_hp(player_id,hp)` |
| 463 | `battle_session(tournament)` |
| 467 | `close_board_if_open(player_id,tournament)` |
| 475 | `restore_if_not_switched(tournament,pid,hp)` |
| 481 | `run_player_vs_player(tournament, match, reward_candidates)` |
| 500 | `cleanup()` |
| 584 | `run_player_vs_npc(tournament, player, npc, reward_candidates)` |
| 597 | `cleanup()` |
| 661 | `TournamentFlow.resolve_npc_battle(tournament_id, round, match_index, match)` |
| 695 | `TournamentFlow.start_player_battle(tournament_id, round, match_index, match)` |
| 743 | `match_should_show_battle_progress(match, tournament)` |
| 750 | `TournamentFlow.run_round_battles(tournament_id, round)` |
| 809 | `current_viewer_jobs(tournament, fn)` |
| 822 | `TournamentFlow.squash_winner_before_move(tournament_id, round, match_index)` |
| 849 | `TournamentFlow.unsquash_winner_after_move(tournament_id, round, match_index)` |
| 877 | `TournamentFlow.greyscale_specific_loser(tournament_id, round, match_index)` |
| 895 | `TournamentFlow.move_winner_for_match(tournament_id, round, match_index)` |
| 943 | `TournamentFlow.spawn_progress_bar_for_match(tournament_id, round, match_index)` |
| 969 | `TournamentFlow.remove_progress_bar_overlays(overlays)` |
| 983 | `TournamentFlow.process_round_one_by_one(tournament_id, round)` |
| 1058 | `TournamentFlow.announce_champion(tournament_id)` |
| 1078 | `TournamentFlow.run_tournament(tournament_id)` |
| 1144 | `TournamentFlow.handle_player_disconnect(player_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/activityAPI/lobby`, `scripts/player-interface/main`, `scripts/net-game-tourney/tournament-constants`, `scripts/net-game-tourney/tournament-core`, `scripts/net-game-tourney/tournament-ui`, `scripts/net-game-tourney/tournament-state`, `scripts/net-game-tourney/host-settings`, `scripts/net-game-tourney/match-rules`, `scripts/net-game-tourney/battle-rewards`

Net event subscriptions: None

Net API references: `get_area_custom_property`, `get_player_area`, `get_player_health`, `get_player_max_health`, `is_player`, `is_player_battling`, `play_sound_for_player`, `set_player_health`, `set_player_max_health`

> Static source scan: 1148 lines, SHA-256 prefix `54e5a614a170c7e7`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
