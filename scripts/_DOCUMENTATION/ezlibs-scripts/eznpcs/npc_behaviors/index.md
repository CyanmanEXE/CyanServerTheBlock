# 📄 `scripts/ezlibs-scripts/eznpcs/npc_behaviors.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../ezlibs-scripts/eznpcs/npc_behaviors.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 26 | `key(area_id, behavior_object_id, bot_id)` |
| 30 | `npc_behaviors.register(name, implementation)` |
| 40 | `attach_one(area_id, behavior_object, bot_id, context)` |
| 76 | `attach_for_target(area_id, target_object_id, bot_id, context)` |
| 97 | `attach(args)` |
| 125 | `npc_behaviors.attach_all()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/logger/logger`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/ezcache`, `scripts/ezlibs-scripts/object_registry`, `scripts/ezlibs-scripts/eznpcs/eznpcs`, `scripts/ezlibs-scripts/eznpcs/ezpushback`, `scripts/ezlibs-scripts/utils/eztiledutils`

No literal Net event subscriptions detected.

No direct Net API references detected.

> Static source scan: 202 lines, SHA-256 prefix `e39be4aa5da1a494`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
