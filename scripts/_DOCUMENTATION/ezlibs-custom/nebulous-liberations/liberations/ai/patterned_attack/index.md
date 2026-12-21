# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/ai/patterned_attack.lua`

[🏠 Documentation home](../../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../../ezlibs-custom/nebulous-liberations/liberations/ai/patterned_attack.lua)


## Source-declared functions

| Line | Signature |
|---:|---|
| 19 | `positive(value, fallback)` |
| 26 | `Attack.make_shape(stage)` |
| 53 | `expanded_stages(profile)` |
| 73 | `has_terrain(instance,x,y,z)` |
| 78 | `set_stage(enemy, stage, direction, pos)` |
| 84 | `hits_target(enemy, target, stage, direction, x,y)` |
| 91 | `Attack.choose_plan(enemy, profile, stages)` |
| 132 | `effect_name(enemy,stage)` |
| 135 | `effect_spawn(enemy,stage,direction,x,y)` |
| 147 | `stage_cells(enemy)` |
| 158 | `animate_enemy(enemy, state, direction)` |
| 165 | `Attack.take_turn(enemy, plan)` |
| 204 | `track_effect(id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-custom/nebulous-liberations/liberations/ai/attack_runtime`, `scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_actor`, `scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_helpers`, `scripts/ezlibs-custom/nebulous-liberations/liberations/guard_interception`, `scripts/libs/direction`

No literal Net event subscriptions detected.

Net API references: `get_tile`

> Static source scan: 299 lines, SHA-256 prefix `ef1fe365c9ce9ded`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
