# 📄 `scripts/activityAPI/lobby.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../activityAPI/internal/lobby.lua)

## Encounter dispatch and asset hints

Use `EzLobby.initiate_encounter(player_id, package_path, data, opts)` for
every package-backed battle. `opts.native = true` selects the native Net
method; otherwise the Async promise is returned as the second result.
Pass `opts.session = {activity = activity, lobby_id = id}` for activity-owned
battles. The optional synchronous `opts.prepare` runs after the asset is
requested and before the final authority check and battle initiation.

The selected package is provided once per dispatch:

```lua
local Enums = require("scripts/libs/enums")
Net.provide_asset_for_player(player_id, package_path, {
    Enums.AssetType.DATA,
    Enums.PackageType.ENCOUNTER,
})
```

Callers must not repeat this per-player provision. A thrown provisioning
error or explicit false cancels the launch before game-specific preparation.
Successful provision requests delivery, not a client acknowledgement.
Native PvP uses `EzLobby.initiate_pvp` and has no package hint. Area preloading
is independent of the per-player request.

## Source-declared functions

| Line | Signature |
|---:|---|
| 13 | `copy(v,seen)` |
| 20 | `snapshot(l)` |
| 27 | `emit(e,l,...)` |
| 28 | `safe(name,...)` |
| 32 | `contains(list,pid)` |
| 35 | `identity(pid)` |
| 39 | `reserve(pid,id,role)` |
| 44 | `release(pid,id)` |
| 50 | `L.get(id)` |
| 51 | `L.list(activity)` |
| 57 | `L.find(activity,key)` |
| 60 | `L.get_for_player(pid)` |
| 65 | `L.can_switch_waiting(pid,activity)` |
| 70 | `L._detach_waiting_for_activity(pid,activity)` |
| 75 | `L.is_available(pid,opts)` |
| 101 | `L.create(activity,opts)` |
| 126 | `changed(l)` |
| 133 | `L.get_compatible_party(pid,activity)` |
| 140 | `L.can_enter(pid,activity,opts)` |
| 162 | `admission(l,pid,opts,role)` |
| 175 | `detach_previous(l,pid,notices)` |
| 181 | `L.join_many(id,ids,opts)` |
| 210 | `L.join(id,pid,opts)` |
| 212 | `L.open(activity,ids,lobby_options,join_options)` |
| 224 | `L.start_solo(activity,pid,opts)` |
| 241 | `L.spectate(id,pid,opts)` |
| 253 | `L.owns(pid,id,activity,role,state)` |
| 263 | `L.can_use_instance(pid,id)` |
| 268 | `L.can_dispatch(pid,id,activity)` |
| 277 | `L.can_start_battle(pid,session)` |
| 285 | `L.can_start_battles(ids,session)` |
| 303 | `L.wait_for_battle(ids,session,seconds)` |
| 320 | `dispatch(ids,session,prepare,fn,...)` |
| 342 | `L.initiate_encounter(pid,path,data,opts)` |
| 368 | `L.initiate_pvp(a,b,opts)` |
| 376 | `L.set_ready(id,pid,ready)` |
| 382 | `L.set_settings(id,host,settings)` |
| 390 | `L.finish(id,reason)` |
| 399 | `L.cancel(id,host)` |
| 406 | `detach_lobby_member(id,pid,reason)` |
| 428 | `L.leave(id,pid,reason)` |
| 434 | `L.set_host(id,host,target)` |
| 444 | `L.kick(id,host,target)` |
| 451 | `L.prune_waiting(id)` |
| 465 | `L.begin(id,host,opts)` |
| 497 | `L.commit(id,instance_id)` |
| 517 | `L.rollback(id,reason)` |
| 524 | `L.on_tick(dt)` |
| 530 | `L.handle_disconnect(pid)` |
| 538 | `L.handle_transfer(pid)` |
| 542 | `L.install()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/activityAPI/internal/emitter`, `scripts/libs/enums`

Net event subscriptions: `tick`, `player_disconnect`, `player_area_transfer`

Net API references: `on`, `provide_asset_for_player`

> Static source scan: 552 lines, SHA-256 prefix `b4106b32df3f4663`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
