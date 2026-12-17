# 📄 `scripts/net-games/ui/nameplate.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../net-games/ui/nameplate.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 12 | `ceil_div(a, b)` |
| 14 | `Nameplate:new(font_system)` |
| 57 | `Nameplate:setTextAPI(api)` |
| 64 | `plate_textures(self, textures)` |
| 76 | `Nameplate:ensureAssets(player_id, textures, required_mids)` |
| 117 | `Nameplate:is_attached(player_id, box_id)` |
| 122 | `Nameplate:cleanupPlayer(player_id)` |
| 141 | `Nameplate:_current(player_id, np)` |
| 147 | `Nameplate:_redraw(player_id, np, assets)` |
| 282 | `Nameplate:attach(player_id, player_data, box_id, box_data, cfg)` |
| 445 | `on_update(values)` |
| 453 | `on_complete(_, interrupted)` |
| 486 | `on_update(values)` |
| 498 | `Nameplate:_erase_instance(player_id, np, suppress_callback)` |
| 533 | `Nameplate:erase(player_id, player_data, box_data, suppress_callback)` |
| 541 | `Nameplate:begin_close(player_id, player_data, box_data, cfg)` |
| 571 | `on_update(values)` |
| 576 | `on_complete(_, interrupted)` |
| 602 | `Nameplate:update(player_id, player_data, box_data, dt)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/net-games/logging`, `scripts/animation-engine/animation-engine`

Net event subscriptions: `player_disconnect`, `player_area_transfer`

Net API references: `on`, `player_alloc_sprite`, `player_dealloc_sprite`, `player_draw_sprite`, `player_erase_sprite`, `provide_asset_for_player`

> Static source scan: 606 lines, SHA-256 prefix `d054efb506895ad9`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
