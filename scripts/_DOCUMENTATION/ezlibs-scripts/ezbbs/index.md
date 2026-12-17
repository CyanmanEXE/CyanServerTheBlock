# 📄 `scripts/ezlibs-scripts/ezbbs.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../ezlibs-scripts/ezbbs.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 31 | `shallow_copy(original)` |
| 37 | `contains_only_whitespace(text)` |
| 41 | `sanitize_title(text, limit)` |
| 45 | `bbs_compare_pinned(a, b)` |
| 55 | `bbs_compare_unpinned(a, b)` |
| 62 | `bbs_display_order_ids(board_data)` |
| 85 | `save_board(board_name)` |
| 108 | `push_post(board_name, area_id, post)` |
| 127 | `show_post(player_id, post_id)` |
| 140 | `create_post(player_id, state)` |
| 187 | `load_board(name, callback)` |
| 222 | `open_board_with_data(board_data, player_id, board_name, color, postable, area_id, board_id)` |
| 229 | `add_display_post(src)` |
| 257 | `load_board_and_open(name, player_id, area_id, object, color, postable)` |
| 266 | `preload_boards()` |
| 292 | `ezbbs.handle_player_join(player_id)` |
| 296 | `ezbbs.handle_player_disconnect(player_id)` |
| 301 | `ezbbs.handle_object_interaction(player_id, object_id, button)` |
| 334 | `ezbbs.handle_post_selection(player_id, post_id)` |
| 439 | `ezbbs.handle_textbox_response(player_id, response)` |
| 468 | `ezbbs.handle_board_close(player_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/logger/logger`, `scripts/libs/json`, `scripts/ezlibs-scripts/ezusers`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/ezconfig`

No literal Net event subscriptions detected.

Net API references: `append_posts`, `get_object_by_id`, `get_player_area`, `get_player_name`, `list_areas`, `list_objects`, `list_players`, `message_player`, `open_board`, `prepend_posts`, `prompt_player`, `question_player`, `remove_post`

> Static source scan: 475 lines, SHA-256 prefix `a01c13b5375e3b71`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
