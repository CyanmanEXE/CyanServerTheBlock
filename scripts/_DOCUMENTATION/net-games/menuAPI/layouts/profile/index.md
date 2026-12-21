# 📄 `scripts/net-games/menuAPI/layouts/profile.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../net-games/menuAPI/layouts/profile.lua)

## Profile detail scrolling

Profile tracks are opt-in through `profile.scrollbar` or `layout.profile_scrollbar`. The renderer evaluates actual wrapped line overflow after measuring the detail viewport. Both states use the same outer width budget; `max_width` includes the track extension. Inline profiles use the main MenuAPI scrollbar policy.

## Source-declared functions

| Line | Signature |
|---:|---|
| 10 | `positive(v,default)` |
| 11 | `snap(v)` |
| 12 | `ceil(v)` |
| 13 | `copy(t)` |
| 14 | `clamp(v,a,b)` |
| 16 | `mug_metrics(p)` |
| 37 | `u32(i)` |
| 49 | `M.inline_mug(st)` |
| 59 | `geometry(st)` |
| 160 | `M.draw_backdrop(st,state,g)` |
| 177 | `M.draw(st)` |
| 188 | `M.draw_inline(st,g)` |
| 193 | `M.cleanup(st)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/displayer/displayer`, `scripts/displayer/text-layout`, `scripts/net-games/ui-safe`, `scripts/net-games/menuAPI/layouts/dynamic`, `scripts/boom/main`, `scripts/net-games/menuAPI/layouts/slice_fit`

No literal Net event subscriptions detected.

No direct Net API references detected.

> Static source scan: 207 lines, SHA-256 prefix `1509a2aea8a163f8`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
