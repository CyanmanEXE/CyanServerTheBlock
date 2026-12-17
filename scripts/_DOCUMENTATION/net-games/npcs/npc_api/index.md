# 📄 `scripts/net-games/npcs/npc_api.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../net-games/npcs/npc_api.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 14 | `M.play_sfx(player_id, path)` |
| 25 | `M.face_player(bot_id, bot_pos, player_id)` |
| 35 | `M.bind_confirm_interaction(bot_id, bot_pos, handler, opts)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/net-games/logging`, `scripts/libs/direction`, `scripts/net-games/dialogue/startup`, `scripts/net-games/dialogue/dialogue`, `scripts/net-games/npcs/talk_vert_menu`

Net event subscriptions: `actor_interaction`

Net API references: `get_player_position`, `on`, `play_sound`, `play_sound_for_player`, `provide_asset_for_player`, `set_bot_direction`

> Static source scan: 60 lines, SHA-256 prefix `360730a8e32b8b29`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
