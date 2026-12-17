# 📄 `scripts/net-games/layout-manager.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../net-games/layout-manager.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 38 | `get_layout(player_id, layout_id)` |
| 47 | `get_sprite(player_id, layout_id, object_id)` |
| 57 | `ensure_resource(player_id, resource_id, texture_path, anim_path, anim_state)` |
| 111 | `update_sprite_instance(player_id, instance_id, resource_id, properties, layout_properties)` |
| 202 | `remove_sprite_instance(player_id, instance_id)` |
| 207 | `compute_position(layout, index, use_order)` |
| 271 | `recompute_layout(layout)` |
| 304 | `mark_dirty(player_id, layout_id)` |
| 311 | `process_dirty_layouts()` |
| 328 | `LayoutManager.create_layout(player_id, layout_id, options)` |
| 375 | `LayoutManager.add_sprite(player_id, layout_id, resource_id, object_id, properties)` |
| 440 | `LayoutManager.remove_sprite(player_id, layout_id, object_id, properties)` |
| 458 | `LayoutManager.remove_layout(player_id, layout_id)` |
| 470 | `LayoutManager.arrange_layout(player_id, layout_id)` |
| 476 | `LayoutManager.set_layout_property(player_id, layout_id, property, value, mode, duration, easing, sound)` |
| 493 | `on_update(values)` |
| 497 | `on_complete()` |
| 514 | `LayoutManager.set_sprite_property(player_id, layout_id, object_id, property, value, mode, duration, easing, sound)` |
| 544 | `on_update(values)` |
| 556 | `on_complete()` |
| 573 | `LayoutManager.get_sprite_proxy(player_id, layout_id, object_id)` |
| 599 | `LayoutManager.animate_layout_property(player_id, layout_id, property, target, duration, options)` |
| 610 | `on_update(values)` |
| 619 | `LayoutManager.animate_sprite_property(player_id, layout_id, object_id, property, target, duration, options)` |
| 636 | `on_update(values)` |
| 659 | `LayoutManager.reorder_sprite(player_id, layout_id, object_id, new_index)` |
| 693 | `LayoutManager.swap_sprites(player_id, layout_id, object_id_a, object_id_b, swap_properties)` |
| 722 | `LayoutManager.move_sprite_before(player_id, layout_id, object_id_to_move, reference_object_id)` |
| 751 | `LayoutManager.move_sprite_after(player_id, layout_id, object_id_to_move, reference_object_id)` |
| 784 | `capture_positions(layout)` |
| 793 | `apply_positions(layout, positions)` |
| 805 | `compute_final_positions(layout, new_order)` |
| 815 | `animate_sprites_to_positions(layout, old_positions, new_positions, duration, easing, on_complete)` |
| 830 | `on_complete()` |
| 848 | `LayoutManager.add_sprite_animated(player_id, layout_id, resource_id, object_id, properties, anim_options)` |
| 933 | `on_complete()` |
| 955 | `on_complete()` |
| 973 | `LayoutManager.remove_sprite_animated(player_id, layout_id, object_id, anim_options)` |
| 1040 | `on_complete()` |
| 1061 | `LayoutManager.swap_sprites_animated(player_id, layout_id, object_id_a, object_id_b, swap_properties, anim_options)` |
| 1096 | `LayoutManager.reorder_sprite_animated(player_id, layout_id, object_id, new_index, anim_options)` |
| 1130 | `LayoutManager.move_sprite_before_animated(player_id, layout_id, object_id_to_move, reference_object_id, anim_options)` |
| 1165 | `LayoutManager.move_sprite_after_animated(player_id, layout_id, object_id_to_move, reference_object_id, anim_options)` |
| 1204 | `LayoutManager.on_tick(delta_time)` |
| 1217 | `LayoutManager.clear_player(player_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/animation-engine/animation-engine`, `scripts/animation-engine/animation-sequences`, `scripts/boom/main`

Net event subscriptions: `tick`

Net API references: `on`, `play_sound_for_player`, `player_alloc_sprite`, `player_draw_sprite`, `player_erase_sprite`, `provide_asset_for_player`

> Static source scan: 1233 lines, SHA-256 prefix `ef14b279e3168e8e`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
