# 📄 `scripts/ezlibs-custom/nebulous-liberations/main.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../ezlibs-custom/nebulous-liberations/main.lua)

## Mission admission

Selecting a mission while in a different activity-tagged party is treated as solo admission; a successful solo reservation replaces unrelated waiting registration and incompatible party membership. A compatible social or Liberation party follows the usual leader, mission destination and ready-check rules. EzLobby.open handles group admission, including optional widget checks for recruits. Liberation encounters use EzLobby.initiate_encounter in native mode, verifying the exact active reservation before calling the engine.

## Cooperative and versus admission

The optional launch options table accepts `mode` (`cooperative` or `versus`), `boss_hp`, and `liberator_hp`. Cooperative allows eight participants. Versus allows 2–9 participants and exactly one boss. `LibPlugin.choose_mode_for_player` opens the leader-only [unified settings menu](../liberations/host_settings/index.md), then opens the shared [mission ready menu](../liberations/team_selection/index.md). PvE supports one to eight players and every participant, including the host, must explicitly select Ready. Live member statuses and the ready count update without requiring team choices or PvP health settings. Solo and DEBUGLIB skip mode selection but still open the ready check. PvP opens Choose Your Team. Both menu-based flows use the same 120-second reservation and cancel on roster changes. Trusted script callers may provide `commander_id` for a preassigned boss with individual recruit consent. If the mission ready menu cannot open for every participant, its waiting reservations and menus are released. The opening failure is logged with the mission and original reason in the shared main logger; the host receives one failure message, not a second cancellation message. See [Versus guide](../VERSUS_LIBERATIONS.md).

## Source-declared functions

| Line | Signature |
|---:|---|
| 56 | `get_spawn_direction(spawn)` |
| 70 | `transfer_players_to_new_instance(base_area, roster, return_destination)` |
| 247 | `LibPlugin.spawn_boss(instance_area_id, boss_id)` |
| 263 | `LibPlugin.start_game_for_player(player_id, liberation_id, return_destination, options)` |
| 266 | `fail(reason)` |
| 321 | `launch_if_ready()` |
| 390 | `LibPlugin.choose_mode_for_player(player_id, liberation_id, return_destination)` |
| 396 | `valid()` |
| 432 | `detect_door_interaction(area_id, player_id, object_id, button)` |
| 459 | `loaded_area_id(reference)` |
| 471 | `safe_respawn_position(area_id)` |
| 593 | `versus_result_ready(instance,elapsed)` |
| 633 | `LibPlugin.on_tick(delta_time)` |
| 700 | `LibPlugin.handle_tile_interaction(player_id, x, y, z, button)` |
| 707 | `LibPlugin.handle_object_interaction(player_id, object_id, button)` |
| 725 | `LibPlugin.handle_actor_interaction(player_id,actor_id,button)` |
| 732 | `LibPlugin.handle_textbox_response(player_id, response)` |
| 739 | `LibPlugin.handle_battle_results(...)` |
| 766 | `LibPlugin.handle_battle_exit(...)` |
| 793 | `LibPlugin.handle_player_avatar_change(player_id, details)` |
| 802 | `LibPlugin.handle_player_transfer(player_id)` |
| 880 | `LibPlugin.handle_player_request(player_id, data)` |
| 886 | `LibPlugin.handle_player_disconnect(player_id)` |
| 897 | `LibPlugin.handle_player_move(player_id, x, y, z)` |
| 915 | `resolve_area_reference(area_reference, area_ids)` |
| 938 | `register_waiting_area(source_area_id, source_area_name, waiting_area, respawn_area, area_ids)` |
| 965 | `initialize_areas()` |
| 1067 | `configure_npc(obj)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/logger/logger`, `scripts/activityAPI/map`, `scripts/ezlibs-custom/nebulous-liberations/player`, `scripts/ezlibs-custom/nebulous-liberations/liberations/instance`, `scripts/activityAPI/lobby`, `scripts/ezlibs-custom/nebulous-liberations/liberations/gate_party`, `scripts/ezlibs-custom/nebulous-liberations/liberations/constants`, `scripts/ezlibs-custom/nebulous-liberations/liberations/spawn_plan`, `scripts/ezlibs-custom/nebulous-liberations/liberations/validation`, `scripts/ezlibs-custom/nebulous-liberations/liberations/panel_registry`, `scripts/ezlibs-custom/nebulous-liberations/liberations/tileset_embedder`, `scripts/ezlibs-custom/nebulous-liberations/liberations/versus_battle`, `scripts/ezlibs-custom/nebulous-liberations/liberations/team_selection`, `scripts/ezlibs-custom/nebulous-liberations/liberations/host_settings`, `scripts/player-interface/main`, `scripts/net-games/menuAPI/main`, `scripts/ezlibs-scripts/ezcache`

No literal Net event subscriptions detected.

Net API references: `get_area_custom_properties`, `get_area_name`, `get_object_by_id`, `get_object_by_name`, `get_player_area`, `get_player_position`, `get_spawn_position`, `get_tileset`, `is_player`, `is_player_battling`, `list_areas`, `list_objects`, `transfer_player`

> Static source scan: 1136 lines, SHA-256 prefix `bb0b63afe6b730a5`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
