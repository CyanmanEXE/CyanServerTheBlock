# 📄 `scripts/net-games/npcs/bot.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../net-games/npcs/bot.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 10 | `Bot.spawn(cfg)` |
| 81 | `followup_config()` |
| 85 | `out.on_finish(...)` |
| 99 | `on_yes()` |
| 108 | `on_no()` |
| 117 | `on_cancel()` |
| 136 | `dialogue_cfg.on_finish(...)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/libs/direction`, `scripts/net-games/dialogue/dialogue`, `scripts/net-games/logging`, `scripts/net-games/npcs/talk`, `scripts/net-games/npcs/talk_vert_menu`

Net event subscriptions: `actor_interaction`

Net API references: `create_bot`, `get_bot_name`, `get_object_by_name`, `get_player_position`, `on`, `set_bot_direction`

> Static source scan: 153 lines, SHA-256 prefix `85f95f662358637e`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
