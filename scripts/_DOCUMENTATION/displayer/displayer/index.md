# 📄 `scripts/displayer/displayer.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../displayer/displayer.lua)

FontSystem owns the font provisioning lifecycle; Displayer's join hook only logs the event. The public `Font.allocateAllFontsForPlayer` method is an idempotent request for an active player, returning completion and counts. During initial connection warm-up it preserves the existing settle deadline and drawing calls queue glyphs until the font is allocated. See [FontSystem](../font-system/index.md).

## Source-declared functions

| Line | Signature |
|---:|---|
| 21 | `Displayer:init()` |
| 65 | `Displayer:_setupBuilderAPI()` |
| 70 | `api.glyph(overrides)` |
| 77 | `api.staticText(overrides)` |
| 84 | `api.marquee(overrides)` |
| 92 | `api.textBox(overrides)` |
| 101 | `api.timerDisplay(overrides)` |
| 115 | `api.textList(overrides)` |
| 124 | `api.spriteList(overrides)` |
| 133 | `api.backdrop(x, y, width, height, padding_x, padding_y, r, g, b, opacity, a)` |
| 140 | `api.spriteDef(texture_path, anim_path, anim_state, overrides)` |
| 184 | `api.sliceStyle9(texture_path, anim_path, overrides)` |
| 199 | `api.sliceStyle3(texture_path, anim_path, states, orientation)` |
| 216 | `api.sliceStyle5(texture_path, anim_path, states, orientation)` |
| 235 | `api.text(mode, overrides)` |
| 251 | `api.textPanelStyle(kind, parts, orientation)` |
| 258 | `panelPadding(value, vertical)` |
| 280 | `api.panelPadding(value, vertical)` |
| 284 | `api.panelChildPadding(value, vertical)` |
| 291 | `api.textPanelOptions(overrides)` |
| 325 | `api.rowPanelOptions(overrides)` |
| 333 | `api.columnPanelOptions(overrides)` |
| 341 | `api.gridPanelOptions(columns, overrides)` |
| 350 | `api.textPanel(text, style, options)` |
| 354 | `api.panelTextChild(text, overrides)` |
| 361 | `api.panelSpritesChild(sprites, overrides)` |
| 376 | `Displayer:_setupFontAPI()` |
| 398 | `Displayer:_setupTextAPI()` |
| 416 | `Displayer:_setupTimerDisplayAPI()` |
| 429 | `Displayer:_setupScrollingTextAPI()` |
| 443 | `Displayer:_setupScrollingSpriteAPI()` |
| 457 | `Displayer:_setupTimerAPI()` |
| 488 | `Displayer:_setupTextPanelAPI()` |
| 572 | `Displayer:_setupSlicedSpriteAPI()` |
| 584 | `Displayer:formatTime(seconds, is_countdown)` |
| 594 | `Displayer:getScreenDimensions()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/displayer/logging`, `scripts/displayer/font-system`, `scripts/displayer/text-display`, `scripts/displayer/timer-display`, `scripts/displayer/scrolling-text-list`, `scripts/displayer/scrolling-sprite-list`, `scripts/displayer/timer-system`, `scripts/displayer/sliced-sprite`, `scripts/boom/main`

Net event subscriptions: `player_join`, `player_disconnect`

Net API references: `on`

> Static source scan: 600 lines, SHA-256 prefix `2713677e5a930c87`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
