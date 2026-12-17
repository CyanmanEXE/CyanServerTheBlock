# 📄 `scripts/net-games/npcs/talk.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../net-games/npcs/talk.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 19 | `shallow_copy(t)` |
| 25 | `deep_merge(dst, src)` |
| 37 | `normalize_script(lines_or_text)` |
| 47 | `force_indicator_on(player_id, box_id)` |
| 55 | `get_talk_vert_menu()` |
| 65 | `build_ui(cfg, bot_name, opts)` |
| 73 | `get_pack_from_cfg(cfg)` |
| 78 | `resolve_layout(cfg, menu_cfg)` |
| 91 | `resolve_flow(cfg, menu_cfg)` |
| 110 | `resolve_sfx(cfg, menu_cfg)` |
| 127 | `resolve_options(menu_cfg)` |
| 150 | `infer_exit_index(options, explicit_exit_index)` |
| 169 | `Talk.start(player_id, script, cfg, bot_name, extra_opts)` |
| 202 | `Talk.prompt_yesno(player_id, question, cfg, bot_name, handlers)` |
| 222 | `Talk.vert_menu(player_id, bot_name, cfg, menu_cfg)` |
| 263 | `pick_text(...)` |
| 300 | `open_menu()` |
| 329 | `on_yes()` |
| 345 | `on_no()` |
| 363 | `on_cancel()` |
| 374 | `Talk.prompt_then_talk(player_id, question, yes_script, no_script, cfg, bot_name)` |
| 378 | `on_yes()` |
| 384 | `on_no()` |
| 413 | `Talk._build_ui(cfg, bot_name, opts)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/libs/direction`, `scripts/net-games/logging`, `scripts/net-games/dialogue/dialogue`, `scripts/net-games/npcs/talk_presets`, `scripts/net-games/ui/bot-style`, `scripts/net-games/npcs/menu_options`, `scripts/displayer/displayer`, `scripts/net-games/npcs/talk_vert_menu`, `scripts/net-games/npcs/bot`

No literal Net event subscriptions detected.

Net API references: `play_sound`, `play_sound_for_player`, `provide_asset_for_player`

> Static source scan: 418 lines, SHA-256 prefix `cd0aa4d9c6081189`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
