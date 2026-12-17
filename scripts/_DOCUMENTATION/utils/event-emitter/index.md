# 📄 `scripts/utils/event-emitter.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../utils/event-emitter.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 8 | `EventEmitter.new()` |
| 21 | `EventEmitter:on(event, callback)` |
| 32 | `EventEmitter:once(event, callback)` |
| 43 | `EventEmitter:on_any(callback)` |
| 51 | `EventEmitter:on_any_once(callback)` |
| 59 | `EventEmitter:emit(event, ...)` |
| 98 | `EventEmitter:emit_safe(event, ...)` |
| 102 | `run(callback, any)` |
| 114 | `copy(list)` |
| 133 | `EventEmitter:remove_listener(event, callback)` |
| 151 | `EventEmitter:remove_on_any_listener(callback)` |
| 165 | `EventEmitter:async_iter(event)` |
| 175 | `on_event(...)` |
| 207 | `EventEmitter:async_iter_all()` |
| 216 | `on_any(event, ...)` |
| 247 | `EventEmitter:_notify_iterators(event, ...)` |
| 271 | `EventEmitter:destroy()` |

## 🔗 Dependencies and runtime integration

No literal `require` imports detected.

No literal Net event subscriptions detected.

No direct Net API references detected.

> Static source scan: 303 lines, SHA-256 prefix `796caa6a09d9fa82`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
