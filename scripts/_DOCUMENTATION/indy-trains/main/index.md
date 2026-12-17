# 📄 `scripts/indy-trains/main.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../indy-trains/main.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 52 | `splitter(inputstr, sep)` |
| 66 | `async(p)` |
| 72 | `await(v)` |
| 78 | `summon_arriving_passenger_train(player_id)` |
| 295 | `summon_departing_passenger_train(player_id,post_id)` |
| 603 | `validate_passenger_train(area_id,train_name)` |
| 719 | `greet_conductor(bot_id,player_id)` |
| 823 | `populate_server_list()` |
| 879 | `check_servers()` |
| 894 | `spawn_conductor(area_id, object_data)` |
| 944 | `validate_cargo_train(area_id,train_name)` |
| 1049 | `run_cargo_train(area_id,train_name)` |
| 1111 | `find_trains()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/player-interface/main`

Net event subscriptions: `tick`, `actor_interaction`, `player_disconnect`, `post_selection`, `player_area_transfer`, `player_join`, `player_request`

Net API references: `animate_bot_properties`, `animate_player`, `animate_player_properties`, `close_bbs`, `create_bot`, `fade_player_camera`, `get_object_by_id`, `get_player_area`, `get_player_position`, `list_areas`, `list_objects`, `message_player`, `move_bot`, `on`, `open_board`, `play_sound_for_player`, `remove_bot`, `remove_object`, `slide_player_camera`, `transfer_player`, `transfer_server`, `unlock_player_camera`

> Static source scan: 1255 lines, SHA-256 prefix `427b3590365f9955`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
