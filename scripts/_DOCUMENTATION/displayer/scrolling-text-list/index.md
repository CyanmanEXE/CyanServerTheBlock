# 📄 `scripts/displayer/scrolling-text-list.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../displayer/scrolling-text-list.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 15 | `normalize_scale(value, fallback)` |
| 21 | `getFontHeight(font_name, scale)` |
| 33 | `TextEntry:new(list_obj, player_id, list_id, index, text, config)` |
| 55 | `TextEntry:_createGlyphs(y_offset)` |
| 114 | `TextEntry:_updatePositions(y_offset)` |
| 122 | `TextEntry:setPosition(x, y)` |
| 130 | `TextEntry:setColor(r, g, b, a)` |
| 147 | `TextEntry:setScale(scale)` |
| 154 | `TextEntry:destroy()` |
| 172 | `TextEntry:startScroll(delay, distance, speed)` |
| 186 | `TextEntry:_beginScroll(distance, speed)` |
| 199 | `on_update(values)` |
| 202 | `on_complete()` |
| 218 | `ScrollingTextList:init()` |
| 253 | `ScrollingTextList:setupPlayer(player_id)` |
| 265 | `ScrollingTextList:cleanupPlayer(player_id)` |
| 280 | `ScrollingTextList:_drawBackdrop(player_id, list_id, config)` |
| 303 | `ScrollingTextList:_computeGridPositions(config)` |
| 317 | `ScrollingTextList:createScrollingList(player_id, list_id, x, y, width, height, config)` |
| 399 | `list_object:onEntryFinished()` |
| 411 | `list_object:getEntry(index)` |
| 415 | `list_object:addText(text)` |
| 421 | `list_object:setTexts(texts)` |
| 426 | `list_object:setScale(scale)` |
| 432 | `list_object:setSpeed(speed)` |
| 437 | `list_object:setPosition(x, y)` |
| 460 | `list_object:destroy()` |
| 480 | `list_object:_recreateEntries()` |
| 514 | `ScrollingTextList:updateAll(delta)` |
| 517 | `ScrollingTextList:getList(player_id, list_id)` |
| 522 | `ScrollingTextList:removeScrollingList(player_id, list_id)` |
| 528 | `ScrollingTextList:setListPosition(player_id, list_id, x, y)` |
| 534 | `ScrollingTextList:setListSpeed(player_id, list_id, speed)` |
| 540 | `ScrollingTextList:addTextToList(player_id, list_id, text)` |
| 546 | `ScrollingTextList:setListTexts(player_id, list_id, texts)` |
| 552 | `ScrollingTextList:getListState(player_id, list_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/displayer/logging`, `scripts/displayer/font-system`, `scripts/animation-engine/animation-engine`

Net event subscriptions: `player_join`, `player_disconnect`, `tick`

Net API references: `on`, `player_alloc_sprite`, `player_dealloc_sprite`, `player_draw_sprite`, `player_erase_sprite`, `provide_asset_for_player`

> Static source scan: 572 lines, SHA-256 prefix `3625d11f6ba8e119`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
