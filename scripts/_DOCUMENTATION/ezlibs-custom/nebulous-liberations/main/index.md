# 📄 `scripts/ezlibs-custom/nebulous-liberations/main.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../ezlibs-custom/nebulous-liberations/main.lua)

## Mission admission

Selecting a mission while in a different activity-tagged party is treated as solo admission; a successful solo reservation replaces unrelated waiting registration and incompatible party membership. A compatible social or Liberation party follows the usual leader, mission destination and ready-check rules. EzLobby.open handles group admission, including optional widget checks for recruits. Liberation encounters use EzLobby.initiate_encounter in native mode, verifying the exact active reservation before calling the engine.

## Versus admission

The optional launch options table accepts `mode` (`cooperative` or `versus`), `boss_hp`, and `liberator_hp`. Cooperative allows eight participants. Versus allows 2–9 participants and exactly one boss. `LibPlugin.choose_mode_for_player` opens the leader-only mode and HP menus, then the live team-selection lobby. Trusted script callers may provide `commander_id` for a preassigned boss with individual recruit consent. If team selection cannot open for every participant, its waiting reservations and menus are released. The opening failure is logged with the mission and original reason in the shared main logger; the host receives one failure message, not a second cancellation message. See [Versus guide](../VERSUS_LIBERATIONS.md).

## Source-declared functions

| Line | Signature |
|---:|---|
| 56 | `get_spawn_direction(spawn)` |
| 70 | `transfer_players_to_new_instance(base_area, roster, return_destination)` |
| 247 | `LibPlugin.spawn_boss(instance_area_id, boss_id)` |
| 263 | `LibPlugin.start_game_for_player(player_id, liberation_id, return_destination, options)` |
| 266 | `fail(reason)` |
| 320 | `launch_if_ready()` |
| 388 | `LibPlugin.choose_mode_for_player(player_id, liberation_id, return_destination)` |
| 394 | `valid()` |
| 408 | `pick_hp(title,done)` |
| 440 | `detect_door_interaction(area_id, player_id, object_id, button)` |
| 467 | `loaded_area_id(reference)` |
| 479 | `safe_respawn_position(area_id)` |
| 489 | `remove_instance(area_id)` |
| 601 | `versus_result_ready(instance,elapsed)` |
| 641 | `LibPlugin.on_tick(delta_time)` |
| 708 | `LibPlugin.handle_tile_interaction(player_id, x, y, z, button)` |
| 715 | `LibPlugin.handle_object_interaction(player_id, object_id, button)` |
| 733 | `LibPlugin.handle_actor_interaction(player_id,actor_id,button)` |
| 740 | `LibPlugin.handle_textbox_response(player_id, response)` |
| 747 | `LibPlugin.handle_battle_results(...)` |
| 774 | `LibPlugin.handle_battle_exit(...)` |
| 801 | `LibPlugin.handle_player_avatar_change(player_id, details)` |
| 810 | `LibPlugin.handle_player_transfer(player_id)` |
| 888 | `LibPlugin.handle_player_request(player_id, data)` |
| 894 | `LibPlugin.handle_player_disconnect(player_id)` |
| 905 | `LibPlugin.handle_player_move(player_id, x, y, z)` |
| 923 | `resolve_area_reference(area_reference, area_ids)` |
| 946 | `register_waiting_area(source_area_id, source_area_name, waiting_area, respawn_area, area_ids)` |
| 973 | `initialize_areas()` |
| 1075 | `configure_npc(obj)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/logger/logger`, `scripts/activityAPI/map`, `scripts/ezlibs-custom/nebulous-liberations/player`, `scripts/ezlibs-custom/nebulous-liberations/liberations/instance`, `scripts/activityAPI/lobby`, `scripts/ezlibs-custom/nebulous-liberations/liberations/gate_party`, `scripts/ezlibs-custom/nebulous-liberations/liberations/constants`, `scripts/ezlibs-custom/nebulous-liberations/liberations/spawn_plan`, `scripts/ezlibs-custom/nebulous-liberations/liberations/validation`, `scripts/ezlibs-custom/nebulous-liberations/liberations/panel_registry`, `scripts/ezlibs-custom/nebulous-liberations/liberations/tileset_embedder`, `scripts/ezlibs-custom/nebulous-liberations/liberations/versus_battle`, `scripts/ezlibs-custom/nebulous-liberations/liberations/team_selection`, `scripts/net-games/menuAPI/main`, `scripts/player-interface/main`, `scripts/ezlibs-scripts/ezcache`, `scripts/ezlibs-custom/nebulous-liberations/liberations/mission_selector`

No literal Net event subscriptions detected.

Net API references: `get_area_custom_properties`, `get_area_name`, `get_object_by_id`, `get_object_by_name`, `get_player_area`, `get_player_position`, `get_spawn_position`, `get_tileset`, `is_player`, `is_player_battling`, `list_areas`, `list_objects`, `transfer_player`

> Static source scan: 1144 lines, SHA-256 prefix `5f3f91775f123e11`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
