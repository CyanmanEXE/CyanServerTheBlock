# 📄 `scripts/persistence/persistence.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../persistence/persistence.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 22 | `ensure_directory_exists(filePath)` |
| 44 | `async_ensure_dir(filePath)` |
| 72 | `new(filePath)` |
| 84 | `self:_mark_dirty()` |
| 93 | `self:load()` |
| 117 | `self:getData()` |
| 128 | `self:setData(newData)` |
| 136 | `self:update(func)` |
| 144 | `self:removeKey(key)` |
| 148 | `self:setKey(key, value)` |
| 152 | `self:clear()` |
| 161 | `split(str, delim)` |
| 170 | `resolve_path(data, path, create)` |
| 190 | `self:removePath(path)` |
| 197 | `self:setPath(path, value)` |
| 205 | `self:_save_internal()` |
| 269 | `self:save()` |
| 288 | `self:saveData(data)` |
| 314 | `self:ready(callback)` |
| 318 | `self:updateAndSave(func)` |
| 326 | `get_instance(filePath)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/libs/json`, `scripts/utils/utility`

Net event subscriptions: `tick`

Net API references: `on`

> Static source scan: 338 lines, SHA-256 prefix `4be2c4230d0b27f0`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
