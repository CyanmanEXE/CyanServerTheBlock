# 📄 `scripts/ezlibs-custom/nebulous-liberations/player.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../ezlibs-custom/nebulous-liberations/player.lua)

## Battle dispatch

`Player:initiate_encounter(asset_path, data, prepare_data)` returns the
existing battle-result promise. The optional synchronous Lua callback
`prepare_data(enriched_data)` can return the final encounter table after
ScaleRegistry enrichment and before dispatch through ActivityAPI lobby.
Liberation PlayerSession uses this callback to attach the individual
reward; the callback itself is not transmitted to the client. If the
callback throws or returns a non-table non-nil value, dispatch is
cancelled with a missing result. Callers without a callback are unchanged.

The shared logger and `[EZFX][SERVER][DISPATCH_PAYLOAD]` show the final
top-level effect names and preparation time (whole wall-clock seconds).
A dispatch success only indicates the native API accepted the request;
it is not a client load or effect-application acknowledgement.

## Encounter asset delivery

`Player:initiate_encounter` delegates the selected ZIP provision to
[EzLobby](../../../ezlibs-scripts/ezlobby/index.md) using the encounter
hint. It does not issue a duplicate per-player request. On failure the
battle resolver is cleared and settled as a missing/cancelled result.
The activity session and final effect payload remain unchanged.

## Mission action menus

`Player:select_mission_option` uses `OptionMenu.select` backed by MenuAPI. Vertical navigation clears competing direction edges, and changed glyphs are replaced on a redraw. Native question/quiz/message calls stay native and use the existing single pending textbox resolver.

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
| 176 | `Player:initiate_encounter(asset_path, data, prepare_data)` |
| 253 | `Player:handle_textbox_response(response)` |
| 273 | `Player:handle_battle_results(stats)` |
| 320 | `Player:handle_battle_exit(stats)` |
| 352 | `Player:handle_disconnect()` |
| 389 | `resolve_loaded_return_area(reference)` |
| 403 | `valid_return_coordinate(value)` |
| 408 | `resolve_liberation_return(player_id, activity, current_area)` |
| 462 | `Player:boot_to_lobby(isVictory, mapName)` |
| 559 | `Player:heal_after_return()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/activityAPI/lobby`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/helpers`, `scripts/logger/logger`, `scripts/net-games/menuAPI/option_menu`, `scripts/ezlibs-scripts/ezencounters/scale_registry`

No literal Net event subscriptions detected.

Net API references: `get_area_custom_property`, `get_area_name`, `get_object_by_id`, `get_object_by_name`, `get_player_area`, `get_player_mugshot`, `get_player_position`, `get_spawn_position`, `is_player`, `list_areas`, `list_objects`, `message_player`, `question_player`, `quiz_player`, `transfer_player`

> Static source scan: 566 lines, SHA-256 prefix `6d04c8964d589154`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
