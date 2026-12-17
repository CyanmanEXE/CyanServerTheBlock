# 📄 `scripts/net-games/menuAPI/renderer.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../net-games/menuAPI/renderer.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 9 | `copy_table(src)` |
| 15 | `sprite_key(st, key)` |
| 16 | `text_key(st, key)` |
| 21 | `erase_glyph(pid, id)` |
| 27 | `retry_cleanup()` |
| 40 | `same_values(a, b)` |
| 47 | `draw_text(st, key, text, x, y, options)` |
| 103 | `erase_text(st, key)` |
| 112 | `draw_sprite(st, key, texture, options)` |
| 121 | `tint_options(tint, extra)` |
| 133 | `draw_background(st)` |
| 146 | `draw_title(st)` |
| 152 | `draw_rows(st)` |
| 163 | `cell(c,j)` |
| 233 | `draw_cursor(st)` |
| 254 | `draw_scroll(st)` |
| 271 | `draw_profile(st)` |
| 299 | `draw_confirm(st)` |
| 320 | `full_draw(st)` |
| 362 | `cleanup(st)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/displayer/displayer`, `scripts/displayer/text-layout`, `scripts/displayer/font-system`, `scripts/net-games/ui-safe`, `scripts/net-games/menuAPI/rows`, `scripts/net-games/menuAPI/layouts/dynamic`, `scripts/net-games/menuAPI/layouts/profile`

No literal Net event subscriptions detected.

Net API references: `is_player`

> Static source scan: 375 lines, SHA-256 prefix `7e6a6b87e3b92878`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
