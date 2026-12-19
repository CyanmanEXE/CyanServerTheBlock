# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/spawn_plan.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/liberations/spawn_plan.lua)

## API

`plan(instance, players, commander_id)` returns an ordered spawn array matching the player array, or `nil, reason`. For cooperative play omit the commander. In versus the commander uses the authored boss coordinates; only liberators consume normal Spawn Points. Unique tile coordinates, not marker count, determine capacity. Follow the named Spawn marker and Next Spawn links, then fill remaining slots from authored Spawn Points in ID order. Invalid, duplicate and reserved boss tiles are excluded. The caller rejects insufficient capacity before transferring anyone. See [Versus guide](../../VERSUS_LIBERATIONS.md).

## Source-declared functions

| Line | Signature |
|---:|---|
| 5 | `finite(n)` |
| 9 | `tile_key(p)` |
| 15 | `ordered_id(a,b)` |
| 22 | `S.plan(instance,players,commander_id)` |
| 39 | `add(p)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-custom/nebulous-liberations/liberations/constants`

No literal Net event subscriptions detected.

Net API references: `get_object_by_id`, `list_objects`

> Static source scan: 80 lines, SHA-256 prefix `a75ddeedb609be6b`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
