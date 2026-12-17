# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/ability_ownership.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/liberations/ability_ownership.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 38 | `Ownership.normalize(id)` |
| 43 | `Ownership.is_supported(id)` |
| 48 | `memory_record(player_id)` |
| 59 | `count(player_id, id)` |
| 63 | `inventory_ids(player_id)` |
| 76 | `Ownership.get_equipped(player_id)` |
| 90 | `Ownership.sync(player_id)` |
| 109 | `Ownership.is_unlocked(player_id, ability_id)` |
| 123 | `Ownership.unlock(player_id, ability_id)` |
| 135 | `restore_inventory(player_id, previous)` |
| 154 | `Ownership.equip(player_id, ability_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/helpers`, `scripts/logger/logger`, `.../ability_ownership`

No literal Net event subscriptions detected.

No direct Net API references detected.

> Static source scan: 205 lines, SHA-256 prefix `2e1f321fa2d48b92`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
