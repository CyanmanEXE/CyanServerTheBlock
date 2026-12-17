# 📄 `scripts/real_weather/main.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../real_weather/main.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 190 | `log(message, level)` |
| 211 | `log_dependency(name, loaded, detail)` |
| 227 | `normalize_text(value)` |
| 233 | `copy_secondary_names(names)` |
| 256 | `effective_secondary_effects(condition, selected)` |
| 259 | `add(names)` |
| 280 | `get_fixed_auto_weather(date)` |
| 337 | `report_issue(area_id, reason)` |
| 344 | `clear_issue(area_id)` |
| 350 | `list_weather_areas()` |
| 382 | `read_properties(area_id)` |
| 407 | `get_property(area_id, properties, name)` |
| 412 | `set_property(area_id, properties, name, value)` |
| 430 | `read_settings(area_id, properties)` |
| 458 | `read_custom_state(area_id, properties)` |
| 497 | `validate_auto_secondary_choices(condition, entries)` |
| 528 | `validate_auto_preset(preset)` |
| 621 | `get_valid_auto_preset(name)` |
| 639 | `snapshot_auto_preset(preset)` |
| 669 | `mark_auto_preset_for_save(name)` |
| 674 | `format_auto_slot(date, minutes)` |
| 680 | `current_auto_slot(times, now)` |
| 714 | `next_auto_slot(slot, times)` |
| 741 | `roll_auto_entry(preset)` |
| 774 | `encode_auto_data(data)` |
| 777 | `encode(value, depth)` |
| 803 | `decode_auto_data(contents)` |
| 809 | `decode(depth)` |
| 862 | `read_auto_file(path)` |
| 870 | `invalid(reason)` |
| 993 | `find_latest_auto_file()` |
| 1015 | `auto_file_operation(operation, path, target, label)` |
| 1032 | `save_auto_queues()` |
| 1093 | `remove(path, label)` |
| 1097 | `move(from, to, label)` |
| 1145 | `persist_auto_queues(now)` |
| 1161 | `load_auto_queues()` |
| 1194 | `get_auto_state(settings, now)` |
| 1290 | `copy_table(value)` |
| 1306 | `notify_change(area_id, state, previous)` |
| 1313 | `same_secondary_effects(a, b)` |
| 1327 | `update_state(area_id, state, published)` |
| 1362 | `write_weather_properties(area_id, properties, condition, intensity)` |
| 1368 | `publish_weather_state(area_id, properties, state)` |
| 1385 | `parse_response(response)` |
| 1412 | `make_url(latitude, longitude)` |
| 1422 | `apply_sync_state(area_id, properties, settings, observation)` |
| 1430 | `apply_to_matching_areas(location_key, observation)` |
| 1455 | `report_outage(entry, key, reason)` |
| 1465 | `request_location(settings, force)` |
| 1502 | `fetch()` |
| 1551 | `RealWeather.get_mode(area_id)` |
| 1563 | `RealWeather.set_mode(area_id, mode)` |
| 1585 | `RealWeather.get_state(area_id)` |
| 1589 | `RealWeather.get_property_write_status(area_id)` |
| 1594 | `RealWeather.on_change(callback)` |
| 1602 | `RealWeather.refresh_area(area_id, force)` |
| 1790 | `cleanup_weather_cache(areas, now)` |
| 1830 | `run_weather_updates(now, full_scan, check_auto, force)` |
| 1861 | `RealWeather.refresh_all(force)` |
| 1866 | `apply_preset_to_areas(name, reset_queue)` |
| 1915 | `RealWeather.refresh_preset(preset_name)` |
| 1932 | `RealWeather.save_preset(preset_name)` |
| 1951 | `RealWeather.reset_preset_forecast(preset_name)` |
| 1963 | `RealWeather.get_forecast(area_id)` |
| 2024 | `RealWeather.get_supported_conditions()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/real_weather/effects/visuals`, `scripts/real_weather/auto_config`

Net event subscriptions: `tick`

Net API references: `get_area_custom_properties`, `list_areas`, `on`, `set_area_custom_property`

> Static source scan: 2094 lines, SHA-256 prefix `f944138662a8a5c4`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
