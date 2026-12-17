# 📄 `scripts/ezlibs-scripts/ezencounters/rewards.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../ezlibs-scripts/ezencounters/rewards.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 22 | `integer(value)` |
| 29 | `log(message)` |
| 33 | `Rewards.is_victory(stats)` |
| 42 | `normalize_type(reward_type)` |
| 55 | `normalize_packet(entry, options)` |
| 72 | `within_score(config, score)` |
| 77 | `amount_for(config, score)` |
| 87 | `add_config(out, config, stats, options)` |
| 119 | `enemy_configuration(area_table, enemy)` |
| 133 | `Rewards.collect(area_table, encounter_info, runtime_data, stats, options)` |
| 165 | `persist_currency(player_id, packet_type, amount, balance_before)` |
| 189 | `Rewards.finish(player_id, area_table, encounter_info, runtime_data, stats, options, callbacks)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-scripts/ezmemory`

No literal Net event subscriptions detected.

Net API references: `get_player_fragments`, `get_player_health`, `get_player_money`, `send_player_battle_rewards`

> Static source scan: 261 lines, SHA-256 prefix `cc6c84de644b247f`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
