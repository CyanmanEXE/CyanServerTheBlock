# 📄 `scripts/displayer/text-layout.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../displayer/text-layout.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 11 | `normalize_scale(value, fallback)` |
| 17 | `normalize_text(text)` |
| 33 | `TextLayout.parseMarkup(text)` |
| 40 | `push_char(ch)` |
| 78 | `glyph_advance(font, char, scale)` |
| 82 | `TextLayout.measureLine(text, options)` |
| 94 | `split_long_word(word, max_width, options)` |
| 111 | `wrap_paragraph(paragraph, max_width, options)` |
| 149 | `split_preserve_empty(text, sep)` |
| 163 | `TextLayout.layout(text, options)` |
| 288 | `TextLayout.measure(text, options)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/displayer/font-system`

No literal Net event subscriptions detected.

No direct Net API references detected.

> Static source scan: 299 lines, SHA-256 prefix `140b18513660563c`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
