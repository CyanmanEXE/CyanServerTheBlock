# 📄 `scripts/net-game-tourney/tournament-ui.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../net-game-tourney/tournament-ui.lua)

## Banner and progress asset preparation

`prewarm_player` requests all configured title textures and progress base/overlay texture-animation pairs, then warms actual off-screen sprite instances after the existing one-second settle period. The same registered animation path and case-correct authored state are resolved for visible title/progress drawing and elimination. The server logger records missing paths/states rather than rendering a raw atlas. `cancel_player_prewarm` cancels stale work on disconnect. See the [tournament guide](../readme.md).

## Source-declared functions

| Line | Signature |
|---:|---|
| 30 | `current_visual_epoch(player_id)` |
| 34 | `TournamentUI.invalidate_player_visual_jobs(player_id)` |
| 38 | `TournamentUI.visual_job_is_valid(player_id, expected_epoch)` |
| 50 | `TournamentUI.get_visual_epoch(player_id)` |
| 54 | `safe_has_asset(path)` |
| 62 | `safe_provide(player_id, path)` |
| 73 | `resolve_target_animation(path)` |
| 88 | `resolve_target_state(animation, wanted)` |
| 106 | `provide_target_pair(player_id, texture, configured_anim, phase, seen)` |
| 108 | `provide(path)` |
| 129 | `visual_id(tournament_id, base_id)` |
| 133 | `TournamentUI.visual_id(tournament_id, base_id)` |
| 137 | `remember_visual_id(player_id, id)` |
| 142 | `remember_text_id(player_id, id)` |
| 147 | `draw_ui(player_id, id, texture, animation, state, x, y, z, sx, sy)` |
| 200 | `draw_target_ui(player_id, id, texture, configured_anim, wanted, x, y, z, sx, sy, warm)` |
| 225 | `remove_ui(player_id, id)` |
| 237 | `remove_text(player_id, id)` |
| 249 | `resolve_mug_texture(texture)` |
| 265 | `normalize_title_banner(value)` |
| 278 | `TournamentUI.get_participant_original_index(tournament_data, participant_id)` |
| 288 | `get_current_position(tournament_data, participant_id)` |
| 301 | `animation_center_y(animation, state)` |
| 330 | `raw_texture_center_y(texture)` |
| 341 | `add_mugshot_layer(player_id, id, texture, animation, state, pos, z, scale)` |
| 360 | `get_mugshot_layer(player_id, id)` |
| 366 | `apply_mugshot_layer(player_id, id, layer, properties)` |
| 376 | `add_mugshot(player_id, tournament_data, participant, index, pos)` |
| 399 | `setup_background(player_id, tournament_data)` |
| 430 | `setup_title(player_id, tournament_data)` |
| 473 | `setup_bracket(player_id, tournament_data)` |
| 524 | `progress_info(round)` |
| 536 | `draw_progress_bar(player_id, tournament_data, round, match_index, with_overlay)` |
| 590 | `TournamentUI.eliminate_participant_bars(player_id, tournament_data, participant_id)` |
| 610 | `draw_revealed_paths(player_id, tournament_data)` |
| 623 | `apply_revealed_eliminations(player_id, tournament_data)` |
| 642 | `TournamentUI.show_board(player_id, tournament_data)` |
| 668 | `TournamentUI.cleanup_ui_elements(player_id)` |
| 697 | `TournamentUI.cleanup(player_id)` |
| 701 | `TournamentUI.tint_loser(player_id, tournament_data, participant_id)` |
| 720 | `animate_mugshot(player_id, tournament_id, index, visual_epoch, target)` |
| 755 | `TournamentUI.squash_mugshot(player_id, tournament_id, index, visual_epoch)` |
| 759 | `TournamentUI.unsquash_mugshot(player_id, tournament_id, index, visual_epoch)` |
| 763 | `TournamentUI.move_participant(player_id, tournament_data, participant_id, to_pos)` |
| 769 | `move_layer(id, z)` |
| 782 | `TournamentUI.add_progress_bar_with_overlay(player_id, tournament_data, round, match_index)` |
| 786 | `TournamentUI.remove_progress_bar_overlay(player_id, overlay_id)` |
| 790 | `TournamentUI.update_battling_frames(player_id, tournament_data)` |
| 812 | `TournamentUI.show_champion_indicator(player_id, tournament_data)` |
| 828 | `TournamentUI.fade_to_black(player_id, seconds)` |
| 833 | `TournamentUI.fade_from_black(player_id, seconds)` |
| 838 | `TournamentUI.acquire_tournament_music(area_id)` |
| 858 | `TournamentUI.release_tournament_music(area_id)` |
| 876 | `targeted_prewarm_entries()` |
| 901 | `TournamentUI.cancel_player_prewarm(player_id)` |
| 905 | `TournamentUI.prewarm_player(player_id)` |
| 955 | `touch(id, texture, anim, state)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/net-game-tourney/tournament-constants`, `scripts/net-game-tourney/ui-pos`, `scripts/net-games/main`, `scripts/displayer/displayer`, `scripts/boom/main`, `scripts/logger/logger`

No literal Net event subscriptions detected.

Net API references: `fade_player_camera`, `get_area_name`, `get_song`, `has_asset`, `is_player`, `provide_asset_for_player`, `set_area_name`, `set_song`

> Static source scan: 1001 lines, SHA-256 prefix `4f5fd2ef6af5e855`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.

## Custom board rendering

The background and grid use independent resolved animation pairs. The custom banner uses Displayer.SlicedSprite.draw9 plus two draw3 decals and tracked centered text. All custom slices and text are erased during board rebuild/cleanup; the original static banners remain available. See [Board menu](../BOARD_MENU.md#board-appearance).
