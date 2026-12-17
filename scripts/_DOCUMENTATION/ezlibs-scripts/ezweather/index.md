# 📄 `scripts/ezlibs-scripts/ezweather.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../ezlibs-scripts/ezweather.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 25 | `ezweather.start_rain_in_area(area_id)` |
| 51 | `ezweather.start_snow_in_area(area_id)` |
| 77 | `ezweather.start_fog_in_area(area_id)` |
| 98 | `fade_camera_for_players_in_area(area_id)` |
| 105 | `ezweather.get_area_weather(area_id)` |
| 113 | `ezweather.clear_weather_in_area(area_id)` |
| 135 | `ezweather.handle_player_transfer(player_id)` |
| 142 | `ezweather.handle_player_join(player_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/logger/logger`, `scripts/ezlibs-scripts/ezbus`

No literal Net event subscriptions detected.

Net API references: `fade_player_camera`, `get_area_custom_properties`, `get_player_area`, `list_areas`, `list_players`, `set_area_custom_property`, `set_song`

> Static source scan: 149 lines, SHA-256 prefix `b1c16dc4138f3dcc`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
