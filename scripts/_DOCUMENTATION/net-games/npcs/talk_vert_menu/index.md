# 📄 `scripts/net-games/npcs/talk_vert_menu.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../net-games/npcs/talk_vert_menu.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 17 | `play_sfx(player_id, path)` |
| 27 | `set_menu_locked(menu, locked)` |
| 33 | `set_indicator(ui, enabled)` |
| 39 | `apply_default_layout_frame(talk_cfg, layout)` |
| 51 | `pending_menu(pid, state)` |
| 58 | `say_with_menu(pid, state, text, finish_on_waiting, on_done)` |
| 74 | `on_complete()` |
| 87 | `ask_for_more(pid, state, text)` |
| 96 | `show_post_selection(pid, state, choice_id, choice_text)` |
| 109 | `begin_confirmation(pid, state, choice_id, choice_text)` |
| 123 | `on_yes()` |
| 129 | `on_no()` |
| 147 | `show_goodbye(pid, state)` |
| 156 | `on_complete()` |
| 176 | `ensure_tick()` |
| 198 | `TalkVertMenu.is_busy(player_id)` |
| 206 | `TalkVertMenu.open(player_id, bot_name, talk_cfg, menu_cfg)` |
| 244 | `on_choose(choice, index, menu)` |
| 263 | `menu._post_close_cb()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/net-games/npcs/talk`, `scripts/net-games/npcs/talk_presets`, `scripts/net-games/dialogue/dialogue`, `scripts/net-games/dialogue/prompt`, `scripts/net-games/dialogue/prompt_vertical`, `scripts/net-games/logging`

Net event subscriptions: `tick`, `player_disconnect`

Net API references: `on`, `play_sound`, `play_sound_for_player`, `provide_asset_for_player`

> Static source scan: 286 lines, SHA-256 prefix `39ee41a39e260686`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
