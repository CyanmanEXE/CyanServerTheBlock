# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_helpers.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/liberations/enemy_helpers.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 15 | `animate_enemy_scale(bot_id, scale)` |
| 49 | `animation_suffix_for(enemy)` |
| 54 | `EnemyHelpers.play_attack_animation(enemy)` |
| 61 | `EnemyHelpers.hold_attack_animation(enemy)` |
| 68 | `EnemyHelpers.finish_attack_animation(enemy)` |
| 75 | `EnemyHelpers.update_name(enemy)` |
| 88 | `EnemyHelpers.heal(enemy, amount)` |
| 104 | `EnemyHelpers.face_position(enemy, x, y)` |
| 111 | `is_enemy_team_panel(panel)` |
| 119 | `EnemyHelpers.is_occupied_by_enemy(instance, x, y, z, ignored_enemy)` |
| 147 | `EnemyHelpers.can_spawn_on(instance, x, y, z)` |
| 153 | `occupied_by_liberator(instance,x,y,z)` |
| 162 | `EnemyHelpers.can_move_to(instance, x, y, z, moving_enemy)` |
| 171 | `EnemyHelpers.move(instance, enemy, x, y, z, direction)` |
| 274 | `clear_destination(instance,enemy,x,y,z,special)` |
| 284 | `EnemyHelpers.movement_style(enemy)` |
| 292 | `EnemyHelpers.reposition(instance,enemy,x,y,z,direction,options)` |
| 310 | `EnemyHelpers.move_smooth(instance, enemy, x, y, z, direction, seconds_per_tile, special)` |
| 358 | `EnemyHelpers.offset_position_with_direction(position, direction)` |
| 378 | `EnemyHelpers.chebyshev_tile_distance(enemy, x, y)` |
| 385 | `EnemyHelpers.find_closest_player_session(instance, enemy)` |
| 409 | `normalize_enemy_name(value)` |
| 418 | `EnemyHelpers.sync_health(enemy, results, encounter_data)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_actor`, `scripts/ezlibs-custom/nebulous-liberations/utils/recover_effect`, `scripts/libs/direction`, `scripts/ezlibs-custom/nebulous-liberations/liberations/hp_indicators`, `scripts/ezlibs-custom/nebulous-liberations/liberations/versus_battle`

No literal Net event subscriptions detected.

Net API references: `animate_bot`, `animate_bot_properties`, `create_bot`, `get_bot_area`, `get_player_area`, `get_tile`, `get_width`, `is_player`, `remove_bot`, `set_bot_name`, `slide_player_camera`, `transfer_bot`

> Static source scan: 479 lines, SHA-256 prefix `9141750181dadf5d`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
