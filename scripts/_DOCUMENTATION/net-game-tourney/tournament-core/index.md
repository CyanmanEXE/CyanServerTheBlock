# 📄 `scripts/net-game-tourney/tournament-core.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../net-game-tourney/tournament-core.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 9 | `shuffle_table(values)` |
| 19 | `normalize_config(config)` |
| 35 | `TournamentCore.create_tournament(config)` |
| 40 | `TournamentCore.add_participant(tournament_id, participant)` |
| 44 | `TournamentCore.initialize_tournament(tournament_id)` |
| 85 | `TournamentCore.initialize_positions(tournament_id)` |
| 89 | `TournamentCore.calculate_round_positions(tournament_id, round)` |
| 93 | `TournamentCore.update_positions(tournament_id, round)` |
| 98 | `TournamentCore.record_battle(tournament_id, round, match_index, winner_id, loser_id, battle_index)` |
| 103 | `TournamentCore.record_battle_result(tournament_id, round, match_index, winner_id, loser_id)` |
| 107 | `TournamentCore.get_npc_battle_result(tournament_id, round, match_index, npc1_id, npc2_id, battle_index)` |
| 111 | `TournamentCore.is_round_complete(tournament_id, round)` |
| 115 | `TournamentCore.advance_round(tournament_id)` |
| 119 | `TournamentCore.complete_round(tournament_id)` |
| 128 | `TournamentCore.get_winner(tournament_id)` |
| 132 | `TournamentCore.add_spectator(tournament_id, player_id, name)` |
| 136 | `TournamentCore.remove_spectator(tournament_id, player_id)` |
| 140 | `TournamentCore.for_each_human_viewer(tournament_id, callback)` |
| 159 | `TournamentCore.cleanup_tournament(tournament_id)` |
| 163 | `TournamentCore.handle_player_disconnect(player_id)` |
| 188 | `TournamentCore.cleanup_orphaned_tournaments()` |
| 192 | `TournamentCore.get_tournament(tournament_id)` |
| 196 | `TournamentCore.get_player_tournament(player_id)` |
| 200 | `TournamentCore.is_player_in_tournament(player_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/net-game-tourney/tournament-state`

No literal Net event subscriptions detected.

No direct Net API references detected.

> Static source scan: 204 lines, SHA-256 prefix `a2c6587887a4877a`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
