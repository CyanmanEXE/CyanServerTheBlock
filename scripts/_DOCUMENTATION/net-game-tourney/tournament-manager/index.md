# 📄 `scripts/net-game-tourney/tournament-manager.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../net-game-tourney/tournament-manager.lua)

## Host settings API

`set_host_setting(area_id, object_id, pid, key, value, keep_format)` validates host, board, waiting state and setting. Keys include match_format (single/best_of/first_to), best_of (1,3,5,7,9), first_to (2–5), pvp_hp (100–3000 in 100 steps, false for current HP), force_pvp_hp (boolean), allowed_npc_ids (array of exact catalog IDs), battle_timeout_seconds, theme, grid_key, topper_style, frame_style, overlay_style (mask/none), title_banner_key, banner_color, title, title_font, title_color, bracket_color and progress_color (RGB hex). See [board appearance](../BOARD_MENU.md#board-appearance) for values. Setting a count normally selects its match format. The inline host menu passes optional `keep_format=true` to adjust the count independently of its separate Match format row; omitted or false retains the existing API behavior. Setting pvp_hp enables forcing for human fighters in PvP and NPC encounters; false disables it; nil restores board default. Nil on other keys clears the override. `reset_host_settings(area_id, object_id, pid)` clears all overrides. Returns true or false/reason.

`get_queue(area_id, object_id).effective_settings` returns resolved rules; `lobby.settings` holds overrides. Launch validates the NPC pool before taking the roster and uses only selected NPCs, without duplicates. If insufficient, reports the number of additional NPCs needed, matching the live selector. Settings become immutable in the launch config. See [board menu](../BOARD_MENU.md).

## Source-declared functions

| Line | Signature |
|---:|---|
| 42 | `board_key(area_id, object_id)` |
| 46 | `to_bool_or(value, fallback)` |
| 56 | `clamp_int(value, fallback, min_value, max_value)` |
| 63 | `is_scheduled_based(board_type)` |
| 69 | `should_auto_start_on_full(board_type)` |
| 76 | `apply_board_properties(queue, object)` |
| 206 | `get_or_create_queue(area_id, object_id, object)` |
| 236 | `get_queue_schedule_period(queue)` |
| 242 | `get_queue_schedule_times(queue, now)` |
| 291 | `seconds_until_next_scheduled_tournament(queue)` |
| 297 | `tournament_registration_is_open(queue)` |
| 308 | `format_duration(seconds)` |
| 320 | `lobby_for(queue)` |
| 324 | `effective_settings(queue, lobby)` |
| 329 | `can_edit_settings(queue, pid)` |
| 337 | `TournamentManager.set_host_setting(area_id, object_id, pid, key, value, keep_format)` |
| 363 | `TournamentManager.reset_host_settings(area_id, object_id, pid)` |
| 369 | `waiting_registration(pid,role)` |
| 375 | `remove_registration(pid,role)` |
| 380 | `remove_player_from_queue(pid)` |
| 381 | `remove_waiting_spectator(pid)` |
| 382 | `prune_busy_queue_participants(queue)` |
| 386 | `grant_winner_rewards(tournament, champion)` |
| 412 | `finish_queue_tournament(queue_key, tournament_id, champion, error_reason)` |
| 438 | `create_tournament_from_queue(queue, automatic)` |
| 460 | `failed(message,tournament_id)` |
| 556 | `start_queue_tournament(queue, automatic)` |
| 575 | `add_player_to_queue(queue,player_id)` |
| 599 | `add_waiting_spectator(queue,player_id)` |
| 604 | `run_scheduled_start(queue)` |
| 620 | `update_scheduler()` |
| 659 | `scan_tournament_boards()` |
| 676 | `spectate_active_tournament(queue, player_id)` |
| 709 | `TournamentManager.handle_board_interaction(player_id, board_object, area_id)` |
| 714 | `current_interaction()` |
| 717 | `done()` |
| 728 | `still_current()` |
| 735 | `can_kick_members()` |
| 740 | `append_notice(out, message)` |
| 751 | `rows()` |
| 760 | `action(id,text)` |
| 793 | `open_settings(section)` |
| 796 | `waiting()` |
| 800 | `editable()` |
| 804 | `valid()` |
| 808 | `apply(key,value,keep_format)` |
| 814 | `open_npcs(parent)` |
| 928 | `TournamentManager.handle_player_disconnect(player_id)` |
| 934 | `TournamentManager.cleanup_orphaned_tournaments()` |
| 943 | `TournamentManager.cleanup_expired_queues()` |
| 950 | `TournamentManager.handle_battle_result(player_id, battle_data)` |
| 956 | `TournamentManager.configure(values)` |
| 962 | `TournamentManager.scan_tournament_boards()` |
| 966 | `TournamentManager.get_queue(area_id, object_id)` |
| 976 | `TournamentManager.init()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/activityAPI/lobby`, `scripts/ezlibs-scripts/ezparty-menu`, `scripts/net-game-tourney/board-menu`, `scripts/net-game-tourney/host-settings`, `scripts/net-game-tourney/match-rules`, `scripts/net-game-tourney/tournament-core`, `scripts/net-game-tourney/tournament-flow`, `scripts/net-game-tourney/tournament-npcs`, `scripts/net-game-tourney/tournament-state`, `scripts/net-game-tourney/tournament-ui`

Net event subscriptions: `tick`

Net API references: `get_object_by_id`, `get_player_area`, `get_player_money`, `get_player_mugshot`, `get_player_name`, `is_player`, `list_areas`, `list_objects`, `on`, `set_player_money`

> Static source scan: 989 lines, SHA-256 prefix `78014cb7090b4208`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
