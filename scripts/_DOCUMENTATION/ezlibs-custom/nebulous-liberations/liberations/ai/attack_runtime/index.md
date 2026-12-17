# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/ai/attack_runtime.lua`

[🏠 Documentation home](../../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../../ezlibs-custom/nebulous-liberations/liberations/ai/attack_runtime.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 15 | `effect_coords(x,y,z,lift)` |
| 21 | `label(enemy)` |
| 25 | `Runtime.ensure_effect(enemy, texture_path, animation_path, source)` |
| 35 | `animate_effect(id, state)` |
| 49 | `Runtime.spawn_effect(enemy, args)` |
| 113 | `Runtime.spawn_named(enemy, name, state, direction, x, y, z)` |
| 123 | `Runtime.move_effect(enemy, id, x, y, z, animation, seconds)` |
| 173 | `Runtime.remove_effect(id)` |
| 180 | `Runtime.animate_falling_effect(id, destination_z, duration)` |
| 187 | `Runtime.begin_telegraph(selection)` |
| 188 | `Runtime.end_telegraph(selection)` |
| 189 | `Runtime.prepare(enemy, sessions, duration)` |
| 192 | `Runtime.impact(enemy, records, damage)` |
| 197 | `Runtime.finish_empty(enemy)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-custom/nebulous-liberations/liberations/preloader`, `scripts/ezlibs-custom/nebulous-liberations/liberations/guard_interception`, `scripts/ezlibs-custom/nebulous-liberations/liberations/ai/attack_assets`

No literal Net event subscriptions detected.

Net API references: `animate_bot`, `animate_bot_properties`, `create_bot`, `get_bot_area`, `move_bot`, `remove_bot`

> Static source scan: 200 lines, SHA-256 prefix `a6119e3e1a505387`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
