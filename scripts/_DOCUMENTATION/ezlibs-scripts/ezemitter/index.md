# 📄 `scripts/ezlibs-scripts/ezemitter.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../ezlibs-scripts/ezemitter.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 18 | `EventEmitter.new()` |
| 34 | `EventEmitter:set_error_handler(fn)` |
| 40 | `EventEmitter:_call(callback, ...)` |
| 56 | `EventEmitter:on(event, callback)` |
| 64 | `EventEmitter:once(event, callback)` |
| 72 | `EventEmitter:on_any(callback)` |
| 79 | `EventEmitter:on_any_once(callback)` |
| 86 | `snapshot(list)` |
| 93 | `EventEmitter:emit(event, ...)` |
| 128 | `EventEmitter:remove_listener(event, callback)` |
| 132 | `prune(list)` |
| 150 | `EventEmitter:remove_on_any_listener(callback)` |
| 161 | `EventEmitter:remove_all_listeners(event)` |
| 176 | `EventEmitter:has_listeners(event)` |
| 187 | `EventEmitter:listener_count(event)` |
| 203 | `make_iterator_state()` |
| 207 | `iterator_next(state)` |
| 218 | `EventEmitter:async_iter(event)` |
| 225 | `on_event(...)` |
| 242 | `close_fn()` |
| 265 | `EventEmitter:async_iter_all()` |
| 271 | `on_any(event, ...)` |
| 286 | `close_fn()` |
| 306 | `EventEmitter:destroy()` |

## 🔗 Dependencies and runtime integration

No literal `require` imports detected.

No literal Net event subscriptions detected.

No direct Net API references detected.

> Static source scan: 337 lines, SHA-256 prefix `21cd7063ac00712f`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
