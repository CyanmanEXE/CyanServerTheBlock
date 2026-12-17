# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/points_gauge.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/liberations/points_gauge.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 83 | `get_animation_insights()` |
| 130 | `get_styles()` |
| 154 | `run_startup_diagnostic()` |
| 226 | `round_pixel(value)` |
| 230 | `id_safe(value)` |
| 234 | `measure_text_240(text, opts)` |
| 252 | `PointsGauge:new(player_id, max_points)` |
| 290 | `PointsGauge:_warn_once(tag, message, extra)` |
| 298 | `safe_draw3(player_id, lid, x, y, w, h, style, opts, tag, gauge)` |
| 321 | `PointsGauge:_draw_base()` |
| 340 | `PointsGauge:_draw_fill()` |
| 387 | `PointsGauge:_draw_badge()` |
| 454 | `PointsGauge:show()` |
| 470 | `PointsGauge:set_value(value)` |
| 479 | `PointsGauge:hide()` |
| 490 | `PointsGauge:destroy()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/logger/logger`, `scripts/displayer/displayer`, `scripts/displayer/text-layout`

No literal Net event subscriptions detected.

Net API references: `provide_asset_for_player`

> Static source scan: 495 lines, SHA-256 prefix `0a528532750271ce`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
