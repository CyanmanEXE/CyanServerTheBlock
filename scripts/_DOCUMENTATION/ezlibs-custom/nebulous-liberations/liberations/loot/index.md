# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/loot.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/liberations/loot.lua)

## Invincibility loot

The existing bonus item activates `grant_invincibility()` on every active
liberator session after its reward message is acknowledged. It grants
overworld HP protection for the current phase plus first-turn defense in
each player's next supported PvE battle. The reward is consumed individually,
not for the whole team when one player battles. A player who does not use
the reward loses it at the next liberator phase. See
[Player Session](../player_session/index.md) for the full lifecycle.

## Source-declared functions

| Line | Signature |
|---:|---|
| 7 | `show_reward_message(player_session, message, on_acknowledged)` |
| 27 | `activate(instance, player_session)` |
| 36 | `activate(instance, player_session)` |
| 43 | `activate(instance, player_session)` |
| 52 | `activate(instance, player_session)` |
| 59 | `activate(instance, player_session)` |
| 71 | `activate(instance, player_session)` |
| 82 | `activate(instance, player_session)` |
| 99 | `activate(instance, player_session)` |
| 114 | `unlock_gates()` |
| 191 | `spawn_item_bot(bot_data, property_animation)` |
| 214 | `cleanup()` |
| 222 | `Loot.spawn_item_bot(item, area_id, x, y, z)` |
| 251 | `Loot.spawn_randomized_item_bot(loot_pool, item_index, area_id, x, y, z)` |
| 301 | `Loot.loot_item_panel(instance, player_session, panel, destroy_items)` |
| 350 | `Loot.loot_bonus_panel(instance, player_session, panel)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/player-interface/main`, `scripts/ezlibs-custom/nebulous-liberations/liberations/enemy`

No literal Net event subscriptions detected.

Net API references: `animate_bot_properties`, `create_bot`, `is_bot`, `move_player_camera`, `remove_bot`, `slide_player_camera`

> Static source scan: 380 lines, SHA-256 prefix `eca836a03da8134c`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
