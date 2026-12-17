# 📄 `scripts/net-game-tourney/tournament-npcs.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../net-game-tourney/tournament-npcs.lua)

## NPC catalog and eligibility API

`get_all_ids()` returns a fresh array of catalog IDs. `get_allowed_pool(ids)` validates a dense array of unique known IDs and returns matching records; nil means all, empty means none. `get_unique_random_npcs(tournament_id,count,allowed_ids)` atomically chooses unused distinct records from the allowed pool and returns nil/reason if insufficient, with no fallback to excluded opponents. `get_unique_random_npc(tournament_id,allowed_ids)` selects one. `cleanup_tournament_npcs(tournament_id)` clears the used-ID tracker. `get_random_npc()` and `get_random_npcs(count)` remain unfiltered random utilities; the manager does not use them to fill hosted brackets.

## Source-declared functions

| Line | Signature |
|---:|---|
| 30 | `tournament_npcs.cleanup_tournament_npcs(tournament_id)` |
| 36 | `tournament_npcs.get_allowed_pool(ids)` |
| 54 | `tournament_npcs.get_all_ids()` |
| 61 | `tournament_npcs.get_unique_random_npcs(tournament_id,count,allowed_ids)` |
| 82 | `tournament_npcs.get_unique_random_npc(tournament_id,allowed_ids)` |
| 87 | `tournament_npcs.get_random_npc()` |
| 108 | `tournament_npcs.get_random_npcs(count)` |

## 🔗 Dependencies and runtime integration

Literal imports: None

Net event subscriptions: None

Net API references: None

> Static source scan: 116 lines, SHA-256 prefix `eda72d79a8262205`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
