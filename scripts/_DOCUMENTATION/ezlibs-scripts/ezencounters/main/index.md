# 📄 `scripts/ezlibs-scripts/ezencounters/main.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../ezlibs-scripts/ezencounters/main.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 32 | `load_encounters_for_areas()` |
| 97 | `ezencounters.get_encounter_by_name(encounter_name, area_id)` |
| 117 | `ezencounters.register_external_battle(player_id, encounter_data, options)` |
| 132 | `ezencounters.clear_external_battle(player_id, token)` |
| 143 | `ezencounters.resolve_encounter(encounter_reference, area_id)` |
| 156 | `should_record_step(player_id)` |
| 179 | `ezencounters.increment_steps_since_encounter(player_id)` |
| 198 | `ezencounters.handle_player_move(player_id, x, y, z)` |
| 220 | `ezencounters.pick_encounter_from_table(encounter_table)` |
| 244 | `ezencounters.try_random_encounter(player_id,encounter_table)` |
| 260 | `ezencounters.begin_encounter_by_name(player_id,encounter_name,trigger_object,runtime_data)` |
| 279 | `ezencounters.begin_encounter(player_id,encounter_info,trigger_object,runtime_data)` |
| 340 | `ezencounters.clear_tiles_since_encounter(player_id)` |
| 344 | `ezencounters.clear_last_position(player_id)` |
| 392 | `append_callback(callback, info)` |
| 438 | `ezencounters.handle_player_disconnect(player_id)` |
| 444 | `on_radius_encounter_triggered(event)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/logger/logger`, `scripts/ezlibs-scripts/ezwarps/main`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/eztriggers/eztriggers`, `scripts/ezlibs-scripts/object_registry`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/ezconfig`, `scripts/ezlibs-scripts/ezencounters/rewards`, `scripts/ezlibs-scripts/ezencounters/scale_registry`

Net event subscriptions: `battle_results`

Net API references: `get_player_area`, `get_tile`, `get_tileset_for_tile`, `is_player_battling`, `list_areas`, `on`, `provide_asset`, `provide_asset_for_player`

> Static source scan: 482 lines, SHA-256 prefix `700f509859a4b6a8`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
