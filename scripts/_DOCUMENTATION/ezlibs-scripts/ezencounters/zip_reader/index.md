# 📄 `scripts/ezlibs-scripts/ezencounters/zip_reader.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../ezlibs-scripts/ezencounters/zip_reader.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 10 | `shift_right(value, count)` |
| 15 | `u16(s, p)` |
| 20 | `u32(s, p)` |
| 28 | `huffman(lengths)` |
| 67 | `inflate(input, expected, cap)` |
| 73 | `read_bits(n)` |
| 85 | `decode(tree)` |
| 94 | `emit(v)` |
| 99 | `decompress(lit, dist)` |
| 181 | `Zip.open(path)` |
| 213 | `archive:read(name, cap)` |

## 🔗 Dependencies and runtime integration

No literal `require` imports detected.

No literal Net event subscriptions detected.

No direct Net API references detected.

> Static source scan: 236 lines, SHA-256 prefix `72ee82add6a9fdd3`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
