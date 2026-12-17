# 📄 `scripts/net-games/utilities/lockable-table.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../net-games/utilities/lockable-table.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 4 | `is_lockable(t)` |
| 8 | `create_lockable_table(t)` |
| 19 | `can_modify(key, new_value)` |
| 44 | `__index(tbl, key)` |
| 54 | `__newindex(tbl, key, value)` |
| 73 | `__pairs()` |
| 79 | `__len()` |
| 91 | `methods:add(key, value, recursive)` |
| 109 | `methods:remove(key, recursive)` |
| 128 | `methods:addMany(pairs, recursive)` |
| 138 | `methods:removeMany(keys, recursive)` |
| 148 | `methods:canAdd(key)` |
| 152 | `methods:canRemove(key)` |
| 156 | `methods:update(key, value, recursive)` |
| 170 | `methods:replace(new_data, recursive)` |
| 197 | `methods:clear(recursive)` |
| 202 | `methods:getRaw(key)` |
| 206 | `methods:setRaw(key, value)` |
| 211 | `methods:lockKey(key, recursive)` |
| 220 | `methods:unlockKey(key, recursive)` |
| 229 | `methods:lockValue(value, recursive)` |
| 240 | `methods:unlockValue(value, recursive)` |
| 251 | `methods:lockAll(recursive)` |
| 264 | `methods:unlockAll(recursive)` |
| 279 | `methods:isKeyLocked(key)` |
| 283 | `methods:isValueLocked(value)` |
| 287 | `methods:isFullyLocked()` |
| 291 | `methods:getLockedKeys()` |
| 299 | `methods:getLockedValues()` |
| 307 | `methods:size()` |
| 315 | `methods:keys()` |
| 323 | `methods:values()` |
| 335 | `LockableTable.new(t)` |
| 340 | `LockableTable.isLockable(t)` |
| 345 | `LockableTable.wrap(t)` |

## 🔗 Dependencies and runtime integration

No literal `require` imports detected.

No literal Net event subscriptions detected.

No direct Net API references detected.

> Static source scan: 352 lines, SHA-256 prefix `8696b797cd35f76f`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
