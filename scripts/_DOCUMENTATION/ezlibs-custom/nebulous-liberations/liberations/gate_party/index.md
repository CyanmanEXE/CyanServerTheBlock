# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/gate_party.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/liberations/gate_party.lua)

## Recruitment capacity

Gate and Golden Prog scopes use `Constants.TeamLimits.Total` (nine) for new parties. The mission leader chooses the mode at launch; ordinary cooperative admission is capped at eight.

## Gate and NPC policy

`configure` distinguishes Liberation Gate objects from NPC objects by
their type or class. A gate-linked rectangle permits direct actor
recruitment; an NPC-linked rectangle is registered with `actor=false`.
For an NPC configured with whole-area recruitment, `block_actor=true`
takes precedence over actor-enabled map/gate defaults. Both retain
their tile prompt and dedicated NPC/mission interaction routes.

## Source-declared functions

| Line | Signature |
|---:|---|
| 7 | `truthy(v)` |
| 14 | `G.configure(area, gate, mission_area_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-scripts/ezparty-interactions`, `scripts/ezlibs-scripts/ezcache`, `scripts/ezlibs-custom/nebulous-liberations/liberations/constants`

No literal Net event subscriptions detected.

Net API references: `get_object_by_id`

> Static source scan: 43 lines, SHA-256 prefix `e513175da0284aae`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
