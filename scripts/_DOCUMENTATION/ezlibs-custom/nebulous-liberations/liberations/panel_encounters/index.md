# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/panel_encounters.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/liberations/panel_encounters.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 67 | `has_dark_panel(instance, x, y, z)` |
| 71 | `includes(values, value)` |
| 82 | `PanelEncounters.resolve_terrain(instance, player)` |
| 111 | `candidate_area_keys(base_area_id)` |
| 126 | `load_area_encounter_table(base_area_id)` |
| 154 | `pick_encounter(encounter_table, category)` |
| 190 | `PanelEncounters.validate_encounter_data(definition, package_path)` |
| 210 | `check_matrix(key)` |
| 289 | `encounter_zip_exists(package_path)` |
| 318 | `PanelEncounters.ensure_encounter_asset(area_id, package_path)` |
| 362 | `PanelEncounters.provide_mission_encounter_assets(base_area_id, mission_area_id)` |
| 410 | `PanelEncounters.clear_mission_encounter_assets(mission_area_id)` |
| 418 | `PanelEncounters.pick_weighted(candidates)` |
| 445 | `PanelEncounters.resolve_encounter_value(reference, base_area_id)` |
| 458 | `PanelEncounters.resolve_named_encounter(base_area_id, category, reference)` |
| 495 | `PanelEncounters.resolve_dark_hole_liberation_encounters(base_area_id, object_reference)` |
| 539 | `nonempty(value)` |
| 546 | `normalize_category(value, fallback)` |
| 553 | `weighted_pool(base_area_id, reference, inherited_category)` |
| 605 | `PanelEncounters.resolve_enemy_encounter(base_area_id, default_category, enemy, properties, config)` |
| 657 | `PanelEncounters.resolve_encounter(base_area_id, category)` |
| 708 | `startup_diagnostic()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/logger/logger`, `scripts/ezlibs-custom/nebulous-liberations/liberations/logger`, `scripts/ezlibs-scripts/ezconfig`, `scripts/ezlibs-custom/nebulous-liberations/liberations/numbered_properties`, `scripts/ezlibs-scripts/ezencounters/main`

No literal Net event subscriptions detected.

Net API references: `get_area_name`, `get_object_by_id`, `list_areas`, `list_objects`, `provide_asset`

> Static source scan: 758 lines, SHA-256 prefix `23cfaa1e998a208f`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
