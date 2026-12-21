# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/enemies/mettaur.lua`

[🏠 Documentation home](../../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../../ezlibs-custom/nebulous-liberations/liberations/enemies/mettaur.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 33 | `has_terrain_tile(instance, x, y, z)` |
| 44 | `aligned_shockwave_direction(x, y, target_x, target_y)` |
| 60 | `find_shockwave_firing_position(self)` |
| 101 | `sessions_at_shockwave_step(self, direction, sessions)` |
| 126 | `EnemyTemplates.ai.shockwave_line(self, plan)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_actor`, `scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_helpers`, `scripts/ezlibs-custom/nebulous-liberations/liberations/guard_interception`, `scripts/ezlibs-custom/nebulous-liberations/liberations/ai/attack_runtime`, `scripts/libs/direction`

No literal Net event subscriptions detected.

Net API references: `get_tile`

> Static source scan: 232 lines, SHA-256 prefix `4343d16b533470f7`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
