# 📄 `scripts/ezlibs-custom/nebulous-liberations/utils/parties.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/utils/parties.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 11 | `internal_find(player_id)` |
| 26 | `Parties.find(player_id)` |
| 36 | `Parties.is_in_same_party(player_a, player_b)` |
| 54 | `Parties.on_tick(elapsed)` |
| 82 | `Parties.request(requester, recruit)` |
| 91 | `internal_find_request(requester, recruit)` |
| 100 | `Parties.has_request(recruit, requester)` |
| 104 | `Parties.accept(recruit, requester)` |
| 131 | `Parties.leave(player_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/libs/emotes`

No literal Net event subscriptions detected.

Net API references: `exclusive_player_emote`

> Static source scan: 148 lines, SHA-256 prefix `63a330050002d400`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
