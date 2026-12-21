# 📄 `scripts/ezlibs-scripts/ezparty-interactions.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../ezlibs-scripts/ezparty-interactions.lua)

## Party list ownership

`I.list_visible(player_id, region_id, filter, opts)` marks each scoped candidate with `is_own` and orders the viewer's eligible party first. The existing activity, mission, region, visibility and invite checks still apply. The browser consumes this metadata rather than inferring membership from the cursor.

## Source-declared functions

| Line | Signature |
|---:|---|
| 10 | `net(name, ...)` |
| 16 | `area_of(pid)` |
| 19 | `name(pid)` |
| 20 | `bool(v, default)` |
| 24 | `prop(area)` |
| 25 | `config(area)` |
| 31 | `I.enable_area(area, opts)` |
| 37 | `I.disable_area(area)` |
| 38 | `I.is_party_area(area)` |
| 43 | `region_contains(area, region_id, pid)` |
| 53 | `I.is_player_in_party_region(pid, region_id)` |
| 58 | `I.get_player_party_regions(pid)` |
| 68 | `I.is_player_in_party_area(pid)` |
| 73 | `shared_region(area, a, b)` |
| 81 | `scope(area, region_id, opts)` |
| 86 | `matches(p,s)` |
| 89 | `invite_in_scope(invite, area, recipient, region_id)` |
| 97 | `available(pid, area, check_widget, activity)` |
| 100 | `can_enter(pid,area,s)` |
| 105 | `party_available(party, area)` |
| 114 | `joinable(party, area, region_id)` |
| 121 | `I.list_joinable(player_id, region_id, opts)` |
| 133 | `emote(viewer, actor, value)` |
| 138 | `cheer(pid, actor)` |
| 143 | `valid(ctx)` |
| 148 | `message(ctx, msg)` |
| 157 | `quiz(ctx, a, b, c)` |
| 167 | `confirm(ctx, msg)` |
| 176 | `run(pid, opts, action)` |
| 193 | `accept(ctx, invite)` |
| 207 | `join(ctx, party_id)` |
| 217 | `I.list_visible(player_id, region_id, filter, opts)` |
| 223 | `add(p,invite)` |
| 245 | `browse(ctx)` |
| 246 | `candidates()` |
| 247 | `current(id)` |
| 253 | `options.valid()` |
| 255 | `options.get_actions()` |
| 262 | `options.options_for(id)` |
| 276 | `options.apply(id,choice)` |
| 313 | `I.browse(player_id,opts)` |
| 314 | `I.prompt(player_id,opts)` |
| 316 | `nearby_players(pid, actor)` |
| 324 | `I.handle_actor_interaction(pid, actor, button)` |
| 371 | `I.handle_tile_interaction(pid, x, y, z, button)` |
| 378 | `I.register_board(area, object)` |
| 384 | `I.handle_object_interaction(pid, object_id, button)` |
| 401 | `I.register_trigger(area, object)` |
| 411 | `I.register_party_area(area, object, opts)` |
| 446 | `I.unregister_party_area(area, region_id)` |
| 458 | `I.handle_player_transfer(pid)` |
| 459 | `I.handle_player_disconnect(pid)` |
| 460 | `I.on_tick(dt)` |
| 473 | `I.register(npcs)` |
| 486 | `action(npc, pid, dialogue)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/activityAPI/party`, `scripts/activityAPI/lobby`, `scripts/libs/emotes`, `scripts/ezlibs-scripts/ezparty-menu`, `scripts/ezlibs-scripts/eztriggers/eztriggers`, `scripts/ezlibs-scripts/object_registry`

No literal Net event subscriptions detected.

No direct Net API references detected.

> Static source scan: 490 lines, SHA-256 prefix `0d275532a7c72816`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
