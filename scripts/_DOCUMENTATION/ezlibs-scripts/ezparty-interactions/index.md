# 📄 `scripts/ezlibs-scripts/ezparty-interactions.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../ezlibs-scripts/ezparty-interactions.lua)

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
| 222 | `add(p,invite)` |
| 241 | `browse(ctx)` |
| 242 | `candidates()` |
| 243 | `current(id)` |
| 249 | `options.valid()` |
| 251 | `options.get_actions()` |
| 258 | `options.options_for(id)` |
| 272 | `options.apply(id,choice)` |
| 309 | `I.browse(player_id,opts)` |
| 310 | `I.prompt(player_id,opts)` |
| 312 | `nearby_players(pid, actor)` |
| 320 | `I.handle_actor_interaction(pid, actor, button)` |
| 367 | `I.handle_tile_interaction(pid, x, y, z, button)` |
| 374 | `I.register_board(area, object)` |
| 380 | `I.handle_object_interaction(pid, object_id, button)` |
| 397 | `I.register_trigger(area, object)` |
| 407 | `I.register_party_area(area, object, opts)` |
| 442 | `I.unregister_party_area(area, region_id)` |
| 454 | `I.handle_player_transfer(pid)` |
| 455 | `I.handle_player_disconnect(pid)` |
| 456 | `I.on_tick(dt)` |
| 469 | `I.register(npcs)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-scripts/ezparty`, `scripts/ezlibs-scripts/ezlobby`, `scripts/libs/emotes`, `scripts/ezlibs-scripts/ezparty-menu`, `scripts/ezlibs-scripts/eztriggers/eztriggers`, `scripts/ezlibs-scripts/object_registry`

No literal Net event subscriptions detected.

No direct Net API references detected.

> Static source scan: 494 lines, SHA-256 prefix `211cd24f6c921ed8`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
