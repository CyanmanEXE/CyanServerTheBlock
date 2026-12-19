# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/gate_party.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/liberations/gate_party.lua)

## Recruitment capacity

Gate and Golden Prog scopes use `Constants.TeamLimits.Total` (nine) for new parties. The mission leader chooses the mode at launch; ordinary cooperative admission is capped at eight.

## Source-declared functions

| Line | Signature |
|---:|---|
| 7 | `truthy(v)` |
| 14 | `G.configure(area, gate, mission_area_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-scripts/ezparty-interactions`, `scripts/ezlibs-scripts/ezcache`, `scripts/ezlibs-custom/nebulous-liberations/liberations/constants`

No literal Net event subscriptions detected.

Net API references: `get_object_by_id`

> Static source scan: 42 lines, SHA-256 prefix `2213bd508d1c31a1`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
