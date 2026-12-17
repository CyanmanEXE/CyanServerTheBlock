# 📄 `scripts/ezlibs-scripts/ezencounters/scale_registry.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../ezlibs-scripts/ezencounters/scale_registry.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 14 | `log(...)` |
| 17 | `lower(s)` |
| 18 | `basename(path)` |
| 19 | `path_join(folder, name)` |
| 23 | `normalized_path(path)` |
| 35 | `no_ext(s)` |
| 36 | `trim(s)` |
| 40 | `list_zips(path)` |
| 77 | `evaluate(expr, env)` |
| 114 | `parse_character_definitions(text)` |
| 137 | `parse_frame_dimensions(contents)` |
| 157 | `choose_animation(archive, character_folder, archive_name)` |
| 207 | `parse_encounter_aliases(archive)` |
| 220 | `Registry.init(directory)` |
| 323 | `Registry.enrich(data, battle_zip_path)` |
| 357 | `Registry.status()` |
| 362 | `Registry.audit()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-scripts/ezencounters/zip_reader`

No literal Net event subscriptions detected.

No direct Net API references detected.

> Static source scan: 366 lines, SHA-256 prefix `926e0bac544319dc`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
