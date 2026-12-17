# 📄 `scripts/displayer/nameplate.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../displayer/nameplate.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 11 | `ceil_div(a, b)` |
| 13 | `Nameplate:new(font_system)` |
| 52 | `Nameplate:setTextAPI(api)` |
| 57 | `Nameplate:ensureAssets(player_id)` |
| 97 | `Nameplate:cleanupPlayer(player_id)` |
| 117 | `Nameplate:_redraw(player_id, np, assets)` |
| 260 | `Nameplate:attach(player_id, player_data, box_id, box_data, cfg)` |
| 419 | `on_update(values)` |
| 438 | `on_update(values)` |
| 448 | `Nameplate:erase(player_id, player_data, box_data)` |
| 547 | `Nameplate:begin_close(player_id, player_data, box_data, cfg)` |
| 604 | `on_update(values)` |
| 608 | `on_complete()` |
| 624 | `Nameplate:update(player_id, player_data, box_data, dt)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/animation-engine/animation-engine`

Net event subscriptions: `player_disconnect`

Net API references: `on`, `player_alloc_sprite`, `player_dealloc_sprite`, `player_draw_sprite`, `player_erase_sprite`, `provide_asset_for_player`

> Static source scan: 628 lines, SHA-256 prefix `aa5aa842fae14c60`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
