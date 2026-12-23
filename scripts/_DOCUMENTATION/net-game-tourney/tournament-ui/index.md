# 📄 `scripts/net-game-tourney/tournament-ui.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../net-game-tourney/tournament-ui.lua)

## Banner and progress asset preparation

`prewarm_player` requests all configured title textures and the canonical tree, fill, outline and concealment texture-animation pairs, then warms actual off-screen sprite instances after the existing one-second settle period. The same registered animation path and case-correct authored state are resolved for visible title/progress drawing and elimination. The server logger records missing paths/states rather than rendering a raw atlas. `cancel_player_prewarm` cancels stale work on disconnect. See the [tournament guide](../readme.md).

## Source-declared functions

| Line | Signature |
|---:|---|
| 31 | `current_visual_epoch(player_id)` |
| 35 | `TournamentUI.invalidate_player_visual_jobs(player_id)` |
| 39 | `TournamentUI.visual_job_is_valid(player_id, expected_epoch)` |
| 51 | `TournamentUI.get_visual_epoch(player_id)` |
| 55 | `safe_has_asset(path)` |
| 63 | `safe_provide(player_id, path)` |
| 74 | `resolve_target_animation(path)` |
| 89 | `resolve_target_state(animation, wanted)` |
| 107 | `provide_target_pair(player_id, texture, configured_anim, phase, seen)` |
| 109 | `provide(path)` |
| 130 | `visual_id(tournament_id, base_id)` |
| 134 | `TournamentUI.visual_id(tournament_id, base_id)` |
| 138 | `remember_visual_id(player_id, id)` |
| 143 | `remember_text_id(player_id, id)` |
| 148 | `draw_ui(player_id, id, texture, animation, state, x, y, z, sx, sy)` |
| 201 | `draw_target_ui(player_id, id, texture, configured_anim, wanted, x, y, z, sx, sy, warm)` |
| 226 | `remove_ui(player_id, id)` |
| 238 | `remove_text(player_id, id)` |
| 250 | `resolve_mug_texture(texture)` |
| 266 | `normalize_title_banner(value)` |
| 279 | `TournamentUI.get_participant_original_index(tournament_data, participant_id)` |
| 289 | `get_current_position(tournament_data, participant_id)` |
| 302 | `animation_center_y(animation, state)` |
| 331 | `raw_texture_center_y(texture)` |
| 342 | `add_mugshot_layer(player_id, id, texture, animation, state, pos, z, scale)` |
| 361 | `get_mugshot_layer(player_id, id)` |
| 367 | `apply_mugshot_layer(player_id, id, layer, properties)` |
| 377 | `add_mugshot(player_id, tournament_data, participant, index, pos)` |
| 401 | `setup_background(player_id, tournament_data)` |
| 421 | `remember_slice(player_id,id)` |
| 426 | `rgb(hex)` |
| 434 | `draw_colored_target(pid,id,texture,animation,state,x,y,z,sx,sy,hex)` |
| 447 | `banner_color(config)` |
| 453 | `custom_title(player_id,tournament_data,key)` |
| 509 | `setup_title(player_id,tournament_data)` |
| 521 | `setup_bracket(player_id, tournament_data)` |
| 565 | `progress_info(round)` |
| 577 | `draw_progress_bar(player_id, tournament_data, round, match_index, with_overlay)` |
| 646 | `TournamentUI.eliminate_participant_bars(player_id, tournament_data, participant_id)` |
| 666 | `draw_revealed_paths(player_id, tournament_data)` |
| 679 | `apply_revealed_eliminations(player_id, tournament_data)` |
| 698 | `TournamentUI.show_board(player_id, tournament_data)` |
| 724 | `TournamentUI.cleanup_ui_elements(player_id)` |
| 759 | `TournamentUI.cleanup(player_id)` |
| 763 | `TournamentUI.tint_loser(player_id, tournament_data, participant_id)` |
| 782 | `animate_mugshot(player_id, tournament_id, index, visual_epoch, target)` |
| 817 | `TournamentUI.squash_mugshot(player_id, tournament_id, index, visual_epoch)` |
| 821 | `TournamentUI.unsquash_mugshot(player_id, tournament_id, index, visual_epoch)` |
| 825 | `TournamentUI.move_participant(player_id, tournament_data, participant_id, to_pos)` |
| 831 | `move_layer(id, z)` |
| 844 | `TournamentUI.add_progress_bar_with_overlay(player_id, tournament_data, round, match_index)` |
| 848 | `TournamentUI.remove_progress_bar_overlay(player_id, overlay_id)` |
| 852 | `TournamentUI.update_battling_frames(player_id, tournament_data)` |
| 874 | `TournamentUI.show_champion_indicator(player_id, tournament_data)` |
| 890 | `TournamentUI.fade_to_black(player_id, seconds)` |
| 895 | `TournamentUI.fade_from_black(player_id, seconds)` |
| 900 | `TournamentUI.acquire_tournament_music(area_id)` |
| 920 | `TournamentUI.release_tournament_music(area_id)` |
| 938 | `targeted_prewarm_entries()` |
| 975 | `TournamentUI.cancel_player_prewarm(player_id)` |
| 979 | `TournamentUI.prewarm_player(player_id)` |
| 1019 | `touch(id, texture, anim, state)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/net-game-tourney/tournament-constants`, `scripts/net-game-tourney/ui-pos`, `scripts/net-games/main`, `scripts/displayer/displayer`, `scripts/boom/main`, `scripts/logger/logger`

No literal Net event subscriptions detected.

Net API references: `fade_player_camera`, `get_area_name`, `get_song`, `has_asset`, `is_player`, `provide_asset_for_player`, `set_area_name`, `set_song`

> Static source scan: 1058 lines, SHA-256 prefix `4e417cc9d5a27456`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.

## Custom board rendering

The background and grid use independent resolved animation pairs. The custom banner uses Displayer.SlicedSprite.draw9 plus two draw3 decals and tracked centered text. All custom slices and text are erased during board rebuild/cleanup; the original static banners remain available. See [Board menu](../BOARD_MENU.md#board-appearance).

## Path rendering

The tree and mask always use the same RGB; fill and outline are disjoint texture layers sharing the same position and depth. Outline always inherits the bracket color; stale outline overrides are ignored. All new layers enter the per-player visual tracking table for cleanup. Only the fill changes to the static elimination state. Rebuilt completed paths omit the mask, and missing required fill/outline resources cannot leave a partial path behind.
