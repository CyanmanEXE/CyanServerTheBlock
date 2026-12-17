# 📄 `scripts/displayer/font-system.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../displayer/font-system.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 157 | `ordered_font_names()` |
| 187 | `load_animation_metrics(anim_path)` |
| 223 | `FontSystem:loadAllFonts()` |
| 240 | `FontSystem:getGlyphState(font_name, char)` |
| 316 | `FontSystem:getGlyphDimensions(font_name, char)` |
| 331 | `FontSystem:isBattleFont(font_name)` |
| 343 | `FontSystem:getVirtualAdvance(font_name, char, scale)` |
| 356 | `FontSystem:getScreenAdvance(font_name, char, scale)` |
| 368 | `FontSystem:setupPlayer(player_id)` |
| 400 | `FontSystem:provideFontAssets(player_id, font_name)` |
| 417 | `FontSystem:provideAllFontAssets(player_id)` |
| 424 | `FontSystem:cleanupPlayer(player_id)` |
| 453 | `FontSystem:ensureAssetAllocated(player_id, font_name)` |
| 496 | `FontSystem:nextInstanceId(player_id, prefix)` |
| 529 | `FontSystem:drawGlyph(player_id, font_name, char, x, y, options)` |
| 604 | `FontSystem:updateGlyph(player_id, instance_id, updates)` |
| 674 | `FontSystem:eraseGlyph(player_id, instance_id)` |
| 684 | `FontSystem:eraseGlyphsByPrefix(player_id, prefix)` |
| 696 | `FontSystem:allocateAllFontsForPlayer(player_id)` |
| 748 | `FontSystem:init()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/displayer/logging`, `scripts/boom/main`, `scripts/utils/async`

Net event subscriptions: `player_request`, `player_join`, `player_disconnect`

Net API references: `on`, `player_alloc_sprite`, `player_dealloc_sprite`, `player_draw_sprite`, `player_erase_sprite`, `provide_asset_for_player`

> Static source scan: 791 lines, SHA-256 prefix `194fe98cbb6fd977`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
