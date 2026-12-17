# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_helpers.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/liberations/enemy_helpers.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 14 | `animate_enemy_scale(bot_id, scale)` |
| 48 | `animation_suffix_for(enemy)` |
| 53 | `EnemyHelpers.play_attack_animation(enemy)` |
| 60 | `EnemyHelpers.hold_attack_animation(enemy)` |
| 67 | `EnemyHelpers.finish_attack_animation(enemy)` |
| 74 | `EnemyHelpers.update_name(enemy)` |
| 81 | `EnemyHelpers.heal(enemy, amount)` |
| 97 | `EnemyHelpers.face_position(enemy, x, y)` |
| 104 | `is_enemy_team_panel(panel)` |
| 112 | `EnemyHelpers.is_occupied_by_enemy(instance, x, y, z, ignored_enemy)` |
| 139 | `EnemyHelpers.can_spawn_on(instance, x, y, z)` |
| 145 | `EnemyHelpers.can_move_to(instance, x, y, z, moving_enemy)` |
| 153 | `EnemyHelpers.move(instance, enemy, x, y, z, direction)` |
| 248 | `EnemyHelpers.move_smooth(instance, enemy, x, y, z, direction, seconds_per_tile)` |
| 288 | `EnemyHelpers.offset_position_with_direction(position, direction)` |
| 308 | `EnemyHelpers.chebyshev_tile_distance(enemy, x, y)` |
| 315 | `EnemyHelpers.find_closest_player_session(instance, enemy)` |
| 339 | `normalize_enemy_name(value)` |
| 348 | `EnemyHelpers.sync_health(enemy, results, encounter_data)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-custom/nebulous-liberations/utils/recover_effect`, `scripts/libs/direction`, `scripts/ezlibs-custom/nebulous-liberations/liberations/hp_indicators`

No literal Net event subscriptions detected.

Net API references: `animate_bot`, `animate_bot_properties`, `create_bot`, `get_bot_area`, `get_bot_direction`, `get_width`, `is_bot`, `remove_bot`, `set_bot_direction`, `set_bot_name`, `slide_player_camera`, `transfer_bot`

> Static source scan: 409 lines, SHA-256 prefix `0aed1ce1e189299a`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
