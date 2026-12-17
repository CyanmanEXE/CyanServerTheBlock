# 📄 `scripts/ezlibs-custom/nebulous-liberations/player.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../ezlibs-custom/nebulous-liberations/player.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 10 | `player_is_live(self)` |
| 17 | `cancelled_textbox()` |
| 21 | `create_textbox_promise(self)` |
| 43 | `debug_print_battle_data(value, prefix, depth)` |
| 71 | `stats_indicate_panic(stats)` |
| 80 | `Player:new(player_id)` |
| 105 | `Player:message(message, texture_path, animation_path)` |
| 111 | `Player:message_with_mug(message)` |
| 118 | `Player:say(message, texture_path, animation_path)` |
| 123 | `Player:say_with_mug(message)` |
| 127 | `Player:question(question, texture_path, animation_path)` |
| 133 | `Player:question_with_mug(question)` |
| 137 | `Player:quiz(a, b, c, texture_path, animation_path)` |
| 146 | `Player:quiz_with_mug(a, b, c)` |
| 152 | `Player:select_mission_option(options, title)` |
| 157 | `Player:is_battling()` |
| 164 | `create_default_results(cancelled)` |
| 175 | `Player:initiate_encounter(asset_path, data)` |
| 235 | `Player:handle_textbox_response(response)` |
| 255 | `Player:handle_battle_results(stats)` |
| 302 | `Player:handle_battle_exit(stats)` |
| 334 | `Player:handle_disconnect()` |
| 371 | `resolve_loaded_return_area(reference)` |
| 385 | `valid_return_coordinate(value)` |
| 390 | `resolve_liberation_return(player_id, activity, current_area)` |
| 444 | `Player:boot_to_lobby(isVictory, mapName)` |
| 541 | `Player:heal_after_return()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/helpers`, `scripts/logger/logger`, `scripts/net-games/menuAPI/option_menu`, `scripts/ezlibs-scripts/ezencounters/scale_registry`

No literal Net event subscriptions detected.

Net API references: `get_area_custom_property`, `get_area_name`, `get_object_by_id`, `get_object_by_name`, `get_player_area`, `get_player_mugshot`, `get_player_position`, `get_spawn_position`, `initiate_encounter`, `is_player`, `list_areas`, `list_objects`, `message_player`, `provide_asset_for_player`, `question_player`, `quiz_player`, `transfer_player`

> Static source scan: 548 lines, SHA-256 prefix `8a3c0377af83d500`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
