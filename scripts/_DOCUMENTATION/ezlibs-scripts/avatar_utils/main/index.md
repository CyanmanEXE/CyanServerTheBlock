# 📄 `scripts/ezlibs-scripts/avatar_utils/main.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../ezlibs-scripts/avatar_utils/main.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 22 | `get_player_secret(player_id)` |
| 29 | `resolve_secret(input)` |
| 43 | `update_player_avatar(player_id)` |
| 99 | `get_player_avatar_paths(input)` |
| 111 | `refresh_player_avatar(player_id)` |
| 120 | `parse_player_animation(input, type)` |
| 149 | `register_bot_avatar(bot_id, sheet_texture_path, sheet_animation_path, mug_texture_path, mug_animation_path)` |
| 167 | `get_bot_avatar_paths(bot_id)` |
| 175 | `parse_bot_animation(bot_id, type)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/logger/logger`, `scripts/ezlibs-scripts/avatar_utils/avatar_utils`

Net event subscriptions: `player_avatar_change`

Net API references: `get_player_secret`, `on`

> Static source scan: 204 lines, SHA-256 prefix `309cebe2c2b3cfae`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
