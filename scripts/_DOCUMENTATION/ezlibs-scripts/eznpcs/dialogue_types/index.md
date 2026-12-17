# 📄 `scripts/ezlibs-scripts/eznpcs/dialogue_types.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../ezlibs-scripts/eznpcs/dialogue_types.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 17 | `valid_ref(id)` |
| 20 | `text_present(text)` |
| 23 | `sorted_indices(tbl)` |
| 52 | `now()` |
| 83 | `player_won_from_stats(stats)` |
| 116 | `merge_result_fields(stats, exit_results)` |
| 129 | `action(npc, player_id, dialogue, relay_object)` |
| 144 | `action(npc, player_id, dialogue, relay_object)` |
| 162 | `action(npc, player_id, dialogue, relay_object)` |
| 185 | `action(npc, player_id, dialogue, relay_object)` |
| 201 | `action(npc, player_id, dialogue, relay_object)` |
| 248 | `action(npc, player_id, dialogue, relay_object)` |
| 268 | `action(npc, player_id, dialogue, relay_object)` |
| 287 | `action(npc, player_id, dialogue, relay_object)` |
| 306 | `action(npc, player_id, dialogue, relay_object)` |
| 344 | `action(npc, player_id, dialogue, relay_object)` |
| 358 | `action(npc, player_id, dialogue, relay_object)` |
| 374 | `action(npc, player_id, dialogue, relay_object)` |
| 391 | `action(npc, player_id, dialogue, relay_object)` |
| 408 | `action(npc, player_id, dialogue, relay_object)` |
| 415 | `has_asset(path)` |
| 424 | `ensure_ext(p, ext)` |
| 430 | `resolve_texture(raw)` |
| 440 | `resolve_anim(raw)` |
| 526 | `action(npc, player_id, dialogue)` |
| 548 | `action(npc, player_id, dialogue, relay_object)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/player-interface/main`, `scripts/logger/logger`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/ezquests`, `scripts/ezlibs-scripts/ezemail`, `scripts/ezlibs-scripts/condition`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/ezencounters/main`, `scripts/ezlibs-scripts/ezexplosions`, `scripts/ezlibs-scripts/utils/eztiledutils`

Net event subscriptions: `tick`, `battle_results`

Net API references: `get_player_area`, `has_asset`, `is_player`, `is_player_battling`, `kick_player`, `on`

> Static source scan: 741 lines, SHA-256 prefix `151a1cf396560327`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
