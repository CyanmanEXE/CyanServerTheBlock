# 📄 `scripts/ezlibs-scripts/ezexplosions.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../ezlibs-scripts/ezexplosions.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 21 | `async(fn)` |
| 26 | `await(value)` |
| 34 | `update_tracked_position(exploding_effect)` |
| 73 | `finish_effect(self, reason)` |
| 88 | `remove_explosion_bot(self, bot_id, reason)` |
| 111 | `remove_all_active_bots(self, reason)` |
| 121 | `explode(self, explosion_bot_id)` |
| 193 | `spawn(self)` |
| 242 | `ExplodingEffect:new(actor_id, opt_area_id, max_explosions, on_complete)` |
| 268 | `ExplodingEffect:remove()` |
| 286 | `ezexplosions.explode(actor_id, area_id, max_explosions, on_complete)` |
| 293 | `ezexplosions.explode_and_wait(actor_id, area_id, max_explosions, timeout_seconds)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-scripts/ezbus`, `scripts/logger/logger`

No literal Net event subscriptions detected.

Net API references: `animate_bot`, `create_bot`, `get_bot_area`, `get_bot_position`, `get_object_by_id`, `get_player_area`, `get_player_position`, `is_bot`, `is_player`, `play_sound`, `remove_bot`, `transfer_bot`

> Static source scan: 329 lines, SHA-256 prefix `6cb7f15a7e3defda`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
