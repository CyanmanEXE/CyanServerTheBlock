# 📄 `scripts/bot/create_custom_bot.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../bot/create_custom_bot.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 1 | `create_custom_bot(id, initial_data)` |
| 18 | `bot._tick(delta_time)` |
| 57 | `bot.message_player(player_id, message)` |
| 61 | `bot.question_player(player_id, message)` |
| 65 | `bot.quiz_player(player_id, option_a, option_b, option_c)` |
| 69 | `bot._handle_actor_interaction(player_id, other_id)` |
| 79 | `bot._handle_textbox_response(player_id, response)` |
| 85 | `bot._handle_player_disconnect(player_id)` |

## 🔗 Dependencies and runtime integration

No literal `require` imports detected.

No literal Net event subscriptions detected.

Net API references: `create_bot`, `get_bot_area`, `get_player_position`, `list_players`, `message_player`, `move_bot`, `question_player`, `quiz_player`

> Static source scan: 96 lines, SHA-256 prefix `07cc83393658de10`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
