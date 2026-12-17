# 📄 `scripts/net-game-tourney/tournament-state.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../net-game-tourney/tournament-state.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 18 | `State.create_tournament(config)` |
| 46 | `State.get_tournament(id)` |
| 50 | `State.delete_tournament(id)` |
| 78 | `State.get_all_tournaments()` |
| 86 | `State.add_participant(tournament_id, participant_data)` |
| 138 | `State.remove_player_from_tournament(player_id)` |
| 160 | `State.get_player_tournament(player_id)` |
| 164 | `State.is_player_in_tournament(player_id)` |
| 172 | `State.record_battle(tournament_id, round, match_index, winner_id, loser_id, battle_index)` |
| 246 | `State.record_battle_result(tournament_id, round, match_index, winner_id, loser_id)` |
| 250 | `State.get_npc_battle_result(tournament_id, round, match_index, npc1_id, npc2_id, battle_index)` |
| 279 | `State.is_round_complete(tournament_id, round)` |
| 293 | `State.advance_round(tournament_id)` |
| 369 | `State.get_winner(tournament_id)` |
| 385 | `State.add_spectator(tournament_id, player_id, name)` |
| 402 | `State.remove_spectator(tournament_id, player_id)` |
| 414 | `State.initialize_positions(tournament_id)` |
| 436 | `State.calculate_round_positions(tournament_id, round)` |
| 493 | `State.update_positions(tournament_id, round)` |
| 509 | `State.cleanup_orphaned_tournaments(max_age_seconds)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-scripts/ezlobby`, `scripts/net-game-tourney/tournament-npcs`, `scripts/net-game-tourney/ui-pos`

No literal Net event subscriptions detected.

No direct Net API references detected.

> Static source scan: 519 lines, SHA-256 prefix `cd4312f029528cdd`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
