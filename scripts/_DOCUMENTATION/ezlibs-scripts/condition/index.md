# 📄 `scripts/ezlibs-scripts/condition.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../ezlibs-scripts/condition.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 6 | `condition.date_before(date_string)` |
| 10 | `condition.date_after(date_string)` |
| 14 | `condition.item(player_id, item_name, amount, consume)` |
| 23 | `condition.money(player_id, amount, consume)` |
| 32 | `condition.fragments(player_id, amount, consume)` |
| 41 | `condition.tokens(player_id, amount, consume)` |
| 50 | `condition.quest_flag(player_id, quest_name, flag_name, expected, op)` |
| 73 | `condition.evaluate(player_id, cond)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/ezquests`, `scripts/ezlibs-scripts/helpers`

No literal Net event subscriptions detected.

No direct Net API references detected.

> Static source scan: 93 lines, SHA-256 prefix `8f622dfa086310e1`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
