# 📄 `scripts/net-games/npcs/prog_vert_prompt_lime.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../net-games/npcs/prog_vert_prompt_lime.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 27 | `play_sfx(player_id, path)` |
| 38 | `shallow_copy(t)` |
| 88 | `build_options()` |
| 115 | `on_yes()` |
| 161 | `on_no()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/libs/direction`, `scripts/net-games/dialogue/startup`, `scripts/net-games/dialogue/dialogue`, `scripts/net-games/npcs/talk`, `scripts/net-games/npcs/talk_vert_menu`, `scripts/net-games/npcs/talk_presets`

Net event subscriptions: `actor_interaction`

Net API references: `create_bot`, `get_bot_name`, `get_object_by_name`, `get_player_position`, `on`, `play_sound`, `play_sound_for_player`, `provide_asset_for_player`, `set_bot_direction`

> Static source scan: 171 lines, SHA-256 prefix `fe4e2a1387e65e16`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
