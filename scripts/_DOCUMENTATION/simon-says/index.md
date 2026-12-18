# 📄 `scripts/simon-says.lua`

[🏠 Documentation home](../index.md) · [⬆ Parent folder](../index.md) · [Source](../../simon-says.lua)

## Activity reservation

After the player accepts the invitation, CyberSimon uses EzLobby.start_solo and commits a one-player simon-says lobby before taking input or displaying the board. It automatically withdraws unrelated independent waiting registrations and incompatible parties, but cannot start during any active/launching game or linked ready check. The reservation survives instructions, countdown and cleanup; it is released after UI/input cleanup, or on disconnect. Area departure cancels play instead of restoring the old position in a different map. Delayed countdown/input callbacks check the active reservation.

## Source-declared functions

| Line | Signature |
|---:|---|
| 35 | `async(p)` |
| 39 | `await(v)` |
| 41 | `removeValue(array, valueToRemove)` |
| 84 | `is_simon_button(name)` |
| 102 | `move_player_to(player_id, x, y, z)` |
| 113 | `position_player_for_simon(player_id, simon, p)` |
| 128 | `restore_player_placement(player_id, p)` |
| 143 | `jiggle_indicator(player_id, simon, indicator_state)` |
| 167 | `spawn_simon()` |
| 256 | `simon_says_press(player_id)` |
| 294 | `end_game_cleanup(player_id, reason, simon)` |
| 328 | `greet_simon(actor_id, player_id)` |
| 393 | `current()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/player-interface/main`, `scripts/logger/logger`, `scripts/net-games/main`

Net event subscriptions: `player_disconnect`, `actor_interaction`, `virtual_input`, `countdown_ended`

Net API references: `animate_bot_properties`, `animate_player`, `create_bot`, `fade_player_camera`, `get_object_by_id`, `get_player_area`, `get_player_direction`, `get_player_position`, `list_areas`, `list_objects`, `message_player`, `move_bot`, `on`, `play_sound_for_player`, `remove_object`

> Static source scan: 517 lines, SHA-256 prefix `6e9a79d835500a50`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.



## 📚 Complete local navigation

| Component | Reference |
|---|---|
| `README.md` | [Open](README.md) |
