# 📄 `scripts/avatar_utils/main.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../avatar_utils/main.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 21 | `get_player_secret(player_id)` |
| 28 | `update_player_avatar(player_id)` |
| 83 | `get_player_avatar_paths(secret)` |
| 90 | `refresh_player_avatar(player_id)` |
| 104 | `register_bot_avatar(bot_id, sheet_texture_path, sheet_animation_path, mug_texture_path, mug_animation_path)` |
| 122 | `get_bot_avatar_paths(bot_id)` |
| 130 | `parse_bot_animation(bot_id, type)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/avatar_utils/avatar_utils`

Net event subscriptions: `player_avatar_change`

Net API references: `get_player_secret`, `on`

> Static source scan: 158 lines, SHA-256 prefix `68f89af462e5afc5`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
