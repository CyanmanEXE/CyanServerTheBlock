# 📄 `scripts/player-interface/input/api.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../player-interface/input/api.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 35 | `make_controller(player_id, opts)` |
| 93 | `API.set_controller_class(class)` |
| 97 | `API.get_controller_class()` |
| 103 | `API.get_controller(player_id)` |
| 108 | `API.get_controller_identity(player_id)` |
| 119 | `API.create_controller(player_id, opts)` |
| 127 | `API.spawn_controller(player_id, opts)` |
| 137 | `API.reload_controller(player_id, opts)` |
| 150 | `API.set_repeat_delays(player_id, first_repeat_delay, repeat_delay)` |
| 158 | `API.restore_repeat_delays(player_id)` |
| 166 | `API.activate_controller(player_id)` |
| 172 | `API.deactivate_controller(player_id)` |
| 178 | `API.destroy_controller(player_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/utils/utility`, `scripts/player-interface/input/d-pad`, `scripts/player-interface/input/input-controller`, `scripts/player-interface/input/buttons`

Net event subscriptions: `player_join`, `player_disconnect`, `virtual_input`, `tick`

Net API references: `on`

> Static source scan: 192 lines, SHA-256 prefix `0c5a9d5656c38f53`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
