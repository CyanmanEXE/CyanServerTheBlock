# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/enemy.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/liberations/enemy.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 12 | `apply_bot_scale_after_spawn(enemy, requested_scale)` |
| 96 | `Enemy.from(instance, position, direction, name, spawn_options)` |
| 112 | `Enemy.is_alive(enemy)` |
| 126 | `Enemy.destroy(instance, enemy)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/player-interface/main`, `scripts/logger/logger`, `scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_templates`, `scripts/ezlibs-custom/nebulous-liberations/utils/exploding_effect`, `scripts/ezlibs-custom/nebulous-liberations/liberations/hp_indicators`

No literal Net event subscriptions detected.

Net API references: `animate_bot_properties`, `create_bot`, `is_bot`, `move_player_camera`, `remove_bot`, `set_bot_name`, `set_bot_scale`, `slide_player_camera`, `unlock_player_camera`

> Static source scan: 190 lines, SHA-256 prefix `a9afd78a8d89eb80`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
