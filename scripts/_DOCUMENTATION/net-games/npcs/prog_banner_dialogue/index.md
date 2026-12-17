# 📄 `scripts/net-games/npcs/prog_banner_dialogue.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../net-games/npcs/prog_banner_dialogue.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 10 | `dbg(msg)` |
| 20 | `ensure_backdrop_sprite(player_id)` |
| 28 | `draw_backdrop(player_id, backdrop, z)` |
| 57 | `erase_backdrop(player_id)` |
| 91 | `ensure_tick()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/libs/direction`, `scripts/displayer/displayer`

Net event subscriptions: `tick`, `actor_interaction`, `player_disconnect`

Net API references: `create_bot`, `get_object_by_name`, `get_player_position`, `on`, `player_alloc_sprite`, `player_draw_sprite`, `player_erase_sprite`, `provide_asset_for_player`, `set_bot_direction`

> Static source scan: 164 lines, SHA-256 prefix `130ce6dcb12cb221`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
