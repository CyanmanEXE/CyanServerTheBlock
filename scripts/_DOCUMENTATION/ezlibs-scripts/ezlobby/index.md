# 📄 `scripts/ezlibs-scripts/ezlobby.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../ezlibs-scripts/ezlobby.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 11 | `copy(v,seen)` |
| 18 | `snapshot(l)` |
| 25 | `emit(e,l,...)` |
| 26 | `safe(name,...)` |
| 30 | `contains(list,pid)` |
| 33 | `identity(pid)` |
| 37 | `reserve(pid,id,role)` |
| 42 | `release(pid,id)` |
| 48 | `L.get(id)` |
| 49 | `L.list(activity)` |
| 55 | `L.find(activity,key)` |
| 58 | `L.get_for_player(pid)` |
| 63 | `L.can_switch_waiting(pid,activity)` |
| 68 | `L._detach_waiting_for_activity(pid,activity)` |
| 73 | `L.is_available(pid,opts)` |
| 99 | `L.create(activity,opts)` |
| 124 | `changed(l)` |
| 131 | `L.get_compatible_party(pid,activity)` |
| 138 | `L.can_enter(pid,activity,opts)` |
| 160 | `admission(l,pid,opts,role)` |
| 173 | `detach_previous(l,pid,notices)` |
| 179 | `L.join_many(id,ids,opts)` |
| 208 | `L.join(id,pid,opts)` |
| 210 | `L.open(activity,ids,lobby_options,join_options)` |
| 222 | `L.start_solo(activity,pid,opts)` |
| 239 | `L.spectate(id,pid,opts)` |
| 251 | `L.owns(pid,id,activity,role,state)` |
| 261 | `L.can_use_instance(pid,id)` |
| 266 | `L.can_dispatch(pid,id,activity)` |
| 275 | `L.can_start_battle(pid,session)` |
| 283 | `L.can_start_battles(ids,session)` |
| 301 | `L.wait_for_battle(ids,session,seconds)` |
| 318 | `dispatch(ids,session,prepare,fn,...)` |
| 338 | `L.initiate_encounter(pid,path,data,opts)` |
| 345 | `L.initiate_pvp(a,b,opts)` |
| 353 | `L.set_ready(id,pid,ready)` |
| 359 | `L.set_settings(id,host,settings)` |
| 367 | `L.finish(id,reason)` |
| 376 | `L.cancel(id,host)` |
| 383 | `detach_lobby_member(id,pid,reason)` |
| 405 | `L.leave(id,pid,reason)` |
| 411 | `L.set_host(id,host,target)` |
| 421 | `L.kick(id,host,target)` |
| 428 | `L.prune_waiting(id)` |
| 442 | `L.begin(id,host,opts)` |
| 474 | `L.commit(id,instance_id)` |
| 494 | `L.rollback(id,reason)` |
| 501 | `L.on_tick(dt)` |
| 507 | `L.handle_disconnect(pid)` |
| 515 | `L.handle_transfer(pid)` |
| 519 | `L.install()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-scripts/ezemitter`, `scripts/ezlibs-scripts/ezparty`, `scripts/ezlibs-scripts/ezmapinstance`

Net event subscriptions: `tick`, `player_disconnect`, `player_area_transfer`

Net API references: `on`

> Static source scan: 313 lines, SHA-256 prefix `eed1bb20b04d719e`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
