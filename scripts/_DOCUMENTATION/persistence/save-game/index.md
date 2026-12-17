# 📄 `scripts/persistence/save-game.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../persistence/save-game.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 23 | `ensure_directory_exists(filePath)` |
| 42 | `ensure_save_file_exists(filePath)` |
| 57 | `sanitize_filename_component(str)` |
| 64 | `deep_copy(orig)` |
| 76 | `new(filePath)` |
| 88 | `self:load()` |
| 98 | `self:edit(func)` |
| 106 | `self:save()` |
| 124 | `self:revert()` |
| 132 | `self:getData()` |
| 143 | `self:isModified()` |
| 147 | `self:getWorkingTable()` |
| 158 | `get_game_save(player_id, index)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/persistence/persistence`, `scripts/utils/utility`

No literal Net event subscriptions detected.

Net API references: `get_player_secret`

> Static source scan: 187 lines, SHA-256 prefix `8a1da8d304d69d7c`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
