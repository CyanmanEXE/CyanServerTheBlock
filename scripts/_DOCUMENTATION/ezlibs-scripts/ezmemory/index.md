# 📄 `scripts/ezlibs-scripts/ezmemory.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../ezlibs-scripts/ezmemory.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 62 | `ensure_file(path, default_content)` |
| 93 | `get_file_paths(base)` |
| 107 | `ezmemory_load_file(file_path)` |
| 126 | `ezmemory_save_file(file_path, value)` |
| 152 | `printd(...)` |
| 157 | `normalize_player_memory(mem)` |
| 170 | `is_instance_area_id(area_id)` |
| 178 | `remove_area_memory_files(area_id)` |
| 200 | `prune_stale_instance_memory(active_area_ids)` |
| 234 | `initialize_area_memory_file(area_id)` |
| 240 | `_read(path)` |
| 280 | `load_all_memory()` |
| 324 | `finite_hp(value, positive)` |
| 332 | `player_exists(player_id)` |
| 339 | `read_engine_hp(fn, player_id, positive)` |
| 345 | `health_memory(player_id)` |
| 352 | `area_flag(value)` |
| 359 | `ezmemory.get_effective_player_health(player_id)` |
| 371 | `update_player_health(player_id)` |
| 408 | `ezmemory.wait_until_loaded()` |
| 416 | `ezmemory.is_loaded()` |
| 425 | `ezmemory.get_item_info(item_id)` |
| 432 | `ezmemory.create_or_update_item(item_name, item_description, is_key)` |
| 457 | `ezmemory.get_item_id_by_name(item_name, quiet)` |
| 468 | `ezmemory.get_or_create_item(item_name, item_description, is_key)` |
| 476 | `ezmemory.save_items()` |
| 480 | `ezmemory.save_area_memory(area_id)` |
| 484 | `ezmemory.save_player_memory(safe_secret)` |
| 491 | `ezmemory.clear_area_memory(area_id)` |
| 515 | `ezmemory.dangerously_override_player_memory(safe_secret, new_memory)` |
| 521 | `ezmemory.get_area_memory(area_id)` |
| 528 | `_read(path)` |
| 565 | `ezmemory.get_player_memory(safe_secret)` |
| 585 | `ezmemory.get_player_area_memory(safe_secret, area_id)` |
| 599 | `ezmemory.update_player_list(safe_secret, name)` |
| 604 | `ezmemory.get_player_name_from_safesecret(safe_secret)` |
| 613 | `ezmemory.give_player_item(player_id, name, amount)` |
| 650 | `ezmemory.remove_player_item(player_id, name, remove_quant)` |
| 685 | `ezmemory.get_player_money(player_id)` |
| 710 | `ezmemory.spend_player_money(player_id, amount)` |
| 732 | `ezmemory.add_player_money(player_id, amount)` |
| 753 | `ezmemory.set_player_money(player_id, money)` |
| 765 | `ezmemory.get_player_fragments(player_id)` |
| 790 | `ezmemory.set_player_fragments(player_id, fragments)` |
| 806 | `ezmemory.add_player_fragments(player_id, amount)` |
| 822 | `ezmemory.spend_player_fragments(player_id, amount)` |
| 847 | `_normalize_tokens(value)` |
| 854 | `ezmemory.get_player_tokens(player_id)` |
| 864 | `ezmemory.set_player_tokens(player_id, tokens)` |
| 877 | `ezmemory.add_player_tokens(player_id, amount)` |
| 892 | `ezmemory.spend_player_tokens(player_id, amount)` |
| 923 | `ezmemory.count_player_item(player_id, item_name)` |
| 933 | `ezmemory.open_shop_async(player_id, shop_items, mugshot_texture_path, mugshot_animation_path)` |
| 954 | `ezmemory.hide_object_from_player_till_disconnect(player_id, area_id, object_id)` |
| 978 | `get_player_area_safely(player_id)` |
| 997 | `ezmemory.unhide_object_from_player_till_disconnect(player_id, area_id, object_id)` |
| 1019 | `ezmemory.unhide_object_from_player(player_id, area_id, object_id)` |
| 1047 | `ezmemory.hide_object_from_player(player_id, area_id, object_id)` |
| 1067 | `ezmemory.object_is_hidden_from_player(player_id, area_id, object_id)` |
| 1084 | `ezmemory.object_is_hidden_from_player_till_disconnect(player_id, area_id, object_id)` |
| 1093 | `ezmemory.handle_player_disconnect(player_id)` |
| 1099 | `ezmemory.handle_player_join(player_id)` |
| 1141 | `ezmemory.handle_player_transfer(player_id)` |
| 1181 | `ezmemory.calculate_player_modified_max_hp(player_id, base_max_hp, hp_memory_modifier, hp_memory_item)` |
| 1187 | `ezmemory.get_player_max_health(player_id)` |
| 1195 | `ezmemory.get_player_health(player_id)` |
| 1207 | `ezmemory.set_player_health_state(player_id, max_hp, hp, persist)` |
| 1245 | `ezmemory.set_player_max_health(player_id, new_max_health, should_heal_by_increase)` |
| 1260 | `ezmemory.set_player_health(player_id, new_health)` |
| 1267 | `ezmemory.handle_player_avatar_change(player_id, details)` |
| 1272 | `ezmemory.give_item_with_optional_notify(player_id, area_id, item_object_id, item_info, notify_player)` |
| 1315 | `ezmemory.play_anim_get(player_id)` |
| 1332 | `ezmemory.set_direction_anim(player_id, direction)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/logger/logger`, `scripts/ezlibs-scripts/json`, `scripts/ezlibs-scripts/helpers`, `table`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/ezconfig`, `scripts/ezlibs-scripts/avatar_utils/main`, `scripts/ezlibs-scripts/eznpcs/eznpcs`

Net event subscriptions: `handle_player_join`, `player_request`

Net API references: `animate_player`, `create_item`, `exclude_actor_for_player`, `exclude_object_for_player`, `get_area_custom_property`, `get_player_area`, `get_player_fragments`, `get_player_health`, `get_player_max_health`, `get_player_money`, `get_player_name`, `give_player_item`, `include_object_for_player`, `is_player`, `kick_player`, `list_areas`, `on`, `open_shop`, `play_sound_for_player`, `provide_asset_for_player`, `remove_player_item`, `set_player_fragments`, `set_player_health`, `set_player_max_health`, `set_player_money`

> Static source scan: 1339 lines, SHA-256 prefix `e03b1ec8db54e137`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
