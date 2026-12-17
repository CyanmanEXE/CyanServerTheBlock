# 📄 `scripts/net-games/ui/textbox-surface.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../net-games/ui/textbox-surface.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 22 | `player_data(player_id)` |
| 31 | `asset(player_id, texture, animation, initial_state)` |
| 52 | `Visuals.text_rect(ui)` |
| 86 | `Visuals.nameplate_box_data(ui, data)` |
| 112 | `draw_panel(player_id, surface, sprite_id, props)` |
| 121 | `set_fold(player_id, surface, factor)` |
| 135 | `hide_mug(player_id, surface)` |
| 144 | `refresh_tint(player_id, surface, ui)` |
| 175 | `draw_mug(player_id, draw_id, ui, state, d)` |
| 208 | `Visuals.draw(player_id, draw_id, ui)` |
| 330 | `Visuals.phase(player_id, draw_id)` |
| 335 | `Visuals.begin_close(player_id, draw_id)` |
| 347 | `Visuals.update(player_id, draw_id, ui, textbox_state, dt)` |
| 379 | `Visuals.hold(player_id, draw_id)` |
| 392 | `Visuals.release_hold(handle)` |
| 412 | `Visuals.erase(player_id, draw_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/net-games/logging`

Net event subscriptions: `player_disconnect`

Net API references: `on`, `player_alloc_sprite`, `player_draw_sprite`, `player_erase_sprite`, `provide_asset_for_player`

> Static source scan: 441 lines, SHA-256 prefix `f7e40b5333521f1d`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
