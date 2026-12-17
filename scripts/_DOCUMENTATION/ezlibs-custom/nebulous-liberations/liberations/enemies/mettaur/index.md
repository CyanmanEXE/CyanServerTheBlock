# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/enemies/mettaur.lua`

[🏠 Documentation home](../../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../../ezlibs-custom/nebulous-liberations/liberations/enemies/mettaur.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 32 | `has_terrain_tile(instance, x, y, z)` |
| 43 | `aligned_shockwave_direction(x, y, target_x, target_y)` |
| 59 | `find_shockwave_firing_position(self)` |
| 100 | `sessions_at_shockwave_step(self, direction, sessions)` |
| 125 | `EnemyTemplates.ai.shockwave_line(self)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_helpers`, `scripts/ezlibs-custom/nebulous-liberations/liberations/guard_interception`, `scripts/ezlibs-custom/nebulous-liberations/liberations/ai/attack_runtime`, `scripts/libs/direction`

No literal Net event subscriptions detected.

Net API references: `get_tile`, `set_bot_direction`

> Static source scan: 229 lines, SHA-256 prefix `3c982ef55484cc0e`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
