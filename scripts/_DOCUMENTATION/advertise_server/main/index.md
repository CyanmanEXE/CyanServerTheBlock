# 📄 `scripts/advertise_server/main.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../advertise_server/main.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 19 | `async(p)` |
| 23 | `await(v)` |
| 24 | `load_image_data(path)` |
| 31 | `save_image_data(path,data)` |
| 49 | `set_pending_field_for_all_servers(field_name,value)` |
| 55 | `set_pending_field(server_id,field_name,value)` |
| 63 | `clear_pending_fields(server_id)` |
| 67 | `build_payload(server_id)` |
| 79 | `get_secret_key(server_id,listserver_name)` |
| 89 | `save_secret_key(file_path,server_id,listserver_name,secret_key)` |
| 102 | `sync_to_servers(server_id)` |
| 127 | `read_json(file_path)` |
| 140 | `load_all_images_for_advertisements(advertisements)` |
| 152 | `initialize_pending_fields_from_advertisements(advertisements)` |
| 163 | `build_server_map()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/advertise_server/json`, `scripts/advertise_server/base64`, `scripts/advertise_server/urlencode`

Net event subscriptions: `player_connect`, `player_disconnect`

Net API references: `get_area_custom_properties`, `get_object_by_id`, `list_areas`, `list_objects`, `on`

> Static source scan: 222 lines, SHA-256 prefix `711748ef55540c89`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
