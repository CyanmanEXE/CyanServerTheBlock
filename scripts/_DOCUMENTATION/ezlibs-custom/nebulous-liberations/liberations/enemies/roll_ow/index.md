# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/enemies/roll_ow.lua`

[🏠 Documentation home](../../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../../ezlibs-custom/nebulous-liberations/liberations/enemies/roll_ow.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 13 | `valid_target(enemy)` |
| 18 | `choose_heal_target(self)` |
| 33 | `safe_tile(self,x,y,z)` |
| 47 | `warp_near(self, dest)` |
| 62 | `face(self, position)` |
| 70 | `play_body(self, state, dir)` |
| 74 | `spawn_whip(self,target,dir)` |
| 85 | `heart_effect(self, target)` |
| 92 | `whip_attack(self)` |
| 125 | `heal_ally(self)` |
| 142 | `EnemyTemplates.ai.roll_heart_whip(self)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_helpers`, `scripts/ezlibs-custom/nebulous-liberations/liberations/ai/attack_runtime`, `scripts/libs/direction`

No literal Net event subscriptions detected.

Net API references: `animate_bot`, `get_bot_direction`, `get_tile`, `set_bot_direction`

> Static source scan: 156 lines, SHA-256 prefix `5088e2f9c77f133a`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
