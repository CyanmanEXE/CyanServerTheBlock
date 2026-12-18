# 📄 `scripts/ezlibs-custom/nebulous-liberations/player.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../ezlibs-custom/nebulous-liberations/player.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 11 | `player_is_live(self)` |
| 18 | `cancelled_textbox()` |
| 22 | `create_textbox_promise(self)` |
| 44 | `debug_print_battle_data(value, prefix, depth)` |
| 72 | `stats_indicate_panic(stats)` |
| 81 | `Player:new(player_id)` |
| 106 | `Player:message(message, texture_path, animation_path)` |
| 112 | `Player:message_with_mug(message)` |
| 119 | `Player:say(message, texture_path, animation_path)` |
| 124 | `Player:say_with_mug(message)` |
| 128 | `Player:question(question, texture_path, animation_path)` |
| 134 | `Player:question_with_mug(question)` |
| 138 | `Player:quiz(a, b, c, texture_path, animation_path)` |
| 147 | `Player:quiz_with_mug(a, b, c)` |
| 153 | `Player:select_mission_option(options, title)` |
| 158 | `Player:is_battling()` |
| 165 | `create_default_results(cancelled)` |
| 176 | `Player:initiate_encounter(asset_path, data)` |
| 238 | `Player:handle_textbox_response(response)` |
| 258 | `Player:handle_battle_results(stats)` |
| 305 | `Player:handle_battle_exit(stats)` |
| 337 | `Player:handle_disconnect()` |
| 374 | `resolve_loaded_return_area(reference)` |
| 388 | `valid_return_coordinate(value)` |
| 393 | `resolve_liberation_return(player_id, activity, current_area)` |
| 447 | `Player:boot_to_lobby(isVictory, mapName)` |
| 544 | `Player:heal_after_return()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/helpers`, `scripts/logger/logger`, `scripts/net-games/menuAPI/option_menu`, `scripts/ezlibs-scripts/ezencounters/scale_registry`

No literal Net event subscriptions detected.

Net API references: `get_area_custom_property`, `get_area_name`, `get_object_by_id`, `get_object_by_name`, `get_player_area`, `get_player_mugshot`, `get_player_position`, `get_spawn_position`, `initiate_encounter`, `is_player`, `list_areas`, `list_objects`, `message_player`, `provide_asset_for_player`, `question_player`, `quiz_player`, `transfer_player`

> Static source scan: 548 lines, SHA-256 prefix `8a3c0377af83d500`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
