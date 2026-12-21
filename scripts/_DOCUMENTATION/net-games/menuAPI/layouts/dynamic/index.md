# 📄 `scripts/net-games/menuAPI/layouts/dynamic.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../net-games/menuAPI/layouts/dynamic.lua)

## Shared width budget

`M.track_widths(scale, requested_thumb_scale)` measures the pixel-snapped track width, thumb scale, overlap and exposed extension. The geometry reports `total_w` for the outer panel/track width, `w` for the actual 9-slice width, and `track` for actual overflow visibility. The render layout's `_panel_width` is the stable content width. The plain panel fills the extension when there is no track. Geometry and asset signatures detect visual swaps and remove old slices, leaving the menu session and selection intact.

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
| 50 | `M.track_widths(scale,requested_thumb_scale)` |
| 58 | `M.thumb_geometry(R,x,y,hh,bh,track_x,track_y,track_w,track_h,border,thumb_scale,count)` |
| 63 | `snap(px)` |
| 89 | `M.prepare(st)` |
| 92 | `geometry(st,inline_mug)` |
| 121 | `row_offset(fit)` |
| 125 | `inline_dimensions(fit)` |
| 131 | `dimensions(fit)` |
| 202 | `confirm_total()` |
| 207 | `minimum_total()` |
| 312 | `same(a,b)` |
| 319 | `M.cleanup(st)` |
| 326 | `draw_panels(st,g)` |
| 337 | `check(texture,animation)` |
| 371 | `M.draw_panel_group(st,g)` |
| 377 | `M.draw(st,inline_mug)` |
| 387 | `M.row_x(L,row)` |
| 396 | `M.line(v)` |
| 397 | `M.measure(v,font,scale)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/displayer/displayer`, `scripts/displayer/text-layout`, `scripts/net-games/ui-safe`, `scripts/net-games/menuAPI/rows`, `scripts/net-games/menuAPI/layouts/slice_fit`

No literal Net event subscriptions detected.

No direct Net API references detected.

> Static source scan: 398 lines, SHA-256 prefix `f093ca67c5173857`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.

### Balanced cursor padding

Set `layout.balance_cursor_padding = true` to reserve the same right-side margin as the computed left row-text offset (including cursor space). FootBomb referee menus enable this option. Width fitting and anchoring remain automatic.
