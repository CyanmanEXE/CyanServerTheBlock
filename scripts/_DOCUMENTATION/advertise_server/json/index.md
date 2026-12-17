# 📄 `scripts/advertise_server/json.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../advertise_server/json.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 49 | `escape_char(c)` |
| 54 | `encode_nil(val)` |
| 59 | `encode_table(val, stack)` |
| 101 | `encode_string(val)` |
| 106 | `encode_number(val)` |
| 124 | `encode(val, stack)` |
| 134 | `json.encode(val)` |
| 145 | `create_set(...)` |
| 165 | `next_char(str, idx, set, negate)` |
| 175 | `decode_error(str, idx, msg)` |
| 189 | `codepoint_to_utf8(n)` |
| 206 | `parse_unicode_escape(s)` |
| 218 | `parse_string(str, i)` |
| 259 | `parse_number(str, i)` |
| 270 | `parse_literal(str, i)` |
| 280 | `parse_array(str, i)` |
| 307 | `parse_object(str, i)` |
| 365 | `parse(str, idx)` |
| 375 | `json.decode(str)` |

## 🔗 Dependencies and runtime integration

No literal `require` imports detected.

No literal Net event subscriptions detected.

No direct Net API references detected.

> Static source scan: 388 lines, SHA-256 prefix `23031288e5288803`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
