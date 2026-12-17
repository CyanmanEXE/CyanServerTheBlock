# 📄 `scripts/net-games/dialogue/prompt_vertical.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../net-games/dialogue/prompt_vertical.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 16 | `mdbg(pid, msg)` |
| 37 | `merge_assets(overrides)` |
| 50 | `play_cursor_move_sfx(player_id)` |
| 60 | `draw_backdrop(player_id, ui)` |
| 64 | `erase_backdrop(player_id)` |
| 69 | `get_text_width(text, font, scale)` |
| 82 | `draw_text(inst, text, x, y, font, scale, z, id, tint)` |
| 127 | `erase_text(inst, id)` |
| 136 | `begin_session(player_id, opts)` |
| 144 | `pressed(session, action, allow_repeat)` |
| 152 | `guard(session, seconds)` |
| 158 | `mk_id(player_id)` |
| 162 | `clamp(v, a, b)` |
| 168 | `ensure_tick()` |
| 183 | `provide_ui_assets(player_id, assets)` |
| 194 | `alloc_ui_sprites(inst)` |
| 218 | `draw_sprite(inst, sprite_id, draw_id, x, y, z, s, anim_state)` |
| 234 | `draw_sprite_xy(inst, sprite_id, draw_id, x, y, z, sx, sy, anim_state)` |
| 250 | `draw_menu_frame_overlay(inst, draw_id, x, y, z, s, anim_state, frame_cfg)` |
| 277 | `erase_sprite(player_id, draw_id)` |
| 282 | `normalize_ui(ui)` |
| 310 | `normalize_layout(layout)` |
| 396 | `PromptMenuInstance:new(player_id, opts)` |
| 493 | `PromptMenuInstance:render_textbox()` |
| 546 | `PromptMenuInstance:menu_origin()` |
| 569 | `PromptMenuInstance:start_close(reason, keep_textbox)` |
| 600 | `PromptMenuInstance:render_menu_window()` |
| 617 | `PromptMenuInstance:clear_shop_marquees()` |
| 624 | `PromptMenuInstance:clear_menu_text()` |
| 634 | `PromptMenuInstance:update_scroll_for_selection(force)` |
| 652 | `set_textbox_indicator_enabled(player_id, box_id, enabled)` |
| 658 | `PromptMenuInstance:menu_overlays_visible()` |
| 662 | `PromptMenuInstance:set_locked(locked)` |
| 682 | `PromptMenuInstance:update_cursor_bob(dt)` |
| 698 | `ease_out_quad(x)` |
| 712 | `compact_price(value)` |
| 720 | `fit_text(text, font, scale, max_width)` |
| 731 | `render_shop_column(inst, text, x, y, width, id, selected, speed, tint)` |
| 771 | `frame_offset(layout, value)` |
| 778 | `PromptMenuInstance:render_menu_contents(force)` |
| 1034 | `PromptMenuInstance:start_text_intro()` |
| 1048 | `PromptMenuInstance:become_ready()` |
| 1072 | `PromptMenuInstance:select_current()` |
| 1088 | `self._post_close_cb()` |
| 1092 | `PromptMenuInstance:do_cancel()` |
| 1102 | `self._post_close_cb()` |
| 1117 | `PromptMenuInstance:restart_shop_item_intro()` |
| 1123 | `PromptMenuInstance:update(_dt)` |
| 1295 | `PromptVertical.menu(player_id, opts)` |
| 1331 | `PromptVertical._finalize_close(player_id, _reason, opts)` |
| 1387 | `PromptVertical.close(player_id, _reason, opts)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/player-interface/main`, `scripts/net-games/ui/nameplate-service`, `scripts/displayer/displayer`, `scripts/displayer/text-display`, `scripts/net-games/ui/textbox-surface`, `scripts/net-games/logging`

Net event subscriptions: `tick`

Net API references: `on`, `play_sound`, `play_sound_for_player`, `player_alloc_sprite`, `player_draw_sprite`, `player_erase_sprite`, `provide_asset_for_player`

> Static source scan: 1395 lines, SHA-256 prefix `d6585879c48c7857`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
