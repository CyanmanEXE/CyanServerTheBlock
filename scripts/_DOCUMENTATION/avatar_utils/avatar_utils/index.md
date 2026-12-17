# 📄 `scripts/avatar_utils/avatar_utils.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../avatar_utils/avatar_utils.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 10 | `parse_duration(duration_str)` |
| 22 | `get_arg_by_key(args, key, transform)` |
| 40 | `assert_no_nils(expected_args)` |
| 51 | `ensure_directory(filepath)` |
| 65 | `set_or_update_asset(asset_path, asset_content)` |
| 79 | `avatar_utils.copy_player_avatar_to(player_id, new_texture_path, new_animation_path, mug_texture_path, mug_animation_path)` |
| 144 | `write_temp_file(content)` |
| 160 | `avatar_utils.parse_animation_data(data)` |
| 221 | `avatar_utils.parse_animation_file(filepath)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/avatar_utils/lua_yes_parser/lib`, `scripts/avatar_utils/base64`

No literal Net event subscriptions detected.

Net API references: `get_player_avatar`, `get_player_mugshot`, `has_asset`, `read_asset`, `remove_asset`, `update_asset`

> Static source scan: 235 lines, SHA-256 prefix `46811ffe32d287ec`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
