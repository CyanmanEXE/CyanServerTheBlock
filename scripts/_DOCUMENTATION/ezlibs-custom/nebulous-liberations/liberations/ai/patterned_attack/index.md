# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/ai/patterned_attack.lua`

[🏠 Documentation home](../../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../../ezlibs-custom/nebulous-liberations/liberations/ai/patterned_attack.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 18 | `positive(value, fallback)` |
| 25 | `Attack.make_shape(stage)` |
| 52 | `expanded_stages(profile)` |
| 72 | `has_terrain(instance,x,y,z)` |
| 77 | `set_stage(enemy, stage, direction, pos)` |
| 83 | `hits_target(enemy, target, stage, direction, x,y)` |
| 90 | `Attack.choose_plan(enemy, profile, stages)` |
| 131 | `effect_name(enemy,stage)` |
| 134 | `effect_spawn(enemy,stage,direction,x,y)` |
| 146 | `stage_cells(enemy)` |
| 157 | `animate_enemy(enemy, state, direction)` |
| 164 | `Attack.take_turn(enemy)` |
| 210 | `track_effect(id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_helpers`, `scripts/ezlibs-custom/nebulous-liberations/liberations/guard_interception`, `scripts/ezlibs-custom/nebulous-liberations/liberations/ai/attack_runtime`, `scripts/libs/direction`

No literal Net event subscriptions detected.

Net API references: `animate_bot`, `get_tile`, `set_bot_direction`

> Static source scan: 304 lines, SHA-256 prefix `04f83b0a9a06cade`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
