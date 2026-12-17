# 📄 `scripts/real_weather/effects/visuals.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../real_weather/effects/visuals.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 245 | `weather_effects.get_supported_secondary_effects()` |
| 252 | `weather_effects.get_mandatory_secondary_effects(condition)` |
| 273 | `warn(key, message)` |
| 282 | `safe_call(fn, ...)` |
| 297 | `read_api(fn, ...)` |
| 308 | `draw_weather_sprite(player_id, sprite_id, state)` |
| 320 | `asset_available(path)` |
| 332 | `assets_available(effect)` |
| 340 | `weather_effects.validate_assets()` |
| 342 | `check(effect)` |
| 366 | `allocate_sprite(player_id, sprite_id, effect, state)` |
| 378 | `flush_cleanup(player_id)` |
| 399 | `queue_cleanup(player_id, sprite_id, drawn, kind)` |
| 410 | `has_cleanup_conflict(player_id, sprite_id, kind)` |
| 437 | `register_animation_loop(player_id, sprite_id, effect, state)` |
| 447 | `track_player(player_id, info)` |
| 455 | `clear_secondary(player_id, name, send_cleanup)` |
| 476 | `clear_all_secondary(player_id, send_cleanup)` |
| 485 | `remove_primary(player_id, send_cleanup)` |
| 502 | `remove_player(player_id, send_cleanup)` |
| 514 | `list_players(area_id)` |
| 520 | `get_player_area(player_id)` |
| 537 | `get_current_minute()` |
| 543 | `read_time_property(area_id, property)` |
| 552 | `get_area_daytime(area_id)` |
| 575 | `get_secondary_texture(config, area_id)` |
| 590 | `is_period_active(period, area_id, minute)` |
| 619 | `resolve_effect(weather, area_id)` |
| 629 | `render_player(player_id, area_id, name, effect, state)` |
| 670 | `selected_secondary(state)` |
| 675 | `add(name)` |
| 703 | `set_secondary(area_id, selected)` |
| 728 | `resolve_secondary(area_id)` |
| 760 | `spawn_secondary(player_id, area_id, name, config)` |
| 816 | `sync_secondary(player_id, area_id, active)` |
| 846 | `request_sync(player_id)` |
| 851 | `sync_if_transferred(player_id, old_area)` |
| 859 | `refresh_area_population(area_id)` |
| 955 | `weather_effects.set_weather(area_id, state)` |
| 975 | `weather_effects.refresh_area(area_id)` |
| 980 | `sync_player(player_id)` |
| 1003 | `audit_areas()` |
| 1021 | `prune(map)` |
| 1131 | `tick_delta(event)` |

## 🔗 Dependencies and runtime integration

No literal `require` imports detected.

Net event subscriptions: `player_join`, `player_area_transfer`, `player_disconnect`, `tick`

Net API references: `get_area_custom_property`, `get_player_area`, `has_asset`, `list_areas`, `list_players`, `on`, `player_alloc_sprite`, `player_dealloc_sprite`, `player_draw_sprite`, `player_erase_sprite`, `provide_asset_for_player`

> Static source scan: 1213 lines, SHA-256 prefix `7673bf2fa9a84cd1`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
