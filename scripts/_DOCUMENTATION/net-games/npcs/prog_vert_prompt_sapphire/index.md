# 📄 `scripts/net-games/npcs/prog_vert_prompt_sapphire.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../net-games/npcs/prog_vert_prompt_sapphire.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 57 | `copy_frame_preset(preset)` |
| 70 | `build_options()` |
| 82 | `build_ui_config(box_id)` |
| 160 | `build_layout_config()` |
| 201 | `open_vertical_menu(player_id, intro_text)` |
| 217 | `on_select(choice, index)` |
| 246 | `on_yes()` |
| 250 | `on_no()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/libs/direction`, `scripts/net-games/dialogue/startup`, `scripts/net-games/dialogue/dialogue`, `scripts/net-games/dialogue/prompt`, `scripts/net-games/dialogue/prompt_vertical`, `scripts/net-games/npcs/talk_presets`

Net event subscriptions: `actor_interaction`

Net API references: `create_bot`, `get_bot_name`, `get_object_by_name`, `get_player_position`, `on`, `set_bot_direction`

> Static source scan: 262 lines, SHA-256 prefix `44a3b3e1957fb012`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
