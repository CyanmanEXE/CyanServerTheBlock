# 📄 `scripts/displayer/displayer.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../displayer/displayer.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 21 | `Displayer:init()` |
| 66 | `Displayer:_setupBuilderAPI()` |
| 71 | `api.glyph(overrides)` |
| 78 | `api.staticText(overrides)` |
| 85 | `api.marquee(overrides)` |
| 93 | `api.textBox(overrides)` |
| 102 | `api.timerDisplay(overrides)` |
| 116 | `api.textList(overrides)` |
| 125 | `api.spriteList(overrides)` |
| 134 | `api.backdrop(x, y, width, height, padding_x, padding_y, r, g, b, opacity, a)` |
| 141 | `api.spriteDef(texture_path, anim_path, anim_state, overrides)` |
| 185 | `api.sliceStyle9(texture_path, anim_path, overrides)` |
| 200 | `api.sliceStyle3(texture_path, anim_path, states, orientation)` |
| 217 | `api.sliceStyle5(texture_path, anim_path, states, orientation)` |
| 236 | `api.text(mode, overrides)` |
| 252 | `api.textPanelStyle(kind, parts, orientation)` |
| 259 | `panelPadding(value, vertical)` |
| 281 | `api.panelPadding(value, vertical)` |
| 285 | `api.panelChildPadding(value, vertical)` |
| 292 | `api.textPanelOptions(overrides)` |
| 326 | `api.rowPanelOptions(overrides)` |
| 334 | `api.columnPanelOptions(overrides)` |
| 342 | `api.gridPanelOptions(columns, overrides)` |
| 351 | `api.textPanel(text, style, options)` |
| 355 | `api.panelTextChild(text, overrides)` |
| 362 | `api.panelSpritesChild(sprites, overrides)` |
| 377 | `Displayer:_setupFontAPI()` |
| 379 | `api.drawGlyph(player_id, font_name, char, x, y, options)` |
| 382 | `api.updateGlyph(player_id, instance_id, updates)` |
| 385 | `api.eraseGlyph(player_id, instance_id)` |
| 388 | `api.getGlyphDimensions(font_name, char)` |
| 391 | `api.allocateAllFontsForPlayer(player_id)` |
| 399 | `Displayer:_setupTextAPI()` |
| 401 | `api.draw(pid, tid, text, x, y, o)` |
| 402 | `api.drawStatic(pid, tid, text, x, y, o)` |
| 403 | `api.removeStatic(pid, tid)` |
| 404 | `api.drawMarquee(pid, mid, text, y, o)` |
| 405 | `api.removeMarquee(pid, mid)` |
| 406 | `api.createTextBox(pid, bid, text, x, y, w, h, o)` |
| 407 | `api.advanceTextBox(pid, bid)` |
| 408 | `api.closeTextBox(pid, bid)` |
| 409 | `api.getTextBoxState(pid, bid)` |
| 410 | `api.getTextBoxData(pid, bid)` |
| 411 | `api.setKeepAlive(pid, bid, keep)` |
| 417 | `Displayer:_setupTimerDisplayAPI()` |
| 419 | `api.createPlayerTimer(pid, did, x, y, o)` |
| 420 | `api.createPlayerCountdown(pid, did, x, y, o)` |
| 421 | `api.createGlobalTimer(did, x, y, o)` |
| 422 | `api.createGlobalCountdown(did, x, y, o)` |
| 423 | `api.remove(pid, did)` |
| 424 | `api.setPosition(pid, did, x, y)` |
| 430 | `Displayer:_setupScrollingTextAPI()` |
| 432 | `api.createList(pid, lid, x, y, w, h, cfg)` |
| 433 | `api.addText(pid, lid, text)` |
| 434 | `api.setTexts(pid, lid, texts)` |
| 435 | `api.getState(pid, lid)` |
| 436 | `api.setSpeed(pid, lid, s)` |
| 437 | `api.removeList(pid, lid)` |
| 438 | `api.setPosition(pid, lid, x, y)` |
| 444 | `Displayer:_setupScrollingSpriteAPI()` |
| 446 | `api.createList(pid, lid, x, y, w, h, cfg)` |
| 447 | `api.addSprite(pid, lid, d)` |
| 448 | `api.setSprites(pid, lid, s)` |
| 449 | `api.getState(pid, lid)` |
| 450 | `api.setSpeed(pid, lid, s)` |
| 451 | `api.removeList(pid, lid)` |
| 452 | `api.setPosition(pid, lid, x, y)` |
| 458 | `Displayer:_setupTimerAPI()` |
| 460 | `api.createPlayerTimer(p, t, d, cb, l)` |
| 461 | `api.createPlayerCountdown(p, c, d, cb, l)` |
| 462 | `api.pausePlayerTimer(p, t)` |
| 463 | `api.resumePlayerTimer(p, t)` |
| 464 | `api.pausePlayerCountdown(p, c)` |
| 465 | `api.resumePlayerCountdown(p, c)` |
| 466 | `api.removePlayerTimer(p, t)` |
| 467 | `api.removePlayerCountdown(p, c)` |
| 468 | `api.getPlayerTimer(p, t)` |
| 469 | `api.getPlayerCountdown(p, c)` |
| 470 | `api.createGlobalTimer(t, d, cb, l)` |
| 471 | `api.createGlobalCountdown(c, d, cb, l)` |
| 472 | `api.pauseGlobalTimer(t)` |
| 473 | `api.resumeGlobalTimer(t)` |
| 474 | `api.pauseGlobalCountdown(c)` |
| 475 | `api.resumeGlobalCountdown(c)` |
| 476 | `api.removeGlobalTimer(t)` |
| 477 | `api.removeGlobalCountdown(c)` |
| 478 | `api.getGlobalTimer(t)` |
| 479 | `api.getGlobalCountdown(c)` |
| 480 | `api.getAllGlobalTimers()` |
| 481 | `api.getAllGlobalCountdowns()` |
| 482 | `api.clearAllGlobalTimers()` |
| 483 | `api.clearAllGlobalCountdowns()` |
| 489 | `Displayer:_setupTextPanelAPI()` |
| 493 | `api.create(player_id, panel_id, text, x, y, style, options)` |
| 503 | `api.createWithChildren(player_id, panel_id, x, y, style, options)` |
| 513 | `api.updateText(player_id, panel_id, newText)` |
| 520 | `api.setChildren(player_id, panel_id, children)` |
| 527 | `api.setPosition(player_id, panel_id, x, y)` |
| 534 | `api.setOptions(player_id, panel_id, newOptions)` |
| 541 | `api.getSize(player_id, panel_id)` |
| 547 | `api.remove(player_id, panel_id)` |
| 555 | `api.get(player_id, panel_id)` |
| 573 | `Displayer:_setupSlicedSpriteAPI()` |
| 575 | `api.draw3(pid, lid, x, y, w, h, style, o)` |
| 576 | `api.draw5(pid, lid, x, y, w, h, style, o)` |
| 577 | `api.draw9(pid, lid, x, y, w, h, style, o)` |
| 578 | `api.erase(pid, lid)` |
| 579 | `api.drawTextPanel(pid, lid, x, y, text, style, options)` |
| 585 | `Displayer:formatTime(seconds, is_countdown)` |
| 595 | `Displayer:getScreenDimensions()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/displayer/logging`, `scripts/displayer/font-system`, `scripts/displayer/text-display`, `scripts/displayer/timer-display`, `scripts/displayer/scrolling-text-list`, `scripts/displayer/scrolling-sprite-list`, `scripts/displayer/timer-system`, `scripts/displayer/sliced-sprite`, `scripts/boom/main`

Net event subscriptions: `player_join`, `player_disconnect`

Net API references: `on`

> Static source scan: 601 lines, SHA-256 prefix `00330dfb9f34e83e`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
