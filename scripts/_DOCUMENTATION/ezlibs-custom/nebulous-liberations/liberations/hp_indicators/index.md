# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/hp_indicators.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/liberations/hp_indicators.lua)

## Temporary damage feedback

`HPIndicators.show_damage(instance, target_type, target_id, amount, position)` displays one shared world-bot number at a snapshot of the impact point. The target type is `"player"` or `"enemy"`; callers may pass a world-position table with `x`, `y` and `z`, or omit it for the registered target position. The number uses the existing separated 6×10 HP digits, centered horizontally, 12 projected pixels above the normal HP line and one extra world Z layer. It remains for 0.8 seconds; a new hit on the same target replaces it. Damage bots are visible to every player in the mission area, including the victim, except viewers who temporarily suppress their mission UI. Normal HP digits remain viewer-private.

The player hurt path displays actual HP removed after synchronization, capped at remaining HP, and 0 for fully blocked hits. Battle-result health totals are not independent OW hits. Remove/destroy hooks and the player-area-transfer event clear transient bots; timers cannot remove replacement numbers.

## Viewer UI suppression

`HPIndicators.suppress_viewer(instance, viewer_id)` temporarily removes
only that viewer's private HP digits and excludes shared damage bots for
that viewer. It returns an idempotent release callback; overlapping
requests are reference-counted. While suppressed, HP updates still
maintain current target values and positions, and new damage bots are
excluded for that viewer. Other participants remain unaffected.
The final release restores current digits (not stale snapshots) and
still-active damage numbers if the viewer remains in the mission.
Passing false to the release callback on transfer/disconnect prevents
redraw; removal/destruction clears the departed viewer's suppression.
Actual enemies, players, map markers and Guard effects remain world
content and are not suppressed.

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
| 162 | `render_enemy_for_viewer(state, viewer_id, target)` |
| 200 | `render_target(state, target)` |
| 224 | `add_target(instance, target_type, target_id, hp, position)` |
| 248 | `HPIndicators.register(instance)` |
| 304 | `HPIndicators.add_enemy(instance, enemy)` |
| 318 | `HPIndicators.update_enemy_hp_for_enemy(enemy)` |
| 325 | `HPIndicators.update_player_hp(instance, player_id, hp)` |
| 335 | `HPIndicators.update_enemy_hp(instance, enemy)` |
| 349 | `clear_damage(state,key,expected)` |
| 359 | `HPIndicators.show_damage(instance,target_type,target_id,amount,position)` |
| 411 | `HPIndicators.suppress_viewer(instance, viewer_id)` |
| 450 | `HPIndicators.hide_enemy(instance, enemy)` |
| 460 | `HPIndicators.show_enemy(instance, enemy)` |
| 473 | `HPIndicators.update_enemy_position(instance, enemy)` |
| 491 | `HPIndicators.remove_enemy(instance, enemy)` |
| 505 | `HPIndicators.remove_player(instance, player_id)` |
| 531 | `HPIndicators.destroy(instance)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-custom/nebulous-liberations/liberations/guard_effect`, `scripts/net-games/main`

Net event subscriptions: `player_area_transfer`, `player_move`

Net API references: `animate_bot`, `create_bot`, `exclude_actor_for_player`, `get_player_area`, `get_player_position`, `include_actor_for_player`, `is_player`, `on`, `provide_asset`, `provide_asset_for_player`, `remove_bot`

> Static source scan: 611 lines, SHA-256 prefix `dc27d08b990c5904`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
