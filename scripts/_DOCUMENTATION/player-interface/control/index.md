# 📄 `scripts/player-interface/control.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../player-interface/control.lua)

The exclusive presentation helper `begin_screen_takeover` synchronously closes replaceable UI roots and descendants while bridging capture/HUD ownership. `is_screen_exclusive` allows overlay-only interfaces to reject new content during that lifetime. See [API reference](../API_REFERENCE.md#exclusive-screen-handoff).

## Source-declared functions

| Line | Signature |
|---:|---|
| 24 | `lifecycle(kind,message,data)` |
| 47 | `report(where, err)` |
| 50 | `top(state)` |
| 56 | `focused(state)` |
| 60 | `safe_callback(session, callback, label, ...)` |
| 68 | `release_or_queue(pid, handle, label)` |
| 80 | `M.retry_cleanup(pid)` |
| 101 | `resource_for(pid, owner, create)` |
| 113 | `prune_resource(pid, owner)` |
| 119 | `acquire_resource(pid, owner, field, fn)` |
| 130 | `release_resource(pid,owner,field)` |
| 145 | `M.acquire_capture(pid,owner)` |
| 150 | `M.release_capture(pid,owner)` |
| 155 | `M.has_capture(pid,owner)` |
| 159 | `M.suppress_hud(pid,owner)` |
| 164 | `M.restore_hud(pid,owner)` |
| 170 | `M.begin_capture_scope(pid,owner,options)` |
| 179 | `scope:close()` |
| 189 | `state_for(pid)` |
| 207 | `sync_focus(state)` |
| 273 | `detach_state(state)` |
| 290 | `attach_events(state)` |
| 293 | `dispatch(kind,ev)` |
| 331 | `Session:is_alive()` |
| 332 | `Session:is_current()` |
| 336 | `Session:input()` |
| 339 | `Session:poll(actions)` |
| 355 | `Session:on_pressed(action,fn)` |
| 362 | `Session:on_repeat(action,fn)` |
| 369 | `Session:on_released(action,fn)` |
| 378 | `Session:guard_input(seconds, actions)` |
| 392 | `Session:begin_native_handoff(options)` |
| 399 | `handoff:resume()` |
| 411 | `Session:set_repeat_delays(first,interval)` |
| 418 | `Session:on_close(fn)` |
| 423 | `Session:on_error(fn)` |
| 428 | `Session:on_suspend(fn)` |
| 433 | `Session:on_resume(fn)` |
| 438 | `Session:yield_to_native_ui()` |
| 443 | `Session:resume_buttons()` |
| 449 | `Session:suspend_buttons()` |
| 450 | `Session:child(opts)` |
| 455 | `restore_camera(lease)` |
| 467 | `Session:close(reason)` |
| 509 | `rollback_state(state)` |
| 512 | `M.begin(pid,options)` |
| 609 | `M.is_screen_exclusive(pid)` |
| 615 | `M.begin_screen_takeover(pid,owner,reason)` |
| 663 | `Session:camera()` |
| 667 | `call(name,...)` |
| 674 | `api:move_to(x,y,z)` |
| 675 | `api:slide_to(x,y,z,duration)` |
| 676 | `api:follow_player()` |
| 684 | `M.get_active(pid)` |
| 685 | `M.get_debug_state(pid)` |
| 704 | `M.cleanup_player(pid)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/player-interface/input/api`, `scripts/player-interface/resources/ui-suppression`, `scripts/player-interface/camera-focus`

Net event subscriptions: `player_disconnect`, `tick`

Net API references: `on`

> Static source scan: 736 lines, SHA-256 prefix `a8c3e2a4860c5f2d`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
