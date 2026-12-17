# 📄 `scripts/events/eznpcs_onceitem.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../events/eznpcs_onceitem.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 143 | `is_pet_item_id(id)` |
| 147 | `pet_kind_from_item_id(id)` |
| 158 | `_oh_log(pid, msg)` |
| 170 | `_mark_ignore_next_close(pid, reason)` |
| 177 | `_open_menu_ignoring_custom(pid, title, color, posts, reason)` |
| 184 | `_path_tail(p)` |
| 191 | `catalog_resolve_gid(area_id, entry)` |
| 214 | `catalog_entry_by_gid(area_id, gid)` |
| 224 | `dprop(dialogue, key, default)` |
| 230 | `cprop(obj_custom, key, default)` |
| 236 | `normalize_key(s)` |
| 243 | `_pick_existing_mem_area(fallback)` |
| 253 | `_area_exists(area_id)` |
| 263 | `resolve_mem_area_id(dialogue, player_id, obj_custom)` |
| 279 | `say(player_id, text, mug)` |
| 286 | `ask_yes_no(player_id, prompt, mug)` |
| 291 | `ask_text(player_id, prompt, mug)` |
| 296 | `fmt(ts)` |
| 301 | `add_months(ts, months)` |
| 310 | `compute_period(now_ts, months, minutes)` |
| 318 | `resolve_manual_purchased_at(dialogue, now_ts)` |
| 337 | `menu_closed_now(pid, secs)` |
| 345 | `recently_closed_menu(pid)` |
| 349 | `fast_close_board(pid)` |
| 361 | `ensure_bucket_mem(BUCKET_AREA_ID)` |
| 371 | `purge_player_key_if_invalid(player_id, BUCKET_AREA_ID, once_key, item_name)` |
| 387 | `get_record_and_prune(BUCKET_AREA_ID, once_key)` |
| 424 | `eznpcs.player_has_active_lease(player_id, once_key, bucket_area_id)` |
| 427 | `check_area(area_id)` |
| 446 | `dir_to_offset(dir)` |
| 459 | `get_cursor_point(player_id, dist)` |
| 480 | `clamp_cursor_to_map(area_id, x, y, z)` |
| 495 | `init_free_cursor(pid, s)` |
| 510 | `get_session_cursor(pid, s)` |
| 519 | `follow_preview_camera(pid, x, y, z)` |
| 561 | `lock_for_preview(pid, s)` |
| 572 | `unlock_after_preview(pid, s)` |
| 617 | `stop_session(player_id, reason)` |
| 646 | `try_resolve_test_gid(dialogue, area_id)` |
| 649 | `norm(s)` |
| 650 | `looks_like_bus_stop(s)` |
| 682 | `resolve_removal_cursor_gid(area_id)` |
| 711 | `_tmx_read_map_tilesize(xml)` |
| 717 | `find_prototype_for_gid(area_id, target_gid)` |
| 737 | `get_template_dims_from_layer(area_id, layer_name, gid)` |
| 765 | `get_gid_dims_in_tiles(area_id, gid)` |
| 777 | `resolve_object_dims(area_id, template_layer_name, gid)` |
| 793 | `object_covers_point(o, x, y, z)` |
| 800 | `find_oncehub_object_at(area_id, x, y, z)` |
| 819 | `decode_gid_flags(raw)` |
| 828 | `gid_base(raw_gid)` |
| 834 | `_tmx_flip_flags_from_layer(area_id, layer_name, base_gid)` |
| 859 | `resolve_preview_flip_flags(area_id, template_layer_name, base_gid, def_fh, def_fv, def_fr)` |
| 881 | `ensure_preview(player_id)` |
| 1055 | `_decor_ci(dialogue)` |
| 1062 | `_decor_get_prop_ci(ci, key)` |
| 1064 | `_catalog_by_id(id)` |
| 1071 | `_player_decor_mem(pid)` |
| 1077 | `decor_count_owned(pid, id)` |
| 1082 | `decor_add_owned(pid, id, qty)` |
| 1090 | `short_money(n)` |
| 1109 | `price_for(dialogue, id)` |
| 1126 | `_catalog_by_id(id)` |
| 1132 | `_decor_ci(dialogue)` |
| 1140 | `_decor_get_prop_ci(ci, key)` |
| 1144 | `price_for_index_or_id(dialogue, idx, id)` |
| 1162 | `_pmem_secret(pid)` |
| 1170 | `_pmem_get(pid)` |
| 1184 | `_decor_inv(pid)` |
| 1189 | `decor_count_owned(pid, id)` |
| 1196 | `decor_set_owned(pid, id, count)` |
| 1208 | `decor_add_owned(pid, id, qty)` |
| 1215 | `count_placed_in_area_by_player(area_id, once_key, object_id, pid)` |
| 1237 | `decor_left_to_place(pid, area_id, once_key, object_id)` |
| 1249 | `snapshot_oncehub_placements(area_id, once_key)` |
| 1291 | `_remember_key_area(mem_area, key, area_id)` |
| 1299 | `save_placements(area_id, bucket_area_id, once_key)` |
| 1315 | `rehydrate_placements(area_id, bucket_area_id, once_key)` |
| 1447 | `ensure_rehydrated(player_id, dialogue)` |
| 1466 | `_cleanup_expired_hp(area_id, bucket_area_id, once_key)` |
| 1498 | `_lease_rec_for_key(bucket_area_id, key)` |
| 1507 | `_apply_jukebox_song(area_id, bucket_area_id, once_key)` |
| 1521 | `rehydrate_all_for_area(area_id)` |
| 1524 | `try_from(bucket_area_id)` |
| 1587 | `_rehydrate_from_event(ev)` |
| 1596 | `_oncehub_rehydrate_for_player(pid)` |
| 1608 | `_safe_get_player(ev)` |
| 1612 | `_safe_get_to_area(ev, pid)` |
| 1619 | `ezweather.handle_player_join(pid)` |
| 1628 | `ezweather.handle_player_transfer(pid)` |
| 1635 | `_cf_key(area_id, once_key, x, y, z)` |
| 1645 | `_cf_mem(area_id)` |
| 1651 | `_cf_record_bot(area_id, once_key, x, y, z, bot_id)` |
| 1657 | `_cf_remove_bot(area_id, once_key, x, y, z, direct_id)` |
| 1692 | `_find_card_item_id_by_title(pid, title)` |
| 1708 | `_dec_player_item_count(pid, item_id, n)` |
| 1721 | `_inc_inventory_by_secret(secret, item_id, n)` |
| 1734 | `_refund_card_to_frame_owner(cp)` |
| 1759 | `persist_area(area_id, bucket_area_id, once_key)` |
| 1789 | `place_current(player_id)` |
| 1933 | `remove_current(player_id)` |
| 1966 | `get_template_layer_name(dialogue)` |
| 1972 | `start_place_session(player_id, dialogue, chosen_gid, chosen_name, chosen_id, template_layer)` |
| 2041 | `open_place_catalog_menu(player_id, dialogue)` |
| 2125 | `start_remove_session(player_id, dialogue)` |
| 2161 | `open_decorate_menu(player_id, dialogue)` |
| 2198 | `find_my_object()` |
| 2341 | `open_pass_menu(player_id, npc, dialogue)` |
| 2415 | `_get_rental_record(player_id, dialogue)` |
| 2424 | `_is_current_renter(player_id, dialogue)` |
| 2433 | `_find_visitor_object(area_id, once_key, visitor_secret)` |
| 2448 | `open_visitor_decor_menu(player_id, dialogue)` |
| 2496 | `_pets_require()` |
| 2501 | `_pets_auth_renter(player_id, dialogue)` |
| 2524 | `start_pet_place_session(player_id, dialogue, pet_id, pet_name)` |
| 2588 | `place_pet_current(player_id)` |
| 2642 | `open_pets_summon_menu(player_id, npc, dialogue)` |
| 2726 | `open_pets_remove_menu(player_id, npc, dialogue)` |
| 2805 | `open_pets_menu(player_id, npc, dialogue)` |
| 2831 | `action(npc, player_id, dialogue, relay_object)` |
| 2890 | `action_ok(key, seconds)` |
| 2901 | `nudge_cursor(dx, dy)` |
| 3062 | `action(npc, player_id, dialogue, relay_object)` |
| 3098 | `finish(next_id)` |
| 3107 | `save_record(r)` |
| 3113 | `can_afford(amount)` |
| 3118 | `grant_key_if_missing()` |
| 3131 | `new_window_from(ts)` |
| 3316 | `action(npc, player_id, dialogue, relay_object)` |
| 3374 | `action(npc, player_id, dialogue, relay_object)` |
| 3503 | `run_logic(with_lock)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/player-interface/main`, `scripts/ezlibs-scripts/eznpcs/eznpcs`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/ezmenus`, `scripts/ezlibs-scripts/ezweather`, `scripts/ezlibs-custom/custom`

Net event subscriptions: `virtual_input`, `player_area_transfer`, `player_join_area`, `player_join`, `object_interaction`

Net API references: `close_bbs`, `create_object`, `get_bot_by_id`, `get_height`, `get_object_by_id`, `get_player_area`, `get_player_direction`, `get_player_money`, `get_player_name`, `get_player_position`, `get_tileset_for_tile`, `get_width`, `list_areas`, `list_bots`, `list_objects`, `list_tilesets`, `map_to_string`, `message_player`, `move_object`, `move_player_camera`, `on`, `play_sound_for_player`, `remove_bot`, `remove_object`, `set_song`, `track_with_player_camera`, `unlock_player_camera`

> Static source scan: 3581 lines, SHA-256 prefix `834632e81690cfc4`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
