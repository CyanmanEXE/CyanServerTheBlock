# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/instance.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/liberations/instance.lua)

## Initial enemy placement

Mission construction indexes every authored panel, spawns eligible bosses,
reserves player Spawn Points and live boss positions, and invokes
[`dark_hole_spawns.plan`](../dark_hole_spawns/index.md) for all eager Dark
Holes and buffed viruses. It creates each resulting bot once and retains its
source panel's Bot Config and encounter associations. A blocked or occupied
preferred tile can be replaced by another valid adjacent tile. A source
without a legal destination is logged with its object ID. Explicitly streamed
DEBUGLIB TEST markers use the same candidate rules when they wake.


## Versus runtime

`Mission:new` accepts optional `commander_player` and `versus_settings` after the shared instance argument. The normal `players` and `player_sessions` represent liberators only; `get_players()` includes both teams for transfer and cleanup. Human boss challenges use native PvP. Enemy-phase entry closes any boss spectator camera; the commander tick also manages guarded menu/spectator handoffs during both phases. See [Versus guide](../../VERSUS_LIBERATIONS.md).

## Waiting-player camera

`on_tick(elapsed)` checks phase readiness before polling completed liberators for a fresh L input and updating each liberator’s eligibility hint. Detachment removes its owned hint and survey. The [free-camera policy](../free_camera/index.md) keeps completed-turn movement captures intact. Shared panel-unlock cinematics suspend surveys, the enemy phase closes every survey before taking control, and terminal outcomes prevent new surveys.

## Source-declared functions

| Line | Signature |
|---:|---|
| 5 | `versus_api()` |
| 8 | `commander_api()` |
| 39 | `includes(table, value)` |
| 52 | `normalize_enemy_name(value)` |
| 63 | `apply_panel_enemy_config(panel, enemy)` |
| 73 | `apply_dark_hole_minion_health_to_bot(dark_hole, enemy)` |
| 101 | `assign_dark_hole_bot_encounter(dark_hole, enemy)` |
| 112 | `apply_dark_hole_minion_health_override(encounter_data, dark_hole, enemy)` |
| 156 | `copy_music_definition(music)` |
| 169 | `is_surrounded_battle_formation(teams, terrain)` |
| 197 | `build_encounter_data(encounter_definition, overrides, persistent_enemy)` |
| 407 | `apply_battle_visuals(data, source, mission, panel, encounter_definition, encounter_source)` |
| 422 | `resolve_panel_type(object)` |
| 452 | `is_panel(self, object)` |
| 470 | `get_active_mission_player_positions(mission)` |
| 490 | `distance_to_player_positions(positions, position)` |
| 504 | `is_debuglib_catalog_test(mission, object, object_type)` |
| 511 | `is_adjacent(position_a, position_b)` |
| 520 | `boot_player(player, isVictory, mapName)` |
| 526 | `liberate(self)` |
| 573 | `normalized_reference(value)` |
| 578 | `boss_group_ids_from_properties(properties)` |
| 593 | `object_is_associated_with_boss(properties, boss_group_id)` |
| 602 | `count_dark_holes_for_boss(self, boss_definition)` |
| 612 | `convert_indestructible_panels(self)` |
| 620 | `add_camera_focus(definition)` |
| 762 | `liberate_panel(self, player_session)` |
| 1281 | `take_enemy_turn(self)` |
| 1350 | `heal_enemy(enemy)` |
| 1546 | `Mission:new(base_area_id, new_area_id, players, max_order_points, shared_instance, commander_player, versus_settings)` |
| 2046 | `can_place_initial_enemy(x, y, z)` |
| 2156 | `refresh_debuglib_catalog_spawns(mission)` |
| 2262 | `Mission:spawn_boss(boss_id, force, triggered)` |
| 2373 | `Mission:spawn_bosses_for_cleared_dark_holes()` |
| 2383 | `Mission:handle_boss_defeated(enemy)` |
| 2440 | `Mission:set_order_points(value)` |
| 2448 | `Mission:clean_up()` |
| 2494 | `Mission:cleaning_up()` |
| 2498 | `Mission:begin()` |
| 2510 | `defer_start(id)` |
| 2581 | `finish_intro()` |
| 2628 | `Mission:on_tick(elapsed)` |
| 2702 | `Mission:handle_tile_interaction(player_id, x, y, z, button)` |
| 2735 | `Mission:handle_object_interaction(player_id, object_id, button)` |
| 2855 | `Mission:handle_actor_interaction(player_id,actor_id,button)` |
| 2863 | `Mission:handle_player_avatar_change(player_id)` |
| 2876 | `Mission:handle_player_transfer(player_id)` |
| 2914 | `Mission:handle_player_disconnect(player_id)` |
| 2971 | `Mission:get_players()` |
| 2979 | `Mission:set_versus_result(result)` |
| 2988 | `Mission:prepare_versus_cleanup()` |
| 3005 | `Mission:get_spawn_position()` |
| 3009 | `Mission:get_next_spawn_from_object(object_id)` |
| 3021 | `Mission:get_panel_at(x, y, z)` |
| 3036 | `Mission:remove_panel(panel)` |
| 3065 | `Mission:get_enemy_at(x, y, z)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/player-interface/main`, `scripts/ezlibs-custom/nebulous-liberations/liberations/free_camera`, `scripts/ezlibs-custom/nebulous-liberations/liberations/versus_battle`, `scripts/ezlibs-custom/nebulous-liberations/liberations/commander`, `scripts/logger/logger`, `scripts/libs/direction`, `scripts/ezlibs-custom/nebulous-liberations/liberations/player_session`, `scripts/ezlibs-custom/nebulous-liberations/liberations/enemy`, `scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_helpers`, `scripts/ezlibs-custom/nebulous-liberations/liberations/dark_hole_spawns`, `scripts/ezlibs-custom/nebulous-liberations/liberations/panel_encounters`, `scripts/ezlibs-custom/nebulous-liberations/liberations/loot`, `scripts/ezlibs-custom/nebulous-liberations/liberations/preloader`, `scripts/ezlibs-custom/nebulous-liberations/liberations/constants`, `scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_config`, `scripts/ezlibs-custom/nebulous-liberations/liberations/battle_scale`, `scripts/ezlibs-custom/nebulous-liberations/liberations/numbered_properties`, `scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_templates`, `scripts/ezlibs-custom/nebulous-liberations/liberations/logger`, `scripts/ezlibs-custom/nebulous-liberations/liberations/panel_registry`, `scripts/ezlibs-custom/nebulous-liberations/liberations/camera_sequence`, `scripts/ezlibs-custom/nebulous-liberations/liberations/points_gauge`, `scripts/ezlibs-custom/nebulous-liberations/liberations/hp_indicators`, `scripts/libs/emotes`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/helpers`, `scripts/activityAPI/map`

No literal Net event subscriptions detected.

Net API references: `clone_area`, `create_bot`, `create_object`, `exclude_object_for_player`, `get_area_custom_properties`, `get_area_custom_property`, `get_area_name`, `get_height`, `get_layer_count`, `get_object_by_id`, `get_object_by_name`, `get_player_area`, `get_player_name`, `get_player_position`, `get_tileset`, `include_object_for_player`, `is_player`, `is_player_in_widget`, `list_bots`, `list_objects`, `move_player_camera`, `remove_area`, `remove_bot`, `remove_object`, `set_background`, `set_bot_name`, `set_object_data`, `set_player_emote`, `set_song`, `slide_player_camera`, `unlock_player_camera`

> Static source scan: 3076 lines, SHA-256 prefix `ca3118f63ffedabd`. Named declarations include internal helpers; they are not necessarily public exports.
