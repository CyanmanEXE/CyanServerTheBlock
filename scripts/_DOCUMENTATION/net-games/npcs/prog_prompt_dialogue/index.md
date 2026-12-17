# 📄 `scripts/net-games/npcs/prog_prompt_dialogue.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../net-games/npcs/prog_prompt_dialogue.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 13 | `dbg(msg)` |
| 53 | `basic_prog_ui(box_id)` |
| 123 | `prog_ui_prompt()` |
| 129 | `prog_ui_dialogue()` |
| 160 | `on_yes()` |
| 185 | `on_no()` |
| 208 | `on_cancel()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/libs/direction`, `scripts/net-games/dialogue/dialogue`, `scripts/net-games/logging`

Net event subscriptions: `actor_interaction`

Net API references: `create_bot`, `get_bot_name`, `get_object_by_name`, `get_player_position`, `on`, `set_bot_direction`

> Static source scan: 222 lines, SHA-256 prefix `994e8b7328d56538`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
