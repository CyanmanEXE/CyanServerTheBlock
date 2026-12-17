# 📄 `scripts/utils/async.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../utils/async.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 17 | `pack(...)` |
| 24 | `unpack_values(values, first, last)` |
| 28 | `is_promise(value)` |
| 37 | `Async.create_promise(executor)` |
| 50 | `resolve(...)` |
| 69 | `reject(reason)` |
| 88 | `promise:and_then(on_fulfilled, on_rejected)` |
| 125 | `Async.promisify(coroutine_or_function)` |
| 146 | `fail(reason)` |
| 155 | `step(...)` |
| 214 | `resume_wait(...)` |
| 222 | `reject_wait(reason)` |
| 246 | `Async.await(promise_or_iterator)` |
| 278 | `Async.run(main_function)` |
| 287 | `Async.create_validator(expected_values, error_message)` |

## 🔗 Dependencies and runtime integration

No literal `require` imports detected.

No literal Net event subscriptions detected.

No direct Net API references detected.

> Static source scan: 302 lines, SHA-256 prefix `1c4e5b893cf39d18`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
