# 📄 `scripts/net-game-tourney/tournament-core.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../net-game-tourney/tournament-core.lua)

## Bracket rules

Creation delegates series normalization to State. The bracket initializes exactly eight participants and propagates match_format and best_of into every initial match. See [match rules](../match-rules/index.md) and [state](../tournament-state/index.md).

## Source-declared functions

| Line | Signature |
|---:|---|
| 10 | `shuffle_table(values)` |
| 20 | `normalize_config(config)` |
| 36 | `TournamentCore.create_tournament(config)` |
| 41 | `TournamentCore.add_participant(tournament_id, participant)` |
| 45 | `TournamentCore.initialize_tournament(tournament_id)` |
| 87 | `TournamentCore.initialize_positions(tournament_id)` |
| 91 | `TournamentCore.calculate_round_positions(tournament_id, round)` |
| 95 | `TournamentCore.update_positions(tournament_id, round)` |
| 100 | `TournamentCore.record_battle(tournament_id, round, match_index, winner_id, loser_id, battle_index)` |
| 105 | `TournamentCore.record_battle_result(tournament_id, round, match_index, winner_id, loser_id)` |
| 109 | `TournamentCore.get_npc_battle_result(tournament_id, round, match_index, npc1_id, npc2_id, battle_index)` |
| 113 | `TournamentCore.is_round_complete(tournament_id, round)` |
| 117 | `TournamentCore.advance_round(tournament_id)` |
| 121 | `TournamentCore.complete_round(tournament_id)` |
| 130 | `TournamentCore.get_winner(tournament_id)` |
| 134 | `TournamentCore.add_spectator(tournament_id, player_id, name)` |
| 138 | `TournamentCore.remove_spectator(tournament_id, player_id)` |
| 142 | `TournamentCore.for_each_human_viewer(tournament_id, callback)` |
| 161 | `TournamentCore.cleanup_tournament(tournament_id)` |
| 165 | `TournamentCore.handle_player_disconnect(player_id)` |
| 174 | `TournamentCore.cleanup_orphaned_tournaments()` |
| 178 | `TournamentCore.get_tournament(tournament_id)` |
| 182 | `TournamentCore.get_player_tournament(player_id)` |
| 186 | `TournamentCore.is_player_in_tournament(player_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/net-game-tourney/tournament-state`

Net event subscriptions: None

Net API references: None

> Static source scan: 205 lines, SHA-256 prefix `01c10bdbcd324a63`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
