# 📄 `scripts/ezlibs-scripts/ezparty-interactions.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../ezlibs-scripts/ezparty-interactions.lua)

## Menu-only NPC regions

`register_party_area(area, object, {actor=false})` marks a region as
menu-only. Either participant standing inside the region on its floor
vetoes direct actor recruitment, including overlapping actor-enabled
regions and map-wide flags. Tile/NPC/board menus remain independent.
The validation runs again after any awaited direct prompt. Existing
invitation reminders are suppressed there, but the invitations themselves
are retained. `enable_area(area,{block_actor=true})` opts out of direct
actor invitations throughout an area until `disable_area(area)`.

## Source-declared functions

| Line | Signature |
|---:|---|
| 10 | `net(name, ...)` |
| 16 | `area_of(pid)` |
| 19 | `name(pid)` |
| 20 | `bool(v, default)` |
| 24 | `prop(area)` |
| 25 | `config(area)` |
| 32 | `I.enable_area(area, opts)` |
| 39 | `I.disable_area(area)` |
| 40 | `I.is_party_area(area)` |
| 45 | `region_contains(area, region_id, pid)` |
| 55 | `I.is_player_in_party_region(pid, region_id)` |
| 60 | `I.get_player_party_regions(pid)` |
| 70 | `I.is_player_in_party_area(pid)` |
| 77 | `actor_recruitment_blocked(area, pid)` |
| 85 | `direct_recruitment_blocked(area, a, b)` |
| 89 | `shared_region(area, a, b)` |
| 97 | `scope(area, region_id, opts)` |
| 102 | `matches(p,s)` |
| 105 | `invite_in_scope(invite, area, recipient, region_id)` |
| 113 | `available(pid, area, check_widget, activity)` |
| 116 | `can_enter(pid,area,s)` |
| 121 | `party_available(party, area)` |
| 130 | `joinable(party, area, region_id)` |
| 137 | `I.list_joinable(player_id, region_id, opts)` |
| 149 | `emote(viewer, actor, value)` |
| 154 | `cheer(pid, actor)` |
| 159 | `valid(ctx)` |
| 166 | `message(ctx, msg)` |
| 175 | `quiz(ctx, a, b, c)` |
| 185 | `confirm(ctx, msg)` |
| 194 | `run(pid, opts, action)` |
| 211 | `accept(ctx, invite)` |
| 225 | `join(ctx, party_id)` |
| 235 | `I.list_visible(player_id, region_id, filter, opts)` |
| 241 | `add(p,invite)` |
| 263 | `browse(ctx)` |
| 264 | `candidates()` |
| 265 | `current(id)` |
| 331 | `I.browse(player_id,opts)` |
| 332 | `I.prompt(player_id,opts)` |
| 334 | `nearby_players(pid, actor)` |
| 342 | `I.handle_actor_interaction(pid, actor, button)` |
| 390 | `I.handle_tile_interaction(pid, x, y, z, button)` |
| 397 | `I.register_board(area, object)` |
| 403 | `I.handle_object_interaction(pid, object_id, button)` |
| 420 | `I.register_trigger(area, object)` |
| 430 | `I.register_party_area(area, object, opts)` |
| 471 | `I.unregister_party_area(area, region_id)` |
| 483 | `I.handle_player_transfer(pid)` |
| 484 | `I.handle_player_disconnect(pid)` |
| 485 | `I.on_tick(dt)` |
| 499 | `I.register(npcs)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/activityAPI/party`, `scripts/activityAPI/lobby`, `scripts/libs/emotes`, `scripts/ezlibs-scripts/ezparty-menu`, `scripts/ezlibs-scripts/eztriggers/eztriggers`, `scripts/ezlibs-scripts/object_registry`

No literal Net event subscriptions detected.

No direct Net API references detected.

> Static source scan: 516 lines, SHA-256 prefix `b413ecc0e83f552b`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
