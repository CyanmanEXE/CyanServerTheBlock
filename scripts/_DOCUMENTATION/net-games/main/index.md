# 📄 `scripts/net-games/main.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../net-games/main.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 50 | `round_fraction(value, denominator)` |
| 57 | `convertOffsets(horizontalOffset, verticalOffset, Z)` |
| 63 | `fixOffsets(a, b)` |
| 83 | `normalize_color(color)` |
| 99 | `async(p)` |
| 104 | `await(v)` |
| 108 | `table_has_value(tab, val)` |
| 117 | `exclude_except_for(player_id, bot_id)` |
| 133 | `try_move_player(player_id, area_id, x, y, z)` |
| 165 | `try_animate_player(player_id, anim_state)` |
| 187 | `frame.move_frozen_player(player_id, x, y, z)` |
| 195 | `frame.animate_frozen_player(player_id, anim_state)` |
| 219 | `frame.set_cosmetic(cosmetic_id, player_id, texture, animation, state, x, y, visible, player_xoffset, player_yoffset, anim_duration, scale, bot_scale, owner_sprite_state, owner_sprite_enabled, movement_duration)` |
| 375 | `frame.remove_cosmetic(cosmetic_id, player_id)` |
| 407 | `frame.add_map_element(name, player_id, texture, animation, animation_state, x, y, z, exclude)` |
| 440 | `frame.change_map_element(name, player_id, animation_state, loop)` |
| 449 | `frame.move_map_element(name, player_id, x, y, z)` |
| 468 | `frame.remove_map_element(name, player_id)` |
| 479 | `compute_aligned_position(element)` |
| 625 | `frame.update_ui_element(sprite_id, player_id, properties)` |
| 682 | `frame.set_ui_animation(sprite_id, player_id, animation_state)` |
| 714 | `frame.remove_ui_element(sprite_id, player_id)` |
| 723 | `frame.get_ui_element_proxy(sprite_id, player_id)` |
| 745 | `setPosition(self, x, y)` |
| 751 | `setScale(self, sx, sy)` |
| 757 | `setRotation(self, ro)` |
| 762 | `setOpacity(self, opacity)` |
| 767 | `setColor(self, r, g, b, a)` |
| 775 | `setRo(self, ro)` |
| 785 | `frame.slide_ui_element(sprite_id, player_id, target_x, target_y, duration, easing, on_complete)` |
| 807 | `on_update(values)` |
| 813 | `on_complete(values, interrupted)` |
| 836 | `frame.relative_slide_ui_element(sprite_id, player_id, offset_x, offset_y, duration, easing, on_complete)` |
| 847 | `frame.set_slide_ui_element(sprite_id, player_id, start_x, start_y, target_x, target_y, duration, easing, on_complete)` |
| 868 | `on_update(values)` |
| 874 | `on_complete(values, interrupted)` |
| 904 | `frame.move_ui_element(sprite_id, player_id, offset_x, offset_y, duration, easing, on_complete)` |
| 923 | `frame.scale_ui_element(sprite_id, player_id, target_scale, duration, easing, on_complete)` |
| 944 | `on_update(values)` |
| 950 | `on_complete(values, interrupted)` |
| 980 | `frame.relative_scale_ui_element(sprite_id, player_id, offset_scale, duration, easing, on_complete)` |
| 990 | `frame.rotate_ui_element(sprite_id, player_id, target_rotation, duration, easing, on_complete)` |
| 1011 | `on_update(values)` |
| 1016 | `on_complete(values, interrupted)` |
| 1045 | `frame.relative_rotate_ui_element(sprite_id, player_id, offset_rotation, duration, easing, on_complete)` |
| 1055 | `frame.transform_ui_element(sprite_id, player_id, properties, duration, easing, on_complete)` |
| 1088 | `on_update(values)` |
| 1098 | `on_complete(values, interrupted)` |
| 1125 | `frame.relative_transform_ui_element(sprite_id, player_id, offset_properties, duration, easing, on_complete)` |
| 1145 | `frame.bob_ui_element(sprite_id, player_id, distance, duration, easing, loop, ping_pong)` |
| 1161 | `setPosition(self, x, y)` |
| 1173 | `on_update(values)` |
| 1190 | `frame.pulse_scale_ui_element(sprite_id, player_id, min_scale, max_scale, pulse_duration, easing, loops, on_complete)` |
| 1208 | `on_update(values)` |
| 1225 | `frame.color_pulse_from_current(sprite_id, player_id, target_color)` |
| 1273 | `on_update(values)` |
| 1296 | `on_complete(values, interrupted)` |
| 1358 | `on_update(values, t, phase)` |
| 1386 | `on_update(values, t, phase)` |
| 1401 | `on_update(values, t, phase)` |
| 1413 | `on_complete(values, interrupted)` |
| 1432 | `on_complete()` |
| 1448 | `frame.summon_ui_element_relative(sprite_id, player_id, end_x, end_y, end_scale, duration, arc_height, peak_scale_mul, wobble_deg, easing, on_complete)` |
| 1491 | `frame.set_opacity_ui_element(sprite_id, player_id, target_opacity, duration, easing, on_complete)` |
| 1512 | `on_update(values)` |
| 1515 | `on_complete(values, interrupted)` |
| 1542 | `frame.relative_set_opacity_ui_element(sprite_id, player_id, offset_opacity, duration, easing, on_complete)` |
| 1552 | `frame.set_ui_element_color(sprite_id, player_id, r, g, b, duration, easing, on_complete)` |
| 1578 | `on_update(values)` |
| 1585 | `on_complete(values, interrupted)` |
| 1612 | `frame.relative_set_ui_element_color(sprite_id, player_id, offset_r, offset_g, offset_b, duration, easing, on_complete)` |
| 1624 | `frame.color_pulse_ui_element(sprite_id, player_id, start_color, target_color)` |
| 1648 | `setColor(self, r, g, b)` |
| 1654 | `setAlpha(self, alpha)` |
| 1658 | `setOpacity(self,opacity)` |
| 1693 | `frame.menu_cursor_ui_element(sprite_id, player_id, bob_distance, pulse_scale, bob_duration, pulse_duration, orientation, easing, back_easing, on_complete)` |
| 1721 | `on_update(values)` |
| 1735 | `on_update(values)` |
| 1753 | `stop()` |
| 1767 | `frame.shake_ui_element(sprite_id, player_id, intensity, duration, frequency, on_complete)` |
| 1785 | `setPosition(self, x, y)` |
| 1788 | `setRotation(self, rotation)` |
| 1798 | `on_complete()` |
| 1807 | `on_update(value)` |
| 1821 | `frame.set_ui_element_instant(sprite_id, player_id, properties)` |
| 1838 | `frame.reset_ui_element(sprite_id, player_id, initial_values)` |
| 1867 | `frame.stop_ui_animation(sprite_id, player_id, anim_id)` |
| 1896 | `frame.has_active_animations(sprite_id, player_id)` |
| 1905 | `frame.is_animation_running(sprite_id, player_id, anim_id)` |
| 1914 | `frame.get_ui_element_properties(sprite_id, player_id)` |
| 1949 | `frame.spawn_cursor(sprite_id, player_id, options)` |
| 1983 | `frame.remove_cursor(cursor_id, player_id)` |
| 1992 | `frame.move_cursor_to_selection(cursor_id, player_id, selection_name)` |
| 2030 | `frame.get_current_cursor_selection(cursor_id, player_id)` |
| 2045 | `frame.lock_cursor(cursor_id, player_id, locked)` |
| 2055 | `frame.is_cursor_locked(cursor_id, player_id)` |
| 2064 | `frame.update_cursor_options(cursor_id, player_id, new_options)` |
| 2090 | `frame.detach_camera(player_id)` |
| 2098 | `frame.draw_text(text_id, player_id, text, x, y, z, font, scale)` |
| 2115 | `frame.update_text(text_id, player_id, text)` |
| 2124 | `frame.remove_text(text_id, player_id)` |
| 2131 | `frame.draw_advanced_text(player_id, text, opts)` |
| 2148 | `frame.draw_marquee_text(marquee_id, player_id, text, y, font, scale, z_order, speed, backdrop)` |
| 2166 | `frame.set_marquee_position(player_id, marquee_id, x, y)` |
| 2183 | `frame.set_marquee_speed(player_id, marquee_id, speed)` |
| 2202 | `frame.spawn_timer(timer_id, player_id, x, y, duration, loop)` |
| 2204 | `callback(_, timer_id, value)` |
| 2211 | `frame.resume_timer(timer_id, player_id)` |
| 2215 | `frame.pause_timer(timer_id, player_id)` |
| 2219 | `frame.remove_timer(timer_id, player_id)` |
| 2227 | `frame.update_timer(timer_id, player_id, duration)` |
| 2240 | `frame.spawn_countdown(countdown_id, player_id, x, y, duration, loop)` |
| 2242 | `callback(_, countdown_id, value)` |
| 2253 | `frame.resume_countdown(countdown_id, player_id)` |
| 2257 | `frame.pause_countdown(countdown_id, player_id)` |
| 2261 | `frame.remove_countdown(countdown_id, player_id)` |
| 2269 | `frame.update_countdown(countdown_id, player_id, duration)` |
| 2282 | `splitter(inputstr, sep)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/player-interface/main`, `scripts/displayer/displayer`, `scripts/animation-engine/animation-engine`, `scripts/boom/main`, `scripts/net-games/logging`

Net event subscriptions: `virtual_input`, `tick`, `cursor_move`, `player_join`, `player_disconnect`, `player_move`, `player_area_transfer`

Net API references: `animate_bot`, `animate_bot_properties`, `animate_player_properties`, `create_bot`, `emit`, `exclude_actor_for_player`, `get_bot_area`, `get_bot_position`, `get_player_area`, `get_player_position`, `is_bot`, `move_bot`, `move_player`, `on`, `player_alloc_sprite`, `player_dealloc_sprite`, `player_draw_sprite`, `player_erase_sprite`, `provide_asset_for_player`, `remove_bot`, `set_player_animation`, `set_player_position`, `transfer_bot`, `transfer_player`

> Static source scan: 2594 lines, SHA-256 prefix `4a51fb1be902c0d6`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
