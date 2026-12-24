# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/hp_indicators.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/liberations/hp_indicators.lua)

## Current HP

Both HP and damage use fixed 8-pixel cells with 7×11 glyphs. The full HP row is centered on the actor origin, rounded to the pixel grid. Enemy tile coordinates use +0.5 on both axes. Each 11-pixel glyph begins 6 pixels above the anchor, and all digits share a baseline.

Each player session and enemy supplies its own `max_health`. HP is white at 25% or above and red below 25%. Zero is always red. With no valid maximum, positive HP stays white. The mission preloads both sets before rendering. Health updates refresh the color even if only the maximum changes.

## Temporary damage feedback

`HPIndicators.show_damage(instance, target_type, target_id, amount, position)` displays one shared world-bot number at a snapshot of the impact point. The target type is `"player"` or `"enemy"`; callers may pass a world-position table with `x`, `y` and `z`, or omit it for the registered target position. The number uses the red 7×11 gradient digits, including for blocked hits, centered horizontally, 12 projected pixels above the normal HP line and one extra world Z layer. It remains for 0.8 seconds; a new hit on the same target replaces it. Damage bots are visible to every player in the mission area, including the victim, except viewers who temporarily suppress their mission UI. Normal HP digits remain viewer-private.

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
| 17 | `hp_digits(target)` |
| 25 | `provide_digits(provide, recipient)` |
| 45 | `safe_id(value)` |
| 49 | `target_key(target_type, target_id)` |
| 53 | `get_target_position(target)` |
| 60 | `get_digit_position(target, index, digit_count, vertical_offset, z_lift)` |
| 74 | `remove_viewer_digits(viewer_id, target)` |
| 83 | `render_player_for_viewer(state, viewer_id, target)` |
| 126 | `render_enemy_for_viewer(state, viewer_id, target)` |
| 165 | `render_target(state, target)` |
| 189 | `add_target(instance, target_type, target_id, hp, position, maximum)` |
| 214 | `HPIndicators.register(instance)` |
| 253 | `enemy_origin(enemy)` |
| 261 | `HPIndicators.add_enemy(instance, enemy)` |
| 269 | `HPIndicators.update_enemy_hp_for_enemy(enemy)` |
| 276 | `HPIndicators.update_player_hp(instance, player_id, hp)` |
| 288 | `HPIndicators.update_enemy_hp(instance, enemy)` |
| 303 | `clear_damage(state,key,expected)` |
| 313 | `HPIndicators.show_damage(instance,target_type,target_id,amount,position)` |
| 365 | `HPIndicators.suppress_viewer(instance, viewer_id)` |
| 404 | `HPIndicators.hide_enemy(instance, enemy)` |
| 414 | `HPIndicators.show_enemy(instance, enemy)` |
| 423 | `HPIndicators.update_enemy_position(instance, enemy)` |
| 437 | `HPIndicators.remove_enemy(instance, enemy)` |
| 451 | `HPIndicators.remove_player(instance, player_id)` |
| 477 | `HPIndicators.destroy(instance)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-custom/nebulous-liberations/liberations/constants`, `scripts/ezlibs-custom/nebulous-liberations/liberations/guard_effect`, `scripts/net-games/main`

Net event subscriptions: `player_area_transfer`, `player_move`

Net API references: `animate_bot`, `create_bot`, `exclude_actor_for_player`, `get_player_area`, `get_player_position`, `include_actor_for_player`, `is_player`, `on`, `provide_asset`, `provide_asset_for_player`, `remove_bot`

> Static source scan: 557 lines, SHA-256 prefix `424497f4b5892db4`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
