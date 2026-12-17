# 📄 `scripts/net-game-tourney/tournament-core.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../net-game-tourney/tournament-core.lua)

## Bracket rules

Creation delegates series normalization to State. The bracket initializes exactly eight participants and propagates match_format and best_of into every initial match. See [match rules](../match-rules/index.md) and [state](../tournament-state/index.md).

## Source-declared functions

| Line | Signature |
|---:|---|
| 9 | `shuffle_table(values)` |
| 19 | `normalize_config(config)` |
| 35 | `TournamentCore.create_tournament(config)` |
| 40 | `TournamentCore.add_participant(tournament_id, participant)` |
| 44 | `TournamentCore.initialize_tournament(tournament_id)` |
| 86 | `TournamentCore.initialize_positions(tournament_id)` |
| 90 | `TournamentCore.calculate_round_positions(tournament_id, round)` |
| 94 | `TournamentCore.update_positions(tournament_id, round)` |
| 99 | `TournamentCore.record_battle(tournament_id, round, match_index, winner_id, loser_id, battle_index)` |
| 104 | `TournamentCore.record_battle_result(tournament_id, round, match_index, winner_id, loser_id)` |
| 108 | `TournamentCore.get_npc_battle_result(tournament_id, round, match_index, npc1_id, npc2_id, battle_index)` |
| 112 | `TournamentCore.is_round_complete(tournament_id, round)` |
| 116 | `TournamentCore.advance_round(tournament_id)` |
| 120 | `TournamentCore.complete_round(tournament_id)` |
| 129 | `TournamentCore.get_winner(tournament_id)` |
| 133 | `TournamentCore.add_spectator(tournament_id, player_id, name)` |
| 137 | `TournamentCore.remove_spectator(tournament_id, player_id)` |
| 141 | `TournamentCore.for_each_human_viewer(tournament_id, callback)` |
| 160 | `TournamentCore.cleanup_tournament(tournament_id)` |
| 164 | `TournamentCore.handle_player_disconnect(player_id)` |
| 189 | `TournamentCore.cleanup_orphaned_tournaments()` |
| 193 | `TournamentCore.get_tournament(tournament_id)` |
| 197 | `TournamentCore.get_player_tournament(player_id)` |
| 201 | `TournamentCore.is_player_in_tournament(player_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/net-game-tourney/tournament-state`

Net event subscriptions: None

Net API references: None

> Static source scan: 205 lines, SHA-256 prefix `01c10bdbcd324a63`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
