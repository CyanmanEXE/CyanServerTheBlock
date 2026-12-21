# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_templates.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/liberations/enemy_templates.lua)

## Bot creation

`EnemyTemplates.create` returns the configured enemy when creation succeeds,
or nil for an unavailable template or a failed Net.create_bot call.
Engine creation errors and missing IDs are recorded in the spawning logger
with the tile location and template name. Callers must not configure or
register an enemy whose creation returned nil.

## Source-declared functions

| Line | Signature |
|---:|---|
| 23 | `EnemyTemplates.has(name)` |
| 27 | `EnemyTemplates.register(name, template)` |
| 34 | `EnemyTemplates.create(instance, position, direction, template_name, spawn_options)` |
| 236 | `sign(a)` |
| 247 | `EnemyTemplates.ai.simple_charge(self, plan)` |
| 259 | `attempt_axis(xstep, ystep, diff)` |
| 352 | `EnemyTemplates.command_attack(enemy, plan)` |
| 359 | `EnemyTemplates.command_attack_kind(enemy)` |
| 373 | `EnemyTemplates.ai.ranged(self)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_actor`, `scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_selection`, `scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_helpers`, `scripts/ezlibs-custom/nebulous-liberations/liberations/guard_interception`, `scripts/ezlibs-custom/nebulous-liberations/liberations/ai/attack_runtime`, `scripts/ezlibs-custom/nebulous-liberations/liberations/preloader`, `scripts/ezlibs-custom/nebulous-liberations/liberations/constants`, `scripts/libs/direction`, `scripts/ezlibs-custom/nebulous-liberations/liberations/logger`, `scripts/ezlibs-custom/nebulous-liberations/liberations/enemies/template_missing_viruses`, `scripts/ezlibs-custom/nebulous-liberations/liberations/enemies/template_roll`, `scripts/ezlibs-custom/nebulous-liberations/liberations/enemies/roll_ow`, `scripts/ezlibs-custom/nebulous-liberations/liberations/enemies/template_debuglib_catalog`, `scripts/ezlibs-custom/nebulous-liberations/liberations/ai/patterned_attack`, `scripts/ezlibs-custom/nebulous-liberations/liberations/enemies/template_bigbrute`, `scripts/ezlibs-custom/nebulous-liberations/liberations/enemies/template_blizzardman`, `scripts/ezlibs-custom/nebulous-liberations/liberations/enemies/template_shademan`, `scripts/ezlibs-custom/nebulous-liberations/liberations/enemies/mettaur`, `scripts/ezlibs-custom/nebulous-liberations/liberations/enemies/template_prog`, `scripts/ezlibs-custom/nebulous-liberations/liberations/enemies/template_bladia`, `scripts/ezlibs-custom/nebulous-liberations/liberations/enemies/shademan_ow`, `scripts/ezlibs-custom/nebulous-liberations/liberations/enemies/bladia_ow`, `scripts/ezlibs-custom/nebulous-liberations/liberations/enemies/template_directional_attacks`

No literal Net event subscriptions detected.

Net API references: `create_bot`, `set_bot_minimap_color`, `shake_player_camera`

> Static source scan: 436 lines, SHA-256 prefix `315ef3cfdbb9951a`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
