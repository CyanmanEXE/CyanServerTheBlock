# 📄 `scripts/ezlibs-scripts/ezlobby.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../ezlibs-scripts/ezlobby.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 9 | `copy(v,seen)` |
| 16 | `snapshot(l)` |
| 23 | `emit(e,l,...)` |
| 24 | `safe(name,...)` |
| 28 | `contains(list,pid)` |
| 31 | `identity(pid)` |
| 35 | `reserve(pid,id,role)` |
| 40 | `release(pid,id)` |
| 46 | `L.get(id)` |
| 47 | `L.list(activity)` |
| 53 | `L.find(activity,key)` |
| 56 | `L.get_for_player(pid)` |
| 59 | `L.is_available(pid,opts)` |
| 85 | `L.create(activity,opts)` |
| 106 | `changed(l)` |
| 110 | `L.join_many(id,ids,opts)` |
| 134 | `L.join(id,pid,opts)` |
| 135 | `L.spectate(id,pid)` |
| 144 | `L.set_ready(id,pid,ready)` |
| 150 | `L.set_settings(id,host,settings)` |
| 158 | `L.finish(id,reason)` |
| 167 | `L.cancel(id,host)` |
| 174 | `L.leave(id,pid,reason)` |
| 193 | `L.set_host(id,host,target)` |
| 203 | `L.kick(id,host,target)` |
| 208 | `L.begin(id,host,opts)` |
| 232 | `L.commit(id,instance_id)` |
| 239 | `L.rollback(id,reason)` |
| 245 | `L.on_tick(dt)` |
| 251 | `L.handle_disconnect(pid)` |
| 259 | `L.handle_transfer(pid)` |
| 263 | `L.install()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-scripts/ezemitter`, `scripts/ezlibs-scripts/ezparty`, `scripts/ezlibs-scripts/ezmapinstance`

Net event subscriptions: `tick`, `player_disconnect`, `player_area_transfer`

Net API references: `on`

> Static source scan: 271 lines, SHA-256 prefix `3d9a0236cda9e987`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
