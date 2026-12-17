# 📄 `scripts/net-game-tourney/tournament-state.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../net-game-tourney/tournament-state.lua)

## Match rules

All rounds retain match_format and normalized odd best_of. Single resolves in one battle. Best-of plays N−1 initial battles (one minimum) and a decider if scores tie; first-to instead finishes when its target is reached. Completed matches reject further results. Match references remain valid across player roster removal. Orphan cleanup uses the scaled [match rules](../match-rules/index.md) lifetime unless explicitly overridden.

## Source-declared functions

| Line | Signature |
|---:|---|
| 19 | `State.create_tournament(config)` |
| 47 | `State.get_tournament(id)` |
| 51 | `State.delete_tournament(id)` |
| 79 | `State.get_all_tournaments()` |
| 87 | `State.add_participant(tournament_id, participant_data)` |
| 139 | `State.remove_player_from_tournament(player_id)` |
| 161 | `State.get_player_tournament(player_id)` |
| 165 | `State.is_player_in_tournament(player_id)` |
| 173 | `State.record_battle(tournament_id, round, match_index, winner_id, loser_id, battle_index)` |
| 218 | `State.record_battle_result(tournament_id, round, match_index, winner_id, loser_id)` |
| 222 | `State.get_npc_battle_result(tournament_id, round, match_index, npc1_id, npc2_id, battle_index)` |
| 251 | `State.is_round_complete(tournament_id, round)` |
| 265 | `State.advance_round(tournament_id)` |
| 344 | `State.get_winner(tournament_id)` |
| 360 | `State.add_spectator(tournament_id, player_id, name)` |
| 377 | `State.remove_spectator(tournament_id, player_id)` |
| 389 | `State.initialize_positions(tournament_id)` |
| 411 | `State.calculate_round_positions(tournament_id, round)` |
| 468 | `State.update_positions(tournament_id, round)` |
| 484 | `State.cleanup_orphaned_tournaments(max_age_seconds)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/net-game-tourney/match-rules`, `scripts/ezlibs-scripts/ezlobby`, `scripts/net-game-tourney/tournament-npcs`, `scripts/net-game-tourney/ui-pos`

Net event subscriptions: None

Net API references: None

> Static source scan: 493 lines, SHA-256 prefix `ce0c17e5f6ffa59e`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
