# 📄 `scripts/logger/logger.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../logger/logger.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 24 | `SharedLogger.get_root()` |
| 54 | `wall_time()` |
| 58 | `safe_component(value, fallback)` |
| 70 | `copy_options(source)` |
| 78 | `timestamp()` |
| 82 | `join_arguments(...)` |
| 92 | `normalize_path(path)` |
| 96 | `directory_of(path)` |
| 101 | `mkdir_recursive_lfs(path, lfs)` |
| 125 | `ensure_directory(path)` |
| 157 | `encode_string(value)` |
| 167 | `encode_entry_jsonl(entry, include_timestamp)` |
| 193 | `safe_to_string(value)` |
| 200 | `readable_scalar(value)` |
| 215 | `key_label(key)` |
| 220 | `ordered_keys(record)` |
| 235 | `compact_value(value, depth, active)` |
| 253 | `expanded_lines(record, indentation, depth, active, lines)` |
| 286 | `encode_entry_readable(entry, details, include_timestamp)` |
| 330 | `encode_entry_legacy_jsonl(entry, include_timestamp)` |
| 348 | `encode_entry(entry, logger)` |
| 370 | `Logger:_should_log(level)` |
| 379 | `warn_io_failure(logger, detail)` |
| 398 | `schedule_io_retry(logger, detail)` |
| 406 | `Logger:flush()` |
| 458 | `inherited_options(logger)` |
| 471 | `full_log_path(module_name)` |
| 475 | `subsystem_log_path(module_name, subsystem_name)` |
| 482 | `mirrored_loggers(logger)` |
| 500 | `Logger:_append(entry)` |
| 507 | `Logger:_log(level, message, data)` |
| 545 | `arguments_and_data(logger, ...)` |
| 553 | `Logger:debug(...)` |
| 554 | `Logger:info(...)` |
| 555 | `Logger:warn(...)` |
| 556 | `Logger:error(...)` |
| 559 | `Logger:shouldLog(level)` |
| 560 | `Logger:addEntry(level, message, data)` |
| 562 | `Logger:debug_data(message, data)` |
| 566 | `Logger:info_data(message, data)` |
| 570 | `Logger:warn_data(message, data)` |
| 574 | `Logger:error_data(message, data)` |
| 578 | `Logger:forceFlush()` |
| 586 | `Logger:set_min_level(level)` |
| 594 | `cache_key(module_name, scope, path, subsystem_name)` |
| 599 | `make_logger(module_name, scope, file_path, options, subsystem_name)` |
| 632 | `module_name_of(name)` |
| 636 | `SharedLogger.register(module_name, options)` |
| 644 | `Logger:register_subsystem(subsystem_name, options)` |
| 654 | `SharedLogger.register_subsystem(module_name, subsystem_name, options)` |
| 663 | `Logger:for_safe_secret(safe_secret, options)` |
| 680 | `resolve_safe_player_secret(player_id)` |
| 700 | `Logger:for_player(player_id, options)` |
| 709 | `Logger:for_area(area_id, options)` |
| 719 | `SharedLogger.configure(options)` |
| 764 | `SharedLogger.flush_all()` |
| 775 | `legacy_file_path(path)` |
| 802 | `SharedLogger.createLogger(config)` |
| 819 | `__call(_, config)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/libs/json`, `scripts/ezlibs-scripts/urlencode`, `scripts/logger/logger`

Net event subscriptions: `player_join`, `tick`

Net API references: `get_player_secret`, `on`

> Static source scan: 854 lines, SHA-256 prefix `a13b4c8ba8701c3f`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
