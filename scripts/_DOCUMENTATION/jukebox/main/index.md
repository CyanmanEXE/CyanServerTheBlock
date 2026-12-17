# 📄 `scripts/jukebox/main.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../jukebox/main.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 40 | `load_catalog()` |
| 127 | `music_checksum(content)` |
| 139 | `write_music_file(path, content)` |
| 170 | `read_music_file(path)` |
| 225 | `load_music_data()` |
| 244 | `save_music_data()` |
| 289 | `get_music_user_key(player_id)` |
| 307 | `read_users_music_file(path)` |
| 370 | `load_users_music()` |
| 399 | `save_users_music()` |
| 459 | `is_music_unlocked(user_key, track)` |
| 468 | `get_unlocked_albums(user_key)` |
| 539 | `notify_unlocks_changed(user_key)` |
| 553 | `unlock_music(player_id, album_name, filename)` |
| 600 | `unlock_album(player_id, album_name)` |
| 648 | `apply_music_data()` |
| 690 | `navigation_pressed(ctrl, owner, action)` |
| 693 | `acquire_input(player_id)` |
| 711 | `clear_title(player_id)` |
| 716 | `draw_album_title(player_id, album_name)` |
| 743 | `record_art_path(album_name, kind)` |
| 752 | `provide_base_ui_assets(player_id)` |
| 755 | `provide(path)` |
| 777 | `add_static_ui(player_id, name)` |
| 784 | `add_record_ui(player_id, album_name, kind)` |
| 849 | `slow_record(player_id, sprite_id)` |
| 868 | `rotate_record(player_id)` |
| 890 | `update_list_window(session)` |
| 903 | `clear_track_list(player_id)` |
| 910 | `draw_track_list(player_id)` |
| 955 | `select_preview(player_id, index)` |
| 1004 | `refresh_unlocked_sessions(user_key)` |
| 1077 | `change_album(player_id, direction)` |
| 1103 | `change_track(player_id, direction)` |
| 1116 | `requestJukeboxSong(player_id, index)` |
| 1180 | `spawnJukeboxUI(player_id)` |
| 1206 | `removeJukeboxUI(player_id, session)` |
| 1231 | `openJukeboxMenu(player_id, area_id, object_id, on_close, options)` |
| 1290 | `closeJukeboxMenu(player_id, suppress_callback)` |
| 1315 | `open_jukebox_ui(player_id, on_close, object_id, options)` |
| 1331 | `close_jukebox_ui(player_id)` |
| 1500 | `get_tracks()` |
| 1503 | `get_albums()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/logger/logger`, `scripts/jukebox/utils`, `scripts/net-games/main`, `scripts/utils/event-emitter`, `scripts/jukebox/constants/ui-data`, `scripts/player-interface/main`, `scripts/displayer/displayer`

Net event subscriptions: `player_area_transfer`, `tick`, `object_interaction`, `player_disconnect`

Net API references: `get_object_by_id`, `get_player_area`, `get_player_secret`, `get_song`, `is_player`, `list_areas`, `list_objects`, `on`, `player_dealloc_sprite`, `provide_asset`, `provide_asset_for_player`, `set_song`

> Static source scan: 1517 lines, SHA-256 prefix `2a2f47b83cc2d3d3`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
