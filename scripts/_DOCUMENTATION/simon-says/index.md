# 📄 `scripts/simon-says.lua`

[🏠 Documentation home](../index.md) · [⬆ Parent folder](../index.md) · [Source](../../simon-says.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 32 | `async(p)` |
| 36 | `await(v)` |
| 38 | `removeValue(array, valueToRemove)` |
| 81 | `is_simon_button(name)` |
| 99 | `move_player_to(player_id, x, y, z)` |
| 110 | `position_player_for_simon(player_id, simon, p)` |
| 125 | `restore_player_placement(player_id, p)` |
| 140 | `jiggle_indicator(player_id, simon, indicator_state)` |
| 164 | `spawn_simon()` |
| 250 | `simon_says_press(player_id)` |
| 286 | `end_game_cleanup(player_id, reason, simon)` |
| 315 | `greet_simon(actor_id, player_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/player-interface/main`, `scripts/logger/logger`, `scripts/net-games/main`

Net event subscriptions: `player_disconnect`, `actor_interaction`, `virtual_input`, `countdown_ended`

Net API references: `animate_bot_properties`, `animate_player`, `create_bot`, `fade_player_camera`, `get_object_by_id`, `get_player_area`, `get_player_direction`, `get_player_position`, `list_areas`, `list_objects`, `message_player`, `move_bot`, `on`, `play_sound_for_player`, `remove_object`

> Static source scan: 517 lines, SHA-256 prefix `6e9a79d835500a50`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.



## 📚 Complete local navigation

| Component | Reference |
|---|---|
| `README.md` | [Open](README.md) |
