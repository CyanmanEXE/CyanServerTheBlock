# 📄 `scripts/displayer/font-system.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../displayer/font-system.lua)

## Provisioning and allocation

FontSystem follows a two-stage join workflow modeled after the tournament UI: send every registered texture and animation on `player_join`, allow a one-second tick-driven settle period, reassert the paths, allocate the sprites and briefly draw them off screen. It does not eagerly allocate on `player_request` or use an Async sleep for every font. The 24 variants still use 47 unique paths; no combined font atlas is requested. See [manifest and validation](../readme.md#part-3).

`setupPlayer(player_id)` and `allocateAllFontsForPlayer(player_id)` return a completion boolean and a count table including `font_count`, `allocated_fonts`, `requested_paths`, `confirmed_paths`, `queued_glyphs` and `warming`. A menu can explicitly request a warm-up, but cannot bypass the settle interval. Glyphs awaiting their font retain their real logical IDs; updates change the stored properties and erases discard pending glyphs. `tick(dt)` flushes the current queued glyphs after allocation, removes hidden prewarm instances and handles a bounded retry; disconnect cancels all pending work.

## Source-declared functions

| Line | Signature |
|---:|---|
| 158 | `ordered_font_names()` |
| 188 | `load_animation_metrics(anim_path)` |
| 224 | `FontSystem:loadAllFonts()` |
| 241 | `FontSystem:getGlyphState(font_name, char)` |
| 317 | `FontSystem:getGlyphDimensions(font_name, char)` |
| 332 | `FontSystem:isBattleFont(font_name)` |
| 344 | `FontSystem:getVirtualAdvance(font_name, char, scale)` |
| 357 | `FontSystem:getScreenAdvance(font_name, char, scale)` |
| 370 | `init_player_state(self, player_id)` |
| 390 | `FontSystem:setupPlayer(player_id)` |
| 396 | `request_font_path(player_id, font_name, path, phase)` |
| 418 | `FontSystem:provideFontAssets(player_id, font_name)` |
| 442 | `confirm_font_paths(self, player_id, font_name)` |
| 467 | `FontSystem:provideAllFontAssets(player_id)` |
| 476 | `FontSystem:cleanupPlayer(player_id)` |
| 507 | `FontSystem:ensureAssetAllocated(player_id, font_name)` |
| 576 | `FontSystem:nextInstanceId(player_id, prefix)` |
| 602 | `render_glyph(self, player_id, instance_id, inst)` |
| 634 | `FontSystem:drawGlyph(player_id, font_name, char, x, y, options)` |
| 675 | `FontSystem:updateGlyph(player_id, instance_id, updates)` |
| 717 | `FontSystem:eraseGlyph(player_id, instance_id)` |
| 729 | `FontSystem:eraseGlyphsByPrefix(player_id, prefix)` |
| 741 | `FontSystem:allocateAllFontsForPlayer(player_id)` |
| 774 | `log_warmup_result(self, player_id, phase)` |
| 795 | `FontSystem:tick(dt)` |
| 829 | `FontSystem:init()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/displayer/logging`, `scripts/boom/main`

Net event subscriptions: `player_join`, `tick`, `player_disconnect`

Net API references: `has_asset`, `is_player`, `on`, `player_alloc_sprite`, `player_dealloc_sprite`, `player_draw_sprite`, `player_erase_sprite`, `provide_asset_for_player`

> Static source scan: 861 lines, SHA-256 prefix `b18d8e2117066917`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
