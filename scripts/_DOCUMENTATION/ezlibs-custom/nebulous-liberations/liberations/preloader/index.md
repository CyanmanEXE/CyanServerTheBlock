# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/preloader.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/liberations/preloader.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 14 | `local_asset_root_available()` |
| 39 | `animation_linked_texture(animation_path)` |
| 69 | `expand_animation_dependencies(paths)` |
| 84 | `ordered_assets(paths)` |
| 100 | `deliver_current_players(area_id, path, owner)` |
| 127 | `provide(area_id, path)` |
| 174 | `Preloader.add_asset(asset_path, area_id)` |
| 183 | `collect_names(area_id, registry)` |
| 228 | `collect_template_paths(template, name, needs_simple_charge)` |
| 234 | `Preloader.ensure_paths(area_id, paths, owner)` |
| 252 | `Preloader.provide_template(area_id, template, name)` |
| 257 | `Preloader.provide_profile(area_id, profile, name)` |
| 265 | `Preloader.validate_animation_state(area_id, animation_path, state, owner)` |
| 294 | `validate_template_states(area_id, template, name)` |
| 321 | `Preloader.update(area_id, registry)` |
| 324 | `send(path, owner, source)` |
| 351 | `queue(path, owner, source)` |
| 386 | `Preloader.clear(area_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-custom/nebulous-liberations/liberations/constants`, `scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_config`, `scripts/ezlibs-custom/nebulous-liberations/liberations/logger`, `scripts/ezlibs-custom/nebulous-liberations/liberations/ai/attack_assets`

No literal Net event subscriptions detected.

Net API references: `get_object_by_id`, `has_asset`, `list_objects`, `list_players`, `provide_asset`, `provide_asset_for_player`

> Static source scan: 394 lines, SHA-256 prefix `5d7221f386b6948b`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
