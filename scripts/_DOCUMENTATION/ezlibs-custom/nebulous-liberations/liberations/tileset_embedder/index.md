# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/tileset_embedder.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/liberations/tileset_embedder.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 41 | `basename(path)` |
| 45 | `source_to_file_path(source)` |
| 55 | `parse_tilesets(tmx)` |
| 73 | `get_liberation_config(area_id)` |
| 85 | `publish_shared_assets()` |
| 129 | `read_tileset_tilecount(entry)` |
| 158 | `next_gid_after_existing_tilesets(entries)` |
| 172 | `normalize_shared_sources(tmx, entries)` |
| 191 | `insert_declarations(tmx, declarations)` |
| 208 | `write_updated_map(area_id, map_path, original, updated)` |
| 250 | `process_map(area_id)` |
| 322 | `Embedder.run()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/logger/logger`

No literal Net event subscriptions detected.

Net API references: `get_object_by_id`, `list_areas`, `list_objects`, `update_asset`

> Static source scan: 356 lines, SHA-256 prefix `30b6d2c4f2b34fb3`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
