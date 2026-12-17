# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/ability_shop.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/liberations/ability_shop.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 35 | `is_true(value)` |
| 40 | `Shop.ensure_items()` |
| 49 | `Shop.is_owned(player_id, ability_id)` |
| 60 | `Shop.grant(player_id, ability_id)` |
| 76 | `Shop.read_offerings(properties)` |
| 104 | `menu_rows(player_id, offerings)` |
| 132 | `player_still_here(player_id, initial_area)` |
| 137 | `Shop.open(npc, player_id)` |
| 143 | `finish()` |
| 172 | `show_menu()` |
| 190 | `on_select(row)` |
| 243 | `on_move()` |
| 295 | `Shop.register(eznpcs)` |
| 298 | `action(npc, player_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/net-games/menuAPI/main`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-custom/nebulous-liberations/liberations/ability_ownership`, `scripts/logger/logger`, `scripts/net-games/bn-textbox`

No literal Net event subscriptions detected.

Net API references: `get_player_area`, `is_player`

> Static source scan: 306 lines, SHA-256 prefix `fa278d3b9ed37bc4`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
