# 📄 `scripts/ezlibs-scripts/json.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../ezlibs-scripts/json.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 49 | `escape_char(c)` |
| 54 | `encode_nil(...)` |
| 59 | `encode_table(val, stack, indent_unit, level)` |
| 145 | `encode_string(val, ...)` |
| 150 | `encode_number(val, ...)` |
| 168 | `encode(val, stack, indent_unit, level)` |
| 179 | `json.encode(val, pretty)` |
| 196 | `create_set(...)` |
| 216 | `next_char(str, idx, set, negate)` |
| 226 | `decode_error(str, idx, msg)` |
| 240 | `codepoint_to_utf8(n)` |
| 257 | `parse_unicode_escape(s)` |
| 269 | `parse_string(str, i)` |
| 310 | `parse_number(str, i)` |
| 321 | `parse_literal(str, i)` |
| 331 | `parse_array(str, i)` |
| 358 | `parse_object(str, i)` |
| 416 | `parse(str, idx)` |
| 426 | `json.decode(str)` |

## 🔗 Dependencies and runtime integration

No literal `require` imports detected.

No literal Net event subscriptions detected.

No direct Net API references detected.

> Static source scan: 439 lines, SHA-256 prefix `3ee318e52d99d8d4`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
