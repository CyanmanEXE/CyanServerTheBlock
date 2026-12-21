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

## Guarded panel interactions

Tile and object interaction handlers reject input while a native textbox/widget is open, a managed PlayerControl session is active, or the named `liberation:turn` capture is still held. These checks precede acquisition of the turn capture, panel selection and prompt creation. A duplicate A interaction packet must not re-enter the panel flow, clear its selection or release another in-flight action's capture. Normal cancellation/completion releases its own capture; MenuAPI handles menu-level input ownership and settle/release guards.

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
| 572 | `normalized_reference(value)` |
| 577 | `boss_group_ids_from_properties(properties)` |
| 592 | `object_is_associated_with_boss(properties, boss_group_id)` |
| 601 | `count_dark_holes_for_boss(self, boss_definition)` |
| 611 | `convert_indestructible_panels(self)` |
| 619 | `add_camera_focus(definition)` |
| 760 | `liberate_panel(self, player_session)` |
| 1279 | `take_enemy_turn(self)` |
| 1346 | `heal_enemy(enemy)` |
| 1543 | `Mission:new(base_area_id, new_area_id, players, max_order_points, shared_instance, commander_player, versus_settings)` |
| 2043 | `can_place_initial_enemy(x, y, z)` |
| 2153 | `refresh_debuglib_catalog_spawns(mission)` |
| 2259 | `Mission:spawn_boss(boss_id, force, triggered)` |
| 2370 | `Mission:spawn_bosses_for_cleared_dark_holes()` |
| 2380 | `Mission:handle_boss_defeated(enemy)` |
| 2437 | `Mission:set_order_points(value)` |
| 2445 | `Mission:clean_up()` |
| 2491 | `Mission:cleaning_up()` |
| 2495 | `Mission:begin()` |
| 2507 | `defer_start(id)` |
| 2578 | `finish_intro()` |
| 2625 | `Mission:on_tick(elapsed)` |
| 2697 | `Mission:handle_tile_interaction(player_id, x, y, z, button)` |
| 2730 | `Mission:handle_object_interaction(player_id, object_id, button)` |
| 2850 | `Mission:handle_actor_interaction(player_id,actor_id,button)` |
| 2858 | `Mission:handle_player_avatar_change(player_id)` |
| 2871 | `Mission:handle_player_transfer(player_id)` |
| 2909 | `Mission:handle_player_disconnect(player_id)` |
| 2964 | `Mission:get_players()` |
| 2972 | `Mission:set_versus_result(result)` |
| 2980 | `Mission:prepare_versus_cleanup()` |
| 2997 | `Mission:get_spawn_position()` |
| 3001 | `Mission:get_next_spawn_from_object(object_id)` |
| 3013 | `Mission:get_panel_at(x, y, z)` |
| 3028 | `Mission:remove_panel(panel)` |
| 3057 | `Mission:get_enemy_at(x, y, z)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/player-interface/main`, `scripts/ezlibs-custom/nebulous-liberations/liberations/free_camera`, `scripts/ezlibs-custom/nebulous-liberations/liberations/versus_battle`, `scripts/ezlibs-custom/nebulous-liberations/liberations/commander`, `scripts/logger/logger`, `scripts/libs/direction`, `scripts/ezlibs-custom/nebulous-liberations/liberations/player_session`, `scripts/ezlibs-custom/nebulous-liberations/liberations/enemy`, `scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_helpers`, `scripts/ezlibs-custom/nebulous-liberations/liberations/dark_hole_spawns`, `scripts/ezlibs-custom/nebulous-liberations/liberations/panel_encounters`, `scripts/ezlibs-custom/nebulous-liberations/liberations/loot`, `scripts/ezlibs-custom/nebulous-liberations/liberations/preloader`, `scripts/ezlibs-custom/nebulous-liberations/liberations/constants`, `scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_config`, `scripts/ezlibs-custom/nebulous-liberations/liberations/battle_scale`, `scripts/ezlibs-custom/nebulous-liberations/liberations/numbered_properties`, `scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_templates`, `scripts/ezlibs-custom/nebulous-liberations/liberations/logger`, `scripts/ezlibs-custom/nebulous-liberations/liberations/panel_registry`, `scripts/ezlibs-custom/nebulous-liberations/liberations/camera_sequence`, `scripts/ezlibs-custom/nebulous-liberations/liberations/points_gauge`, `scripts/ezlibs-custom/nebulous-liberations/liberations/hp_indicators`, `scripts/libs/emotes`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/helpers`, `scripts/activityAPI/map`

No literal Net event subscriptions detected.

Net API references: `clone_area`, `create_bot`, `create_object`, `exclude_object_for_player`, `get_area_custom_properties`, `get_area_custom_property`, `get_area_name`, `get_height`, `get_layer_count`, `get_object_by_id`, `get_object_by_name`, `get_player_area`, `get_player_name`, `get_player_position`, `get_tileset`, `include_object_for_player`, `is_player`, `is_player_in_widget`, `list_bots`, `list_objects`, `move_player_camera`, `remove_area`, `remove_bot`, `remove_object`, `set_background`, `set_bot_name`, `set_object_data`, `set_player_emote`, `set_song`, `slide_player_camera`, `unlock_player_camera`

> Static source scan: 3068 lines, SHA-256 prefix `cbaf811544769e40`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
