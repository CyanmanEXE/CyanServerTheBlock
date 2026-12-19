# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/instance.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/liberations/instance.lua)

## Versus runtime

`Mission:new` accepts optional `commander_player` and `versus_settings` after the shared instance argument. The normal `players` and `player_sessions` represent liberators only; `get_players()` includes both teams for transfer and cleanup. Human boss challenges use native PvP. Enemy-phase entry closes any boss spectator camera; the commander tick also manages guarded menu/spectator handoffs during both phases. See [Versus guide](../../VERSUS_LIBERATIONS.md).

## Source-declared functions

| Line | Signature |
|---:|---|
| 5 | `versus_api()` |
| 8 | `commander_api()` |
| 38 | `includes(table, value)` |
| 51 | `normalize_enemy_name(value)` |
| 62 | `apply_panel_enemy_config(panel, enemy)` |
| 72 | `apply_dark_hole_minion_health_to_bot(dark_hole, enemy)` |
| 100 | `assign_dark_hole_bot_encounter(dark_hole, enemy)` |
| 111 | `apply_dark_hole_minion_health_override(encounter_data, dark_hole, enemy)` |
| 155 | `copy_music_definition(music)` |
| 168 | `is_surrounded_battle_formation(teams, terrain)` |
| 196 | `build_encounter_data(encounter_definition, overrides, persistent_enemy)` |
| 386 | `apply_battle_visuals(data, source, mission, panel, encounter_definition, encounter_source)` |
| 401 | `resolve_panel_type(object)` |
| 431 | `is_panel(self, object)` |
| 449 | `get_active_mission_player_positions(mission)` |
| 469 | `distance_to_player_positions(positions, position)` |
| 483 | `is_debuglib_catalog_test(mission, object, object_type)` |
| 490 | `is_adjacent(position_a, position_b)` |
| 499 | `boot_player(player, isVictory, mapName)` |
| 505 | `liberate(self)` |
| 551 | `normalized_reference(value)` |
| 556 | `boss_group_ids_from_properties(properties)` |
| 571 | `object_is_associated_with_boss(properties, boss_group_id)` |
| 580 | `count_dark_holes_for_boss(self, boss_definition)` |
| 590 | `convert_indestructible_panels(self)` |
| 598 | `add_camera_focus(definition)` |
| 739 | `liberate_panel(self, player_session)` |
| 1258 | `take_enemy_turn(self)` |
| 1325 | `heal_enemy(enemy)` |
| 1489 | `Mission:new(base_area_id, new_area_id, players, max_order_points, shared_instance, commander_player, versus_settings)` |
| 2064 | `refresh_debuglib_catalog_spawns(mission)` |
| 2170 | `Mission:spawn_boss(boss_id, force, triggered)` |
| 2281 | `Mission:spawn_bosses_for_cleared_dark_holes()` |
| 2291 | `Mission:handle_boss_defeated(enemy)` |
| 2348 | `Mission:set_order_points(value)` |
| 2356 | `Mission:clean_up()` |
| 2402 | `Mission:cleaning_up()` |
| 2406 | `Mission:begin()` |
| 2418 | `defer_start(id)` |
| 2489 | `finish_intro()` |
| 2536 | `Mission:on_tick(elapsed)` |
| 2608 | `Mission:handle_tile_interaction(player_id, x, y, z, button)` |
| 2636 | `Mission:handle_object_interaction(player_id, object_id, button)` |
| 2751 | `Mission:handle_actor_interaction(player_id,actor_id,button)` |
| 2759 | `Mission:handle_player_avatar_change(player_id)` |
| 2772 | `Mission:handle_player_transfer(player_id)` |
| 2810 | `Mission:handle_player_disconnect(player_id)` |
| 2865 | `Mission:get_players()` |
| 2873 | `Mission:set_versus_result(result)` |
| 2881 | `Mission:prepare_versus_cleanup()` |
| 2898 | `Mission:get_spawn_position()` |
| 2902 | `Mission:get_next_spawn_from_object(object_id)` |
| 2914 | `Mission:get_panel_at(x, y, z)` |
| 2929 | `Mission:remove_panel(panel)` |
| 2958 | `Mission:get_enemy_at(x, y, z)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/player-interface/main`, `scripts/ezlibs-custom/nebulous-liberations/liberations/free_camera`, `scripts/ezlibs-custom/nebulous-liberations/liberations/versus_battle`, `scripts/ezlibs-custom/nebulous-liberations/liberations/commander`, `scripts/logger/logger`, `scripts/libs/direction`, `scripts/ezlibs-custom/nebulous-liberations/liberations/player_session`, `scripts/ezlibs-custom/nebulous-liberations/liberations/enemy`, `scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_helpers`, `scripts/ezlibs-custom/nebulous-liberations/liberations/panel_encounters`, `scripts/ezlibs-custom/nebulous-liberations/liberations/loot`, `scripts/ezlibs-custom/nebulous-liberations/liberations/preloader`, `scripts/ezlibs-custom/nebulous-liberations/liberations/constants`, `scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_config`, `scripts/ezlibs-custom/nebulous-liberations/liberations/battle_scale`, `scripts/ezlibs-custom/nebulous-liberations/liberations/numbered_properties`, `scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_templates`, `scripts/ezlibs-custom/nebulous-liberations/liberations/logger`, `scripts/ezlibs-custom/nebulous-liberations/liberations/panel_registry`, `scripts/ezlibs-custom/nebulous-liberations/liberations/camera_sequence`, `scripts/ezlibs-custom/nebulous-liberations/liberations/points_gauge`, `scripts/ezlibs-custom/nebulous-liberations/liberations/hp_indicators`, `scripts/libs/emotes`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/helpers`, `scripts/activityAPI/map`

No literal Net event subscriptions detected.

Net API references: `clone_area`, `create_bot`, `create_object`, `exclude_object_for_player`, `get_area_custom_properties`, `get_area_custom_property`, `get_area_name`, `get_height`, `get_layer_count`, `get_object_by_id`, `get_object_by_name`, `get_player_area`, `get_player_position`, `get_tileset`, `include_object_for_player`, `is_player`, `is_player_in_widget`, `list_bots`, `list_objects`, `move_player_camera`, `remove_area`, `remove_bot`, `remove_object`, `set_background`, `set_bot_name`, `set_object_data`, `set_player_emote`, `set_song`, `slide_player_camera`, `unlock_player_camera`

> Static source scan: 2969 lines, SHA-256 prefix `20cdcaaac6190d8d`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
