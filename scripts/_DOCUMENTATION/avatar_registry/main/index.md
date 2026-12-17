# 📄 `scripts/avatar_registry/main.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../avatar_registry/main.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 70 | `sanitize(s)` |
| 74 | `join_path(a, b)` |
| 82 | `default_base_dir(player_id)` |
| 87 | `build_disk_paths(base_dir)` |
| 107 | `AvatarRegistry.copy(player_id, base_dir)` |
| 158 | `AvatarRegistry.get(player_id)` |
| 166 | `AvatarRegistry.get_or_copy(player_id, base_dir)` |
| 172 | `AvatarRegistry.has(player_id)` |
| 182 | `AvatarRegistry.get_paths(player_id)` |
| 193 | `AvatarRegistry.get_bot_def(player_id, overrides)` |
| 213 | `AvatarRegistry.remove(player_id, opts)` |
| 241 | `AvatarRegistry.clear(opts)` |
| 249 | `AvatarRegistry.list()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/avatar_utils/avatar_registry`, `scripts/avatar_utils/avatar_utils`

Net event subscriptions: `player_disconnect`

Net API references: `create_bot`, `has_asset`, `on`, `remove_asset`

> Static source scan: 263 lines, SHA-256 prefix `f900737c6478f26a`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
