# 📄 `scripts/net-games/npcs/prog_prompt_dialogue_2.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../net-games/npcs/prog_prompt_dialogue_2.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 12 | `dbg(msg)` |
| 47 | `basic_prog_ui(box_id)` |
| 106 | `prog_ui_prompt(box_id)` |
| 113 | `prog_ui_dialogue(box_id)` |
| 142 | `on_yes()` |
| 169 | `on_no()` |
| 192 | `on_cancel()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/libs/direction`, `scripts/net-games/dialogue/dialogue`, `scripts/net-games/logging`

Net event subscriptions: `actor_interaction`

Net API references: `create_bot`, `get_object_by_name`, `get_player_position`, `on`, `set_bot_direction`

> Static source scan: 206 lines, SHA-256 prefix `bff52e42b3ee1617`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
