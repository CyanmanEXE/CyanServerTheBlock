# 📄 `scripts/net-games/menuAPI/layouts/dynamic.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../net-games/menuAPI/layouts/dynamic.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 9 | `line(v)` |
| 10 | `right(row)` |
| 17 | `M.field(st,i)` |
| 31 | `M.title(st,visible)` |
| 39 | `measure(v,font,scale)` |
| 42 | `height(font,scale)` |
| 45 | `ceil(v)` |
| 46 | `copy(t)` |
| 47 | `positive(v,default)` |
| 48 | `clamp(v,lo,hi)` |
| 51 | `M.trailing_metrics(row,fit)` |
| 67 | `M.track_widths(scale,requested_thumb_scale)` |
| 75 | `M.thumb_geometry(R,x,y,hh,bh,track_x,track_y,track_w,track_h,border,thumb_scale,count,ratio)` |
| 80 | `snap(px)` |
| 115 | `M.prepare(st)` |
| 118 | `geometry(st,inline_mug)` |
| 147 | `row_offset(fit)` |
| 151 | `inline_dimensions(fit)` |
| 157 | `dimensions(fit)` |
| 246 | `confirm_total()` |
| 251 | `minimum_total()` |
| 361 | `same(a,b)` |
| 368 | `M.cleanup(st)` |
| 375 | `draw_panels(st,g)` |
| 386 | `check(texture,animation)` |
| 420 | `M.draw_panel_group(st,g)` |
| 426 | `M.draw(st,inline_mug)` |
| 438 | `M.row_x(L,row)` |
| 447 | `M.line(v)` |
| 448 | `M.measure(v,font,scale)` |
| 449 | `M.text_height(font,scale)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/displayer/displayer`, `scripts/displayer/text-layout`, `scripts/net-games/ui-safe`, `scripts/net-games/menuAPI/rows`, `scripts/net-games/menuAPI/layouts/slice_fit`

No literal Net event subscriptions detected.

No direct Net API references detected.

> Static source scan: 450 lines, SHA-256 prefix `b4fc2a913d0312ae`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.

### Balanced cursor padding

Set `layout.balance_cursor_padding = true` to reserve the same right-side margin as the computed left row-text offset (including cursor space). FootBomb referee menus enable this option. Width fitting and anchoring remain automatic.
