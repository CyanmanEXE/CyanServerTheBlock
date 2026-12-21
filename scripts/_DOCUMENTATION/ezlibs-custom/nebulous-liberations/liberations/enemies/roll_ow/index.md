# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/enemies/roll_ow.lua`

[🏠 Documentation home](../../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../../ezlibs-custom/nebulous-liberations/liberations/enemies/roll_ow.lua)


## Source-declared functions

| Line | Signature |
|---:|---|
| 14 | `valid_target(enemy)` |
| 19 | `choose_heal_target(self)` |
| 34 | `safe_tile(self,x,y,z)` |
| 48 | `warp_near(self, dest)` |
| 63 | `face(self, position)` |
| 71 | `play_body(self, state, dir)` |
| 75 | `spawn_whip(self,target,dir)` |
| 86 | `heart_effect(self, target)` |
| 93 | `whip_attack(self, plan)` |
| 126 | `heal_ally(self)` |
| 143 | `EnemyTemplates.ai.roll_heart_whip_can_target(self,target)` |
| 152 | `EnemyTemplates.ai.roll_heart_whip(self, plan)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-custom/nebulous-liberations/liberations/ai/attack_runtime`, `scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_actor`, `scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_helpers`, `scripts/libs/direction`

No literal Net event subscriptions detected.

Net API references: `get_tile`

> Static source scan: 166 lines, SHA-256 prefix `f5ba6b22a4bf8e07`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
