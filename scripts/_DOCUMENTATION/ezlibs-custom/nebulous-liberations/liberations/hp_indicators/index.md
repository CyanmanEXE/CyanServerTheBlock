# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/hp_indicators.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/liberations/hp_indicators.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 36 | `safe_id(value)` |
| 40 | `map_offset(horizontal_offset, vertical_offset, z_lift)` |
| 50 | `round_fraction(value, denominator)` |
| 57 | `fix_offsets(x, y)` |
| 74 | `target_key(target_type, target_id)` |
| 78 | `get_target_position(target)` |
| 85 | `get_digit_layout(hp, index, digit_count)` |
| 92 | `get_digit_position(target, index, digit_count)` |
| 104 | `remove_viewer_digits(viewer_id, target)` |
| 113 | `render_player_for_viewer(state, viewer_id, target)` |
| 154 | `render_enemy_for_viewer(state, viewer_id, target)` |
| 191 | `render_target(state, target)` |
| 215 | `add_target(instance, target_type, target_id, hp, position)` |
| 239 | `HPIndicators.register(instance)` |
| 295 | `HPIndicators.add_enemy(instance, enemy)` |
| 309 | `HPIndicators.update_enemy_hp_for_enemy(enemy)` |
| 316 | `HPIndicators.update_player_hp(instance, player_id, hp)` |
| 326 | `HPIndicators.update_enemy_hp(instance, enemy)` |
| 340 | `HPIndicators.hide_enemy(instance, enemy)` |
| 350 | `HPIndicators.show_enemy(instance, enemy)` |
| 363 | `HPIndicators.update_enemy_position(instance, enemy)` |
| 381 | `HPIndicators.remove_enemy(instance, enemy)` |
| 394 | `HPIndicators.remove_player(instance, player_id)` |
| 417 | `HPIndicators.destroy(instance)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/net-games/main`

Net event subscriptions: `player_move`, `player_area_transfer`

Net API references: `exclude_actor_for_player`, `get_player_position`, `on`, `provide_asset`, `provide_asset_for_player`

> Static source scan: 490 lines, SHA-256 prefix `f01f7d5eef34391e`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
