# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/instance.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/liberations/instance.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 30 | `includes(table, value)` |
| 43 | `normalize_enemy_name(value)` |
| 54 | `apply_panel_enemy_config(panel, enemy)` |
| 64 | `apply_dark_hole_minion_health_to_bot(dark_hole, enemy)` |
| 92 | `assign_dark_hole_bot_encounter(dark_hole, enemy)` |
| 102 | `apply_dark_hole_minion_health_override(encounter_data, dark_hole, enemy)` |
| 146 | `copy_music_definition(music)` |
| 159 | `is_surrounded_battle_formation(teams, terrain)` |
| 187 | `build_encounter_data(encounter_definition, overrides, persistent_enemy)` |
| 377 | `apply_battle_visuals(data, source, mission, panel, encounter_definition, encounter_source)` |
| 392 | `resolve_panel_type(object)` |
| 422 | `is_panel(self, object)` |
| 440 | `get_active_mission_player_positions(mission)` |
| 460 | `distance_to_player_positions(positions, position)` |
| 474 | `is_debuglib_catalog_test(mission, object, object_type)` |
| 481 | `is_adjacent(position_a, position_b)` |
| 490 | `boot_player(player, isVictory, mapName)` |
| 496 | `liberate(self)` |
| 538 | `normalized_reference(value)` |
| 543 | `boss_group_ids_from_properties(properties)` |
| 558 | `object_is_associated_with_boss(properties, boss_group_id)` |
| 567 | `count_dark_holes_for_boss(self, boss_definition)` |
| 577 | `convert_indestructible_panels(self)` |
| 585 | `add_camera_focus(definition)` |
| 726 | `liberate_panel(self, player_session)` |
| 1220 | `take_enemy_turn(self)` |
| 1413 | `Mission:new(base_area_id, new_area_id, players, max_order_points, shared_instance)` |
| 1979 | `refresh_debuglib_catalog_spawns(mission)` |
| 2085 | `Mission:spawn_boss(boss_id, force, triggered)` |
| 2185 | `Mission:spawn_bosses_for_cleared_dark_holes()` |
| 2195 | `Mission:handle_boss_defeated(enemy)` |
| 2252 | `Mission:set_order_points(value)` |
| 2260 | `Mission:clean_up()` |
| 2305 | `Mission:cleaning_up()` |
| 2309 | `Mission:begin()` |
| 2321 | `defer_start(id)` |
| 2387 | `finish_intro()` |
| 2434 | `Mission:on_tick(elapsed)` |
| 2500 | `Mission:handle_tile_interaction(player_id, x, y, z, button)` |
| 2527 | `Mission:handle_object_interaction(player_id, object_id, button)` |
| 2641 | `Mission:handle_player_avatar_change(player_id)` |
| 2653 | `Mission:handle_player_transfer(player_id)` |
| 2691 | `Mission:handle_player_disconnect(player_id)` |
| 2737 | `Mission:get_players()` |
| 2741 | `Mission:get_spawn_position()` |
| 2745 | `Mission:get_next_spawn_from_object(object_id)` |
| 2757 | `Mission:get_panel_at(x, y, z)` |
| 2772 | `Mission:remove_panel(panel)` |
| 2801 | `Mission:get_enemy_at(x, y, z)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/player-interface/main`, `scripts/ezlibs-custom/nebulous-liberations/liberations/free_camera`, `scripts/logger/logger`, `scripts/libs/direction`, `scripts/ezlibs-custom/nebulous-liberations/liberations/player_session`, `scripts/ezlibs-custom/nebulous-liberations/liberations/enemy`, `scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_helpers`, `scripts/ezlibs-custom/nebulous-liberations/liberations/panel_encounters`, `scripts/ezlibs-custom/nebulous-liberations/liberations/loot`, `scripts/ezlibs-custom/nebulous-liberations/liberations/preloader`, `scripts/ezlibs-custom/nebulous-liberations/liberations/constants`, `scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_config`, `scripts/ezlibs-custom/nebulous-liberations/liberations/battle_scale`, `scripts/ezlibs-custom/nebulous-liberations/liberations/numbered_properties`, `scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_templates`, `scripts/ezlibs-custom/nebulous-liberations/liberations/logger`, `scripts/ezlibs-custom/nebulous-liberations/liberations/panel_registry`, `scripts/ezlibs-custom/nebulous-liberations/liberations/camera_sequence`, `scripts/ezlibs-custom/nebulous-liberations/liberations/points_gauge`, `scripts/ezlibs-custom/nebulous-liberations/liberations/hp_indicators`, `scripts/libs/emotes`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/ezmapinstance`

No literal Net event subscriptions detected.

Net API references: `clone_area`, `create_bot`, `create_object`, `exclude_object_for_player`, `get_area_custom_properties`, `get_area_custom_property`, `get_area_name`, `get_height`, `get_layer_count`, `get_object_by_id`, `get_object_by_name`, `get_player_area`, `get_player_position`, `get_tileset`, `include_object_for_player`, `is_player`, `is_player_in_widget`, `list_bots`, `list_objects`, `move_player_camera`, `remove_area`, `remove_bot`, `remove_object`, `set_background`, `set_bot_name`, `set_object_data`, `set_player_emote`, `set_song`, `slide_player_camera`, `unlock_player_camera`

> Static source scan: 2812 lines, SHA-256 prefix `bb3a800106c8bcee`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
