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
| 81 | `invite_in_scope(invite, area, recipient, region_id)` |
| 89 | `available(pid, area, check_widget)` |
| 94 | `party_available(party, area)` |
| 103 | `joinable(party, area, region_id)` |
| 110 | `I.list_joinable(player_id, region_id)` |
| 121 | `emote(viewer, actor, value)` |
| 126 | `cheer(pid, actor)` |
| 131 | `valid(ctx)` |
| 136 | `message(ctx, msg)` |
| 145 | `quiz(ctx, a, b, c)` |
| 155 | `confirm(ctx, msg)` |
| 164 | `run(pid, opts, action)` |
| 179 | `accept(ctx, invite)` |
| 193 | `join(ctx, party_id)` |
| 203 | `I.list_visible(player_id, region_id, filter)` |
| 207 | `add(p,invite)` |
| 227 | `browse(ctx)` |
| 228 | `candidates()` |
| 229 | `current(id)` |
| 235 | `options.valid()` |
| 237 | `options.get_actions()` |
| 241 | `options.options_for(id)` |
| 254 | `options.apply(id,choice)` |
| 287 | `I.browse(player_id,opts)` |
| 288 | `I.prompt(player_id,opts)` |
| 290 | `nearby_players(pid, actor)` |
| 298 | `I.handle_actor_interaction(pid, actor, button)` |
| 347 | `I.handle_tile_interaction(pid, x, y, z, button)` |
| 354 | `I.register_board(area, object)` |
| 360 | `I.handle_object_interaction(pid, object_id, button)` |
| 377 | `I.register_trigger(area, object)` |
| 387 | `I.register_party_area(area, object)` |
| 421 | `I.unregister_party_area(area, region_id)` |
| 433 | `I.handle_player_transfer(pid)` |
| 434 | `I.handle_player_disconnect(pid)` |
| 435 | `I.on_tick(dt)` |
| 448 | `I.register(npcs)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-scripts/ezparty`, `scripts/ezlibs-scripts/ezlobby`, `scripts/libs/emotes`, `scripts/ezlibs-scripts/ezparty-menu`, `scripts/ezlibs-scripts/eztriggers/eztriggers`, `scripts/ezlibs-scripts/object_registry`

No literal Net event subscriptions detected.

No direct Net API references detected.

> Static source scan: 465 lines, SHA-256 prefix `817186942747e18b`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
