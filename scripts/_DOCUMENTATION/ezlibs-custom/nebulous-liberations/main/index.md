# 📄 `scripts/ezlibs-custom/nebulous-liberations/main.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../ezlibs-custom/nebulous-liberations/main.lua)

## Mission admission

Selecting a mission while in a different activity-tagged party is treated as solo admission; a successful solo reservation replaces unrelated waiting registration and incompatible party membership. A compatible social or Liberation party follows the usual leader, mission destination and ready-check rules. EzLobby.open handles group admission, including optional widget checks for recruits. Liberation encounters use EzLobby.initiate_encounter in native mode, verifying the exact active reservation before calling the engine.

## Source-declared functions

| Line | Signature |
|---:|---|
| 54 | `get_spawn_direction(spawn)` |
| 68 | `transfer_players_to_new_instance(base_area, roster, return_destination)` |
| 228 | `LibPlugin.spawn_boss(instance_area_id, boss_id)` |
| 242 | `LibPlugin.start_game_for_player(player_id, liberation_id, return_destination)` |
| 245 | `fail(reason)` |
| 273 | `launch_if_ready()` |
| 320 | `detect_door_interaction(area_id, player_id, object_id, button)` |
| 345 | `loaded_area_id(reference)` |
| 357 | `safe_respawn_position(area_id)` |
| 367 | `remove_instance(area_id)` |
| 476 | `LibPlugin.on_tick(delta_time)` |
| 541 | `LibPlugin.handle_tile_interaction(player_id, x, y, z, button)` |
| 548 | `LibPlugin.handle_object_interaction(player_id, object_id, button)` |
| 566 | `LibPlugin.handle_textbox_response(player_id, response)` |
| 573 | `LibPlugin.handle_battle_results(...)` |
| 600 | `LibPlugin.handle_battle_exit(...)` |
| 627 | `LibPlugin.handle_player_avatar_change(player_id, details)` |
| 636 | `LibPlugin.handle_player_transfer(player_id)` |
| 714 | `LibPlugin.handle_player_request(player_id, data)` |
| 720 | `LibPlugin.handle_player_disconnect(player_id)` |
| 731 | `LibPlugin.handle_player_move(player_id, x, y, z)` |
| 749 | `resolve_area_reference(area_reference, area_ids)` |
| 772 | `register_waiting_area(source_area_id, source_area_name, waiting_area, respawn_area, area_ids)` |
| 799 | `initialize_areas()` |
| 901 | `configure_npc(obj)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/logger/logger`, `scripts/ezlibs-scripts/ezmapinstance`, `scripts/ezlibs-custom/nebulous-liberations/player`, `scripts/ezlibs-custom/nebulous-liberations/liberations/instance`, `scripts/ezlibs-scripts/ezparty`, `scripts/ezlibs-scripts/ezlobby`, `scripts/ezlibs-custom/nebulous-liberations/liberations/gate_party`, `scripts/ezlibs-custom/nebulous-liberations/liberations/constants`, `scripts/ezlibs-custom/nebulous-liberations/liberations/validation`, `scripts/ezlibs-custom/nebulous-liberations/liberations/panel_registry`, `scripts/ezlibs-custom/nebulous-liberations/liberations/tileset_embedder`, `scripts/ezlibs-scripts/ezcache`, `scripts/ezlibs-custom/nebulous-liberations/liberations/mission_selector`

No literal Net event subscriptions detected.

Net API references: `get_area_custom_properties`, `get_area_name`, `get_object_by_id`, `get_object_by_name`, `get_player_area`, `get_player_position`, `get_spawn_position`, `get_tileset`, `list_areas`, `list_objects`, `transfer_player`

> Static source scan: 976 lines, SHA-256 prefix `830627741d021a70`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
