# 📄 `scripts/cosmo.lua`

[🏠 Documentation home](../index.md) · [⬆ Parent folder](../index.md) · [Source](../../cosmo.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 43 | `log(message)` |
| 47 | `spawn_cosmo_from_tiled()` |
| 97 | `enable_cosmetic(player_id)` |
| 118 | `disable_cosmetic(player_id)` |
| 163 | `is_enabled(player_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/net-games/main`, `scripts/net-games/helpers/net-helpers`

Net event subscriptions: `actor_interaction`, `player_join`, `player_disconnect`

Net API references: `create_bot`, `get_object_by_id`, `is_bot`, `list_areas`, `list_objects`, `message_player`, `on`

> Static source scan: 166 lines, SHA-256 prefix `dfeb809cc17ad8d6`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
