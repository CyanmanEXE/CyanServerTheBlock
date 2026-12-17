# 📄 `scripts/ezlibs-scripts/avatar_utils/avatar_utils.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../ezlibs-scripts/avatar_utils/avatar_utils.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 11 | `parse_duration(duration_str)` |
| 23 | `get_arg_by_key(args, key, transform)` |
| 41 | `assert_no_nils(expected_args)` |
| 52 | `ensure_directory(filepath)` |
| 66 | `set_or_update_asset(asset_path, asset_content)` |
| 80 | `avatar_utils.copy_player_avatar_to(player_id, new_texture_path, new_animation_path, mug_texture_path, mug_animation_path)` |
| 145 | `write_temp_file(content)` |
| 161 | `avatar_utils.parse_animation_data(data)` |
| 222 | `avatar_utils.parse_animation_file(filepath)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/logger/logger`, `scripts/ezlibs-scripts/avatar_utils/lua_yes_parser/lib`, `scripts/ezlibs-scripts/avatar_utils/base64`

No literal Net event subscriptions detected.

Net API references: `get_player_avatar`, `get_player_mugshot`, `has_asset`, `read_asset`, `remove_asset`, `update_asset`

> Static source scan: 236 lines, SHA-256 prefix `324b9cd971500440`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
