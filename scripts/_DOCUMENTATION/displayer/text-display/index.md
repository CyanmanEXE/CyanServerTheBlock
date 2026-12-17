# 📄 `scripts/displayer/text-display.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../displayer/text-display.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 16 | `normalize_loops(value)` |
| 24 | `normalize_scale(value, fallback)` |
| 30 | `pixel_snap_virtual(value)` |
| 35 | `copy_table(src)` |
| 41 | `safe_call(fn, ...)` |
| 47 | `deterministic_glyph_id(text_id, index)` |
| 54 | `DisplayInstance:new(owner, player_id, text_id, text, x, y, options)` |
| 135 | `DisplayInstance:relayout()` |
| 150 | `DisplayInstance:_glyphOptions(glyph, extra)` |
| 176 | `DisplayInstance:_eraseGlyphId(id)` |
| 181 | `DisplayInstance:_eraseAllGlyphs()` |
| 197 | `DisplayInstance:_drawStatic()` |
| 215 | `DisplayInstance:_drawBackdrop()` |
| 254 | `DisplayInstance:_eraseBackdrop(force)` |
| 262 | `DisplayInstance:_marqueeGlyphs()` |
| 275 | `DisplayInstance:_drawMarqueeAt(offset, elapsed)` |
| 309 | `DisplayInstance:_cleanupMarquee(done)` |
| 315 | `pass(n)` |
| 327 | `DisplayInstance:_startMarquee()` |
| 349 | `on_update(values)` |
| 355 | `on_complete(_, interrupted)` |
| 367 | `DisplayInstance:_pageMeta(page_index)` |
| 371 | `DisplayInstance:_currentGlyph()` |
| 379 | `DisplayInstance:_cancelPendingCharacter()` |
| 386 | `DisplayInstance:_scheduleNextChar(delay)` |
| 395 | `DisplayInstance:_startCurrentPage()` |
| 407 | `DisplayInstance:_pageFinished()` |
| 412 | `DisplayInstance:_drawTypewriterGlyph(glyph)` |
| 430 | `DisplayInstance:_printNextChar()` |
| 457 | `DisplayInstance:_finishCurrentPageImmediately()` |
| 474 | `DisplayInstance:_eraseCurrentPage()` |
| 489 | `DisplayInstance:advance()` |
| 504 | `DisplayInstance:reset(text, options)` |
| 535 | `DisplayInstance:close()` |
| 553 | `TextDisplay:onTextboxClose(callback)` |
| 559 | `TextDisplay:init()` |
| 575 | `TextDisplay:layout(text, options)` |
| 579 | `TextDisplay:measure(text, options)` |
| 583 | `TextDisplay:cleanupPlayer(player_id)` |
| 590 | `TextDisplay:updateAll(_dt)` |
| 603 | `TextDisplay:draw(player_id, text_id, text, x, y, options)` |
| 613 | `TextDisplay:remove(player_id, text_id)` |
| 620 | `TextDisplay:get(player_id, text_id)` |
| 624 | `TextDisplay:getState(player_id, text_id)` |
| 629 | `TextDisplay:getData(player_id, text_id)` |
| 676 | `TextDisplay:setKeepAlive(player_id, text_id, value)` |
| 683 | `TextDisplay:advance(player_id, text_id)` |
| 690 | `TextDisplay:reset(player_id, text_id, text, options)` |
| 702 | `copy_options(options)` |
| 708 | `TextDisplay:drawStatic(player_id, text_id, text, x, y, options)` |
| 715 | `TextDisplay:removeStatic(player_id, text_id)` |
| 719 | `TextDisplay:drawMarquee(player_id, marquee_id, text, y, options)` |
| 727 | `TextDisplay:removeMarquee(player_id, marquee_id)` |
| 731 | `TextDisplay:createTextBox(player_id, box_id, text, x, y, width, height, options)` |
| 745 | `TextDisplay:pauseTextBox(player_id, box_id, hide)` |
| 755 | `TextDisplay:resumeTextBox(player_id, box_id)` |
| 764 | `TextDisplay:advanceTextBox(player_id, box_id)` |
| 768 | `TextDisplay:closeTextBox(player_id, box_id)` |
| 773 | `TextDisplay:getTextBoxState(player_id, box_id)` |
| 786 | `TextDisplay:getTextBoxData(player_id, box_id)` |
| 790 | `TextDisplay:resetTextBox(player_id, box_id, text, options)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/displayer/logging`, `scripts/displayer/font-system`, `scripts/animation-engine/animation-engine`, `scripts/displayer/text-layout`

Net event subscriptions: `tick`, `player_disconnect`

Net API references: `has_asset`, `on`, `play_sound_for_player`, `player_alloc_sprite`, `player_dealloc_sprite`, `player_draw_sprite`, `player_erase_sprite`, `provide_asset_for_player`

> Static source scan: 798 lines, SHA-256 prefix `65ae198df3dc8b4f`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
