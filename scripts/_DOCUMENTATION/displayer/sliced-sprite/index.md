# 📄 `scripts/displayer/sliced-sprite.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../displayer/sliced-sprite.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 20 | `normalize_text_scale(value, fallback)` |
| 43 | `round(value)` |
| 51 | `fail(message)` |
| 55 | `player_state(player_id)` |
| 67 | `load_animation(anim_path)` |
| 87 | `animation_state_metrics(anim_path, anim_state)` |
| 144 | `copy_part(raw)` |
| 154 | `resolve_part(style, raw, label)` |
| 195 | `ensure_asset(player_id, part)` |
| 234 | `erase_object_ids(player_id, object_ids)` |
| 262 | `sprite_native_dimensions(def)` |
| 279 | `sprite_rendered_dimensions(def, sprite_scale)` |
| 286 | `draw_sprite_instance(player_id, object_id, def, x, y, sprite_scale, options)` |
| 348 | `begin_instance(player_id, logical_id, signature, suffixes)` |
| 376 | `draw_piece(player_id, object_id, part, x, y, width, height, options)` |
| 416 | `resolve_strip_parts(style, count, default_middle_stretch)` |
| 444 | `strip_signature(kind, orientation, parts, stable_weights)` |
| 460 | `draw_strip(player_id, logical_id, x, y, width, height, style, options, count, kind, default_middle_stretch)` |
| 570 | `SlicedSprite.draw3(player_id, logical_id, x, y, width, height, style, options)` |
| 574 | `SlicedSprite.draw5(player_id, logical_id, x, y, width, height, style, options)` |
| 578 | `resolve_nine(style)` |
| 594 | `nine_signature(parts)` |
| 607 | `same_number(a, b)` |
| 614 | `fit_nine_axis(origin, size, leading, trailing, fit, min_inner)` |
| 639 | `SlicedSprite.draw9(player_id, logical_id, x, y, width, height, style, options)` |
| 645 | `finite(v)` |
| 676 | `valid_scale(v)` |
| 770 | `SlicedSprite.erase(player_id, logical_id)` |
| 784 | `SlicedSprite.cleanupPlayer(player_id)` |
| 816 | `normalize_edges(value, fallback)` |
| 838 | `normalize_alignment(value, fallback)` |
| 847 | `alignment_offset(alignment, available, used)` |
| 858 | `main_axis_distribution(alignment, available, used, count, base_spacing)` |
| 881 | `TextPanel:new(player_id, logical_id, x, y, text, style, options)` |
| 905 | `TextPanel:_measure_child(child, inner_max_width)` |
| 997 | `TextPanel:_draw_text_child(player_id, child, m, base_x, base_y, z, glyph_ids)` |
| 1035 | `TextPanel:_draw_sprites_child(player_id, child, m, base_x, base_y, z, sprite_ids, child_idx)` |
| 1075 | `TextPanel:_redraw()` |
| 1221 | `draw_child(m, slot_x, slot_y, slot_w, slot_h)` |
| 1294 | `TextPanel:getSize()` |
| 1298 | `TextPanel:setText(new_text)` |
| 1305 | `TextPanel:setChildren(children)` |
| 1311 | `TextPanel:setPosition(x, y)` |
| 1318 | `TextPanel:setOptions(new_options)` |
| 1334 | `TextPanel:destroy()` |
| 1355 | `SlicedSprite.drawTextPanel(player_id, logical_id, x, y, text, style, options)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/displayer/logging`, `scripts/boom/main`, `scripts/displayer/text-layout`, `scripts/displayer/font-system`

Net event subscriptions: `tick`, `player_disconnect`

Net API references: `is_player`, `on`, `player_alloc_sprite`, `player_dealloc_sprite`, `player_draw_sprite`, `player_erase_sprite`, `provide_asset_for_player`

> Static source scan: 1367 lines, SHA-256 prefix `c53fea542f2958a8`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
