# 📄 `scripts/net-games/dialogue/dialogue.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../net-games/dialogue/dialogue.lua)

## Forced presentation handoff

`force_close(player_id, reason)` immediately retires only that player's dialogue backdrop, textbox, nameplate and owned control session, without invoking the ordinary completion callback. This includes overlay-only dialogue (which has no input session). `start` rejects new dialogue while PlayerInterface reports an exclusive full-screen session. Normal dialogue closing remains animated.

## Source-declared functions

| Line | Signature |
|---:|---|
| 23 | `draw_backdrop(player_id, ui)` |
| 27 | `erase_backdrop(player_id)` |
| 34 | `begin_session(player_id, opts)` |
| 42 | `guard_session(session, seconds)` |
| 48 | `session_button(session, action)` |
| 54 | `default_opts()` |
| 70 | `merge(a, b)` |
| 75 | `mk_box_id(player_id, ui)` |
| 79 | `close_instance(player_id, reason)` |
| 116 | `finish_instance(player_id, inst)` |
| 146 | `attach_tick()` |
| 241 | `Dialogue.is_active(player_id)` |
| 245 | `Dialogue.prompt_yesno(player_id, opts)` |
| 249 | `Dialogue.prompt_menu(player_id, opts)` |
| 253 | `Dialogue.start(player_id, script, opts)` |
| 437 | `Dialogue.force_close(player_id,reason)` |
| 451 | `Dialogue.close(player_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/net-games/main`, `scripts/net-games/ui/nameplate-service`, `scripts/displayer/displayer`, `scripts/displayer/text-display`, `scripts/net-games/ui/textbox-surface`, `scripts/player-interface/main`, `scripts/net-games/dialogue/constants`, `scripts/net-games/dialogue/prompt`, `scripts/net-games/dialogue/prompt_vertical`, `scripts/net-games/logging`

Net event subscriptions: `tick`, `player_disconnect`

Net API references: `on`

> Static source scan: 469 lines, SHA-256 prefix `b4eea50cced137ea`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
