# 📄 `scripts/net-games/dialogue/prompt.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../net-games/dialogue/prompt.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 22 | `has_asset(path)` |
| 28 | `safe_provide(player_id, path)` |
| 33 | `play_cursor_move_sfx(player_id)` |
| 39 | `draw_backdrop(player_id, ui)` |
| 43 | `erase_backdrop(player_id)` |
| 47 | `ensure_cursor_asset(player_id)` |
| 60 | `selector_draw(player_id, draw_id, virtual_x, virtual_y, z, scale)` |
| 72 | `selector_erase(player_id, draw_id)` |
| 76 | `normalize_ui(ui)` |
| 112 | `build_prompt_text(question, ui)` |
| 155 | `options_visible(player_id, box_id)` |
| 160 | `remove_choices(player_id, inst)` |
| 168 | `begin_session(player_id, opts)` |
| 176 | `pressed(session, action)` |
| 182 | `guard(session, seconds)` |
| 189 | `mk_id(player_id)` |
| 194 | `PromptInstance:new(player_id, opts)` |
| 224 | `PromptInstance:render_initial()` |
| 267 | `PromptInstance:render_choices()` |
| 301 | `glyph_height(char)` |
| 323 | `PromptInstance:render_cursor()` |
| 335 | `PromptInstance:update(dt)` |
| 449 | `ensure_tick()` |
| 463 | `Prompt.yesno(player_id, opts)` |
| 502 | `Prompt.close(player_id, _reason, opts)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/player-interface/main`, `scripts/net-games/ui/nameplate-service`, `scripts/displayer/displayer`, `scripts/displayer/text-layout`, `scripts/displayer/text-display`, `scripts/net-games/ui/textbox-surface`, `scripts/net-games/logging`

Net event subscriptions: `tick`, `player_disconnect`

Net API references: `has_asset`, `on`, `play_sound`, `play_sound_for_player`, `player_alloc_sprite`, `player_draw_sprite`, `player_erase_sprite`, `provide_asset_for_player`

> Static source scan: 548 lines, SHA-256 prefix `fa63f8fe3dcdaefd`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
