# 📄 `scripts/ezlibs-scripts/ezmapinstance.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../ezlibs-scripts/ezmapinstance.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 62 | `error_handler()` |
| 65 | `EzMapInstance.set_error_handler(handler)` |
| 69 | `safe_emit(emitter, ...)` |
| 78 | `emit_event(record, event, ...)` |
| 85 | `valid_id(value)` |
| 89 | `copy_array(values)` |
| 99 | `area_id_is_listed(area_id)` |
| 118 | `find_available_id(preferred_id)` |
| 131 | `forget_player(instance_id, player_id)` |
| 141 | `record_mt:on(event, callback)` |
| 146 | `record_mt:once(event, callback)` |
| 151 | `record_mt:on_any(callback)` |
| 156 | `record_mt:on_any_once(callback)` |
| 161 | `record_mt:off(event, callback)` |
| 166 | `record_mt:off_any(callback)` |
| 172 | `record_mt:emit(event, ...)` |
| 180 | `record_mt:async_iter(event)` |
| 186 | `record_mt:async_iter_all()` |
| 195 | `EzMapInstance.on(event, callback)` |
| 200 | `EzMapInstance.once(event, callback)` |
| 205 | `EzMapInstance.on_any(callback)` |
| 210 | `EzMapInstance.on_any_once(callback)` |
| 215 | `EzMapInstance.off(event, callback)` |
| 220 | `EzMapInstance.off_any(callback)` |
| 226 | `EzMapInstance.emit(event, ...)` |
| 233 | `EzMapInstance.async_iter(event)` |
| 238 | `EzMapInstance.async_iter_all()` |
| 246 | `can_use_instance(player_id,session_id)` |
| 260 | `EzMapInstance.create(base_area_id, preferred_instance_id, options)` |
| 348 | `EzMapInstance.get(instance_id)` |
| 353 | `EzMapInstance.exists(instance_id)` |
| 359 | `EzMapInstance.is_valid(instance_id)` |
| 371 | `EzMapInstance.get_for_player(player_id)` |
| 380 | `EzMapInstance.list()` |
| 390 | `EzMapInstance.set_host(instance_id, player_id)` |
| 407 | `EzMapInstance.get_host(instance_id)` |
| 412 | `EzMapInstance.is_host(instance_id, player_id)` |
| 419 | `EzMapInstance.register_player(instance_id, player_id)` |
| 458 | `EzMapInstance.unregister_player(instance_id, player_id)` |
| 488 | `EzMapInstance.add_player(instance_id, player_id)` |
| 492 | `EzMapInstance.remove_player(instance_id, player_id)` |
| 500 | `EzMapInstance.transfer_player(instance_id, player_id, x, y, z, warp_in, direction)` |
| 541 | `EzMapInstance.remove(instance_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-scripts/ezlobby`

No literal Net event subscriptions detected.

Net API references: `clone_area`, `list_areas`, `remove_area`, `transfer_player`

> Static source scan: 579 lines, SHA-256 prefix `63057e7c18731c3a`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
