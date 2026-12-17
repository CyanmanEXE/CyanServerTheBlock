# 📄 `scripts/ezlibs-scripts/avatar_utils/lua_yes_parser/src/element.lua`

[🏠 Documentation home](../../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../../ezlibs-scripts/avatar_utils/lua_yes_parser/src/element.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 6 | `Element.new()` |
| 14 | `__tostring(self)` |
| 23 | `this.setAttributes(attrs)` |
| 36 | `findKey(key)` |
| 49 | `this.upsert(keyval)` |
| 62 | `this.hasKey(key)` |
| 66 | `this.hasKeys(keyList)` |
| 76 | `this.getKeyValue(key, orValue)` |
| 87 | `this.getKeyValueAsInt(key, orValue)` |
| 95 | `this.getKeyValueAsBool(key, orValue)` |
| 107 | `this.getKeyValueAsNumber(key, orValue)` |
| 116 | `this.printArgs()` |
| 137 | `ElementParser.new()` |
| 145 | `setDelimiterType(type)` |
| 154 | `evaluateDelimiter(input, start)` |
| 268 | `evaluateToken(input, start, nd)` |
| 287 | `parseTokenStep(input, start)` |
| 313 | `self.parseTokens(input, start)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-scripts/avatar_utils/lua_yes_parser/src/enums`, `scripts/ezlibs-scripts/avatar_utils/lua_yes_parser/src/keyval`, `scripts/ezlibs-scripts/avatar_utils/lua_yes_parser/src/utils/trim`

No literal Net event subscriptions detected.

No direct Net API references detected.

> Static source scan: 419 lines, SHA-256 prefix `4f05a8dba6fea73e`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
