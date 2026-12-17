# 📄 `scripts/ezlibs-scripts/ezcutscenes/ezcutscenes.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../ezlibs-scripts/ezcutscenes/ezcutscenes.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 50 | `get_props(object)` |
| 54 | `resolve_object_cached(area_id, object_id)` |
| 66 | `choose_next_step_ref(step_props, step_type_name, result)` |
| 89 | `run_step_chain(context, first_step_ref)` |
| 133 | `run_cutscene(player_id, area_id, cutscene_object, trigger_context)` |
| 151 | `resolve_object(id)` |
| 206 | `ezcutscenes.start(player_id, area_id, cutscene_ref, trigger_context)` |
| 241 | `ezcutscenes.cancel(player_id)` |
| 246 | `ezcutscenes.is_active(player_id)` |
| 250 | `ezcutscenes.get_cutscene(area_id, name)` |
| 331 | `ezcutscenes.handle_player_disconnect(player_id)` |
| 339 | `ezcutscenes.handle_player_transfer(player_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/player-interface/main`, `scripts/logger/logger`, `scripts/ezlibs-scripts/object_registry`, `scripts/ezlibs-scripts/ezcache`, `scripts/ezlibs-scripts/eznpcs/eznpcs`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/eztriggers/eztriggers`, `scripts/ezlibs-scripts/utils/eztiledutils`, `scripts/ezlibs-scripts/ezcutscenes/step_types`

Net event subscriptions: `player_disconnect`

Net API references: `get_object_by_id`, `is_player`, `lock_player_input`, `on`

> Static source scan: 350 lines, SHA-256 prefix `a2e5ac0c38d0579e`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
