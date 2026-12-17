# 📄 `scripts/net-game-tourney/tournament-ui.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../net-game-tourney/tournament-ui.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 26 | `current_visual_epoch(player_id)` |
| 30 | `TournamentUI.invalidate_player_visual_jobs(player_id)` |
| 34 | `TournamentUI.visual_job_is_valid(player_id, expected_epoch)` |
| 46 | `TournamentUI.get_visual_epoch(player_id)` |
| 50 | `safe_has_asset(path)` |
| 58 | `safe_provide(player_id, path)` |
| 65 | `visual_id(tournament_id, base_id)` |
| 69 | `TournamentUI.visual_id(tournament_id, base_id)` |
| 73 | `remember_visual_id(player_id, id)` |
| 78 | `remember_text_id(player_id, id)` |
| 83 | `draw_ui(player_id, id, texture, animation, state, x, y, z, sx, sy)` |
| 134 | `remove_ui(player_id, id)` |
| 146 | `remove_text(player_id, id)` |
| 158 | `resolve_mug_texture(texture)` |
| 174 | `normalize_title_banner(value)` |
| 187 | `TournamentUI.get_participant_original_index(tournament_data, participant_id)` |
| 197 | `get_current_position(tournament_data, participant_id)` |
| 210 | `animation_center_y(animation, state)` |
| 239 | `raw_texture_center_y(texture)` |
| 250 | `add_mugshot_layer(player_id, id, texture, animation, state, pos, z, scale)` |
| 269 | `get_mugshot_layer(player_id, id)` |
| 275 | `apply_mugshot_layer(player_id, id, layer, properties)` |
| 285 | `add_mugshot(player_id, tournament_data, participant, index, pos)` |
| 308 | `setup_background(player_id, tournament_data)` |
| 339 | `setup_title(player_id, tournament_data)` |
| 382 | `setup_bracket(player_id, tournament_data)` |
| 433 | `progress_info(round)` |
| 445 | `draw_progress_bar(player_id, tournament_data, round, match_index, with_overlay)` |
| 516 | `TournamentUI.eliminate_participant_bars(player_id, tournament_data, participant_id)` |
| 531 | `draw_revealed_paths(player_id, tournament_data)` |
| 544 | `apply_revealed_eliminations(player_id, tournament_data)` |
| 563 | `TournamentUI.show_board(player_id, tournament_data)` |
| 589 | `TournamentUI.cleanup_ui_elements(player_id)` |
| 618 | `TournamentUI.cleanup(player_id)` |
| 622 | `TournamentUI.tint_loser(player_id, tournament_data, participant_id)` |
| 641 | `animate_mugshot(player_id, tournament_id, index, visual_epoch, target)` |
| 676 | `TournamentUI.squash_mugshot(player_id, tournament_id, index, visual_epoch)` |
| 680 | `TournamentUI.unsquash_mugshot(player_id, tournament_id, index, visual_epoch)` |
| 684 | `TournamentUI.move_participant(player_id, tournament_data, participant_id, to_pos)` |
| 690 | `move_layer(id, z)` |
| 703 | `TournamentUI.add_progress_bar_with_overlay(player_id, tournament_data, round, match_index)` |
| 707 | `TournamentUI.remove_progress_bar_overlay(player_id, overlay_id)` |
| 711 | `TournamentUI.update_battling_frames(player_id, tournament_data)` |
| 733 | `TournamentUI.show_champion_indicator(player_id, tournament_data)` |
| 749 | `TournamentUI.fade_to_black(player_id, seconds)` |
| 754 | `TournamentUI.fade_from_black(player_id, seconds)` |
| 759 | `TournamentUI.acquire_tournament_music(area_id)` |
| 779 | `TournamentUI.release_tournament_music(area_id)` |
| 797 | `TournamentUI.prewarm_player(player_id)` |
| 847 | `touch(id, texture, anim, state)` |
 
## Centered bracket mugshots

The winner portrait and its border squash together around the full-size frame's vertical center. Each viewer tracks the unscaled bracket slot, source-art center, shared pivot and compression fraction for each layer. Animation metadata supplies the center in native pixels; the correction converts it to net-games virtual coordinates. Movement preserves the current fraction, and cleanup discards layer state. Full-scale drawing and horizontal dimensions are unchanged.

See [Tournament UI guide](../readme.md#8-tournament-ui--tournament-uilua).

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/net-game-tourney/tournament-constants`, `scripts/net-game-tourney/ui-pos`, `scripts/net-games/main`, `scripts/displayer/displayer`, `scripts/boom/main`

No literal Net event subscriptions detected.

Net API references: `fade_player_camera`, `get_area_name`, `get_song`, `has_asset`, `is_player`, `provide_asset_for_player`, `set_area_name`, `set_song`

> Static source scan: 899 lines, SHA-256 prefix `1988d9fa17f5b81b`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
