# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/guard_effect.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/liberations/guard_effect.lua)

## Guard barrier lifecycle

`GuardEffect.start(instance, player_id, position, seconds)` creates one shared, non-solid Active barrier bot at the Guard user's position, with a symmetric 1/32-tile depth offset behind the player. The duration covers approach, impact hold, recoil and return. `follow(entry, frames)` mirrors the player's position keyframes (same durations and easing). `ensure(instance, player, seconds)` handles direct guarded damage without a prepared attack. Repeated prepared hits reuse the active bot, then play Disappear once after the final hold. `remove_player` and `destroy` remove the effect immediately. Missing visual assets or failed animation requests never disable Guard protection.

The instance owns these effects through `instance.guard_effects`; delayed callbacks check entry identity so they cannot remove a replacement bot.

## Source-declared functions

| Line | Signature |
|---:|---|
| 11 | `finite(value)` |
| 16 | `GuardEffect.player_position(player)` |
| 24 | `world_position(position)` |
| 28 | `current(entry)` |
| 33 | `remove(entry)` |
| 39 | `hold(entry, seconds)` |
| 54 | `GuardEffect.start(instance, player_id, position, seconds)` |
| 96 | `GuardEffect.follow(entry, frames)` |
| 120 | `GuardEffect.ensure(instance,player,seconds)` |
| 126 | `GuardEffect.remove_player(instance,player_id)` |
| 131 | `GuardEffect.destroy(instance)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-custom/nebulous-liberations/liberations/preloader`, `scripts/logger/logger`

No literal Net event subscriptions detected.

Net API references: `animate_bot`, `animate_bot_properties`, `create_bot`, `get_player_area`, `get_player_position`, `is_player`, `remove_bot`

> Static source scan: 136 lines, SHA-256 prefix `19a91467a039ad03`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
