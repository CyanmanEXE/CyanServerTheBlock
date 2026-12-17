# 📄 `scripts/net-game-tourney/tournament-ui.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../net-game-tourney/tournament-ui.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 9 | `async(fn)` |
| 14 | `await(value)` |
| 23 | `current_visual_epoch(player_id)` |
| 27 | `TournamentUI.invalidate_player_visual_jobs(player_id)` |
| 31 | `TournamentUI.visual_job_is_valid(player_id, expected_epoch)` |
| 43 | `TournamentUI.get_visual_epoch(player_id)` |
| 47 | `safe_has_asset(path)` |
| 55 | `safe_provide(player_id, path)` |
| 62 | `visual_id(tournament_id, base_id)` |
| 66 | `TournamentUI.visual_id(tournament_id, base_id)` |
| 70 | `remember_visual_id(player_id, id)` |
| 75 | `remember_text_id(player_id, id)` |
| 80 | `draw_ui(player_id, id, texture, animation, state, x, y, z, sx, sy)` |
| 131 | `remove_ui(player_id, id)` |
| 140 | `remove_text(player_id, id)` |
| 152 | `resolve_mug_texture(texture)` |
| 168 | `normalize_title_banner(value)` |
| 181 | `TournamentUI.get_participant_original_index(tournament_data, participant_id)` |
| 191 | `get_current_position(tournament_data, participant_id)` |
| 201 | `add_mugshot(player_id, tournament_data, participant, index, pos)` |
| 239 | `setup_background(player_id, tournament_data)` |
| 270 | `setup_title(player_id, tournament_data)` |
| 313 | `setup_bracket(player_id, tournament_data)` |
| 364 | `progress_info(round)` |
| 376 | `draw_progress_bar(player_id, tournament_data, round, match_index, with_overlay)` |
| 447 | `TournamentUI.eliminate_participant_bars(player_id, tournament_data, participant_id)` |
| 462 | `draw_revealed_paths(player_id, tournament_data)` |
| 475 | `apply_revealed_eliminations(player_id, tournament_data)` |
| 494 | `TournamentUI.show_board(player_id, tournament_data)` |
| 520 | `TournamentUI.cleanup_ui_elements(player_id)` |
| 548 | `TournamentUI.cleanup(player_id)` |
| 552 | `TournamentUI.tint_loser(player_id, tournament_data, participant_id)` |
| 571 | `TournamentUI.squash_mugshot(player_id, tournament_id, index, visual_epoch)` |
| 589 | `TournamentUI.unsquash_mugshot(player_id, tournament_id, index, visual_epoch)` |
| 607 | `TournamentUI.move_participant(player_id, tournament_data, participant_id, to_pos)` |
| 628 | `TournamentUI.add_progress_bar_with_overlay(player_id, tournament_data, round, match_index)` |
| 632 | `TournamentUI.remove_progress_bar_overlay(player_id, overlay_id)` |
| 636 | `TournamentUI.update_battling_frames(player_id, tournament_data)` |
| 654 | `TournamentUI.show_champion_indicator(player_id, tournament_data)` |
| 670 | `TournamentUI.fade_to_black(player_id, seconds)` |
| 675 | `TournamentUI.fade_from_black(player_id, seconds)` |
| 680 | `TournamentUI.acquire_tournament_music(area_id)` |
| 700 | `TournamentUI.release_tournament_music(area_id)` |
| 718 | `TournamentUI.prewarm_player(player_id)` |
| 768 | `touch(id, texture, anim, state)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/net-game-tourney/tournament-constants`, `scripts/net-game-tourney/ui-pos`, `scripts/net-games/main`, `scripts/displayer/displayer`

No literal Net event subscriptions detected.

Net API references: `fade_player_camera`, `get_area_name`, `get_song`, `has_asset`, `is_player`, `provide_asset_for_player`, `set_area_name`, `set_song`

> Static source scan: 820 lines, SHA-256 prefix `93bea6b46da155d2`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
