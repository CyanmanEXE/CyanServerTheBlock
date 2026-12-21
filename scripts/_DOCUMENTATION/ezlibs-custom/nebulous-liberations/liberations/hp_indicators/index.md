# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/hp_indicators.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/liberations/hp_indicators.lua)

## Temporary damage feedback

`HPIndicators.show_damage(instance, target_type, target_id, amount, position)` displays one shared world-bot number at a snapshot of the impact point. The target type is `"player"` or `"enemy"`; callers may pass a world-position table with `x`, `y` and `z`, or omit it for the registered target position. The number uses the existing separated 6×10 HP digits, centered horizontally, 12 projected pixels above the normal HP line and one extra world Z layer. It remains for 0.8 seconds; a new hit on the same target replaces it. Damage bots are visible to every player in the mission area, including the victim. Normal HP digits remain private and unchanged.

The player hurt path displays actual HP removed after synchronization, capped at remaining HP, and 0 for fully blocked hits. Battle-result health totals are not independent OW hits. Remove/destroy hooks and the player-area-transfer event clear transient bots; timers cannot remove replacement numbers.

## Source-declared functions

| Line | Signature |
|---:|---|
| 42 | `safe_id(value)` |
| 46 | `map_offset(horizontal_offset, vertical_offset, z_lift)` |
| 56 | `round_fraction(value, denominator)` |
| 63 | `fix_offsets(x, y)` |
| 80 | `target_key(target_type, target_id)` |
| 84 | `get_target_position(target)` |
| 91 | `get_digit_layout(hp, index, digit_count)` |
| 98 | `get_digit_position(target, index, digit_count, vertical_offset, z_lift)` |
| 111 | `remove_viewer_digits(viewer_id, target)` |
| 120 | `render_player_for_viewer(state, viewer_id, target)` |
| 161 | `render_enemy_for_viewer(state, viewer_id, target)` |
| 198 | `render_target(state, target)` |
| 222 | `add_target(instance, target_type, target_id, hp, position)` |
| 246 | `HPIndicators.register(instance)` |
| 302 | `HPIndicators.add_enemy(instance, enemy)` |
| 316 | `HPIndicators.update_enemy_hp_for_enemy(enemy)` |
| 323 | `HPIndicators.update_player_hp(instance, player_id, hp)` |
| 333 | `HPIndicators.update_enemy_hp(instance, enemy)` |
| 347 | `clear_damage(state,key,expected)` |
| 357 | `HPIndicators.show_damage(instance,target_type,target_id,amount,position)` |
| 401 | `HPIndicators.hide_enemy(instance, enemy)` |
| 411 | `HPIndicators.show_enemy(instance, enemy)` |
| 424 | `HPIndicators.update_enemy_position(instance, enemy)` |
| 442 | `HPIndicators.remove_enemy(instance, enemy)` |
| 456 | `HPIndicators.remove_player(instance, player_id)` |
| 481 | `HPIndicators.destroy(instance)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-custom/nebulous-liberations/liberations/guard_effect`, `scripts/net-games/main`

Net event subscriptions: `player_area_transfer`, `player_move`

Net API references: `animate_bot`, `create_bot`, `exclude_actor_for_player`, `get_player_area`, `get_player_position`, `on`, `provide_asset`, `provide_asset_for_player`, `remove_bot`

> Static source scan: 561 lines, SHA-256 prefix `149a9ca423ee66cb`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
