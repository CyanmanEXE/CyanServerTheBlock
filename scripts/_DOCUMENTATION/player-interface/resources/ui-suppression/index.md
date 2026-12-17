# 📄 `scripts/player-interface/resources/ui-suppression.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../player-interface/resources/ui-suppression.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 6 | `state_for(store, pid)` |
| 10 | `net_call(name, pid)` |
| 17 | `acquire_engine(store, pid, owner, kind, fn_name)` |
| 30 | `M.acquire_engine_hud(pid, owner)` |
| 35 | `M.acquire_input_lock(pid, owner)` |
| 38 | `M.register_handler(name, handler)` |
| 42 | `M.acquire_element(pid, name, owner, options)` |
| 52 | `M.release(h)` |
| 88 | `M.register_profile(name, entries)` |
| 92 | `M.acquire_profile(pid, name, owner, options)` |
| 109 | `M.release_profile(b)` |
| 116 | `M.cleanup_player(pid)` |
| 121 | `M.get_debug_state(pid)` |
| 122 | `summary(s)` |

## 🔗 Dependencies and runtime integration

No literal `require` imports detected.

No literal Net event subscriptions detected.

Net API references: `toggle_player_hud`

> Static source scan: 128 lines, SHA-256 prefix `b1f0e2efffc89d22`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
