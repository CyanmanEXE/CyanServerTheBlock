# 📄 `scripts/net-games/menuAPI/layouts/dynamic.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../net-games/menuAPI/layouts/dynamic.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 9 | `line(v)` |
| 10 | `right(row)` |
| 17 | `M.field(st,i)` |
| 31 | `M.title(st,visible)` |
| 38 | `measure(v,font,scale)` |
| 41 | `height(font,scale)` |
| 44 | `ceil(v)` |
| 45 | `copy(t)` |
| 46 | `positive(v,default)` |
| 47 | `clamp(v,lo,hi)` |
| 49 | `M.thumb_geometry(R,x,y,hh,bh,track_x,track_y,track_w,track_h,border,thumb_scale,count)` |
| 54 | `snap(px)` |
| 80 | `M.prepare(st)` |
| 83 | `geometry(st,inline_mug)` |
| 118 | `row_offset(fit)` |
| 122 | `inline_dimensions(fit)` |
| 128 | `dimensions(fit)` |
| 195 | `confirm_total()` |
| 200 | `minimum_total()` |
| 288 | `same(a,b)` |
| 295 | `M.cleanup(st)` |
| 302 | `draw_panels(st,g)` |
| 313 | `check(texture,animation)` |
| 347 | `M.draw_panel_group(st,g)` |
| 353 | `M.draw(st,inline_mug)` |
| 360 | `M.row_x(L,row)` |
| 369 | `M.line(v)` |
| 370 | `M.measure(v,font,scale)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/displayer/displayer`, `scripts/displayer/text-layout`, `scripts/net-games/ui-safe`, `scripts/net-games/menuAPI/rows`, `scripts/net-games/menuAPI/layouts/slice_fit`

No literal Net event subscriptions detected.

No direct Net API references detected.

> Static source scan: 371 lines, SHA-256 prefix `aefa96227800f783`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.

### Balanced cursor padding

Set `layout.balance_cursor_padding = true` to reserve the same right-side margin as the computed left row-text offset (including cursor space). FootBomb referee menus enable this option. Width fitting and anchoring remain automatic.
