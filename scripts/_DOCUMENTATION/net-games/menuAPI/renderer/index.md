# 📄 `scripts/net-games/menuAPI/renderer.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../net-games/menuAPI/renderer.lua)

## Scrollbar drawing

The renderer draws a selection thumb only when the row count exceeds the actual visible rows and the dynamic layout has an active track. The draw pass removes stale thumb sprites on a layout swap. Separate profile detail thumbs follow wrapped-line offsets.

## Source-declared functions

| Line | Signature |
|---:|---|
| 9 | `copy_table(src)` |
| 15 | `sprite_key(st, key)` |
| 16 | `text_key(st, key)` |
| 22 | `erase_glyph(pid, id)` |
| 28 | `retry_cleanup()` |
| 41 | `same_values(a, b)` |
| 48 | `draw_text(st, key, text, x, y, options)` |
| 108 | `erase_text(st, key)` |
| 117 | `draw_sprite(st, key, texture, options)` |
| 126 | `tint_options(tint, extra)` |
| 138 | `draw_background(st)` |
| 151 | `draw_title(st)` |
| 157 | `draw_rows(st)` |
| 168 | `cell(c,j)` |
| 238 | `draw_cursor(st)` |
| 259 | `draw_scroll(st)` |
| 276 | `draw_profile(st)` |
| 304 | `draw_confirm(st)` |
| 325 | `full_draw(st)` |
| 367 | `cleanup(st)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/displayer/displayer`, `scripts/displayer/text-layout`, `scripts/displayer/font-system`, `scripts/net-games/ui-safe`, `scripts/net-games/menuAPI/rows`, `scripts/net-games/menuAPI/layouts/dynamic`, `scripts/net-games/menuAPI/layouts/profile`

No literal Net event subscriptions detected.

Net API references: `is_player`

> Static source scan: 380 lines, SHA-256 prefix `7eeb2f50befce944`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
