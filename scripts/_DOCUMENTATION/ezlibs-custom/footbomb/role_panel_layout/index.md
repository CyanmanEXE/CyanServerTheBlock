# 📄 `scripts/ezlibs-custom/footbomb/role_panel_layout.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../ezlibs-custom/footbomb/role_panel_layout.lua)

| API | Purpose |
|---|---|
| `measure(labels, icons, ui, screen_w, screen_h)` | Calculates one common rectangle in physical pixels from both roles' measured label and native icon dimensions. |
| `build(Displayer, TextLayout, player_id, panel_id, role, style, Config)` | Builds the fixed-size mixed-child SlicedPanel for the specified role, or returns nil and an error. |

Width includes twice the largest scaled icon, the widest measured text,
two minimum icon/text gaps, both exterior insets, and all three children's
padding. Height includes the largest scaled icon/text height and vertical
insets. Both are rounded to an even pixel count. The panel is centered
horizontally and clamped vertically to fit the 480×320 screen.

The row's main-axis alignment is space_between, so spare space is
distributed equally between the icons and text. Each role uses the same
sprite on both ends, keeping its text exactly centered even when its
icon or text width differs from the other role. The text child's own
horizontal layout is left-aligned to avoid applying an extra offset
inside the already-positioned child. All children align vertically to the
center. The 9-slice assets and icon scale remain unchanged.
