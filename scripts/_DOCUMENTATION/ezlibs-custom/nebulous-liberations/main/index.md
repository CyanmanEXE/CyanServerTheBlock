# 📄 `scripts/ezlibs-custom/nebulous-liberations/main.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../ezlibs-custom/nebulous-liberations/main.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 55 | `get_spawn_direction(spawn)` |
| 69 | `transfer_players_to_new_instance(base_area, roster, return_destination)` |
| 229 | `LibPlugin.spawn_boss(instance_area_id, boss_id)` |
| 243 | `LibPlugin.start_game_for_player(player_id, liberation_id, return_destination)` |
| 246 | `fail(reason)` |
| 277 | `launch_if_ready()` |
| 324 | `detect_door_interaction(area_id, player_id, object_id, button)` |
| 349 | `loaded_area_id(reference)` |
| 361 | `safe_respawn_position(area_id)` |
| 371 | `remove_instance(area_id)` |
| 480 | `LibPlugin.on_tick(delta_time)` |
| 545 | `LibPlugin.handle_tile_interaction(player_id, x, y, z, button)` |
| 552 | `LibPlugin.handle_object_interaction(player_id, object_id, button)` |
| 570 | `LibPlugin.handle_textbox_response(player_id, response)` |
| 577 | `LibPlugin.handle_battle_results(...)` |
| 604 | `LibPlugin.handle_battle_exit(...)` |
| 631 | `LibPlugin.handle_player_avatar_change(player_id, details)` |
| 640 | `LibPlugin.handle_player_transfer(player_id)` |
| 718 | `LibPlugin.handle_player_request(player_id, data)` |
| 724 | `LibPlugin.handle_player_disconnect(player_id)` |
| 735 | `LibPlugin.handle_player_move(player_id, x, y, z)` |
| 753 | `resolve_area_reference(area_reference, area_ids)` |
| 776 | `register_waiting_area(source_area_id, source_area_name, waiting_area, respawn_area, area_ids)` |
| 803 | `initialize_areas()` |
| 905 | `configure_npc(obj)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/logger/logger`, `scripts/ezlibs-scripts/ezmapinstance`, `scripts/ezlibs-custom/nebulous-liberations/player`, `scripts/ezlibs-custom/nebulous-liberations/liberations/instance`, `scripts/ezlibs-scripts/ezparty`, `scripts/ezlibs-scripts/ezlobby`, `scripts/ezlibs-custom/nebulous-liberations/liberations/gate_party`, `scripts/ezlibs-custom/nebulous-liberations/liberations/constants`, `scripts/ezlibs-custom/nebulous-liberations/liberations/validation`, `scripts/ezlibs-custom/nebulous-liberations/liberations/panel_registry`, `scripts/ezlibs-custom/nebulous-liberations/liberations/tileset_embedder`, `scripts/ezlibs-scripts/ezcache`, `scripts/ezlibs-custom/nebulous-liberations/liberations/mission_selector`

No literal Net event subscriptions detected.

Net API references: `get_area_custom_properties`, `get_area_name`, `get_object_by_id`, `get_object_by_name`, `get_player_area`, `get_player_position`, `get_spawn_position`, `get_tileset`, `list_areas`, `list_objects`, `transfer_player`

> Static source scan: 974 lines, SHA-256 prefix `6126173477830dd0`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
