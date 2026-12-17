# 📄 `scripts/displayer/scrolling-sprite-list.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../displayer/scrolling-sprite-list.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 23 | `SpriteEntry:new(list_obj, player_id, list_id, index, def)` |
| 54 | `SpriteEntry:setPosition(x, y)` |
| 60 | `SpriteEntry:setColor(r, g, b, a)` |
| 68 | `SpriteEntry:setScale(sx, sy)` |
| 74 | `SpriteEntry:setAnimationState(state)` |
| 79 | `SpriteEntry:redraw()` |
| 119 | `SpriteEntry:destroy()` |
| 133 | `SpriteEntry:startScroll(delay, distance, speed)` |
| 147 | `SpriteEntry:_beginScroll(distance, speed)` |
| 177 | `on_update(values)` |
| 181 | `on_complete()` |
| 199 | `ScrollingSpriteList:init()` |
| 232 | `ScrollingSpriteList:setupPlayer(player_id)` |
| 245 | `ScrollingSpriteList:cleanupPlayer(player_id)` |
| 265 | `getFirstState(anim_path)` |
| 289 | `ScrollingSpriteList:ensureSpriteAsset(player_id, sprite_def)` |
| 328 | `ScrollingSpriteList:_computeGridPositions(config)` |
| 368 | `ScrollingSpriteList:_drawBackdrop(player_id, list_id, config)` |
| 395 | `ScrollingSpriteList:createScrollingList(player_id, list_id, x, y, width, height, config)` |
| 481 | `list_object:onEntryFinished()` |
| 493 | `list_object:getEntry(index)` |
| 497 | `list_object:addSprite(sprite_def)` |
| 504 | `list_object:setSprites(sprites)` |
| 509 | `list_object:setSpeed(speed)` |
| 513 | `list_object:setPosition(x, y)` |
| 544 | `list_object:destroy()` |
| 560 | `list_object:_recreateEntries()` |
| 590 | `ScrollingSpriteList:updateAll(delta)` |
| 593 | `ScrollingSpriteList:getList(player_id, list_id)` |
| 598 | `ScrollingSpriteList:removeScrollingList(player_id, list_id)` |
| 604 | `ScrollingSpriteList:setListPosition(player_id, list_id, x, y)` |
| 610 | `ScrollingSpriteList:setListSpeed(player_id, list_id, speed)` |
| 616 | `ScrollingSpriteList:addSpriteToList(player_id, list_id, sprite_def)` |
| 622 | `ScrollingSpriteList:setListSprites(player_id, list_id, sprites)` |
| 628 | `ScrollingSpriteList:getListState(player_id, list_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/displayer/logging`, `scripts/animation-engine/animation-engine`, `scripts/boom/main`

Net event subscriptions: `player_join`, `player_disconnect`, `tick`

Net API references: `on`, `player_alloc_sprite`, `player_dealloc_sprite`, `player_draw_sprite`, `player_erase_sprite`, `provide_asset_for_player`

> Static source scan: 648 lines, SHA-256 prefix `5eef7ba023aea974`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
