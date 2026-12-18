# 📄 `scripts/ezlibs-scripts/ezparty.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../ezlibs-scripts/ezparty.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 8 | `id(prefix)` |
| 9 | `copy_members(p)` |
| 14 | `snapshot(p)` |
| 19 | `safe_net(name,...)` |
| 24 | `live(pid)` |
| 27 | `secret(pid)` |
| 31 | `member(p,pid)` |
| 34 | `emit(event,p,...)` |
| 37 | `cancel_invite(i,reason)` |
| 44 | `cancel_where(predicate,reason)` |
| 49 | `invite_view(i)` |
| 53 | `attach(p,pid,s)` |
| 62 | `elect(p)` |
| 70 | `detach_member(p,pid,reason)` |
| 86 | `remove_member(p,pid,reason)` |
| 94 | `P._identity_available(pid)` |
| 101 | `lobby_service()` |
| 102 | `entering(pid,activity,opts)` |
| 111 | `P.can_enter_activity(pid,activity,opts)` |
| 121 | `P._detach_for_activity(pid,activity,linked_party_id)` |
| 127 | `P.get(party_id)` |
| 128 | `P.list(visibility, activity)` |
| 134 | `P.get_for_player(pid)` |
| 135 | `P.get_members(party_id)` |
| 136 | `P.is_leader(pid)` |
| 140 | `P.same_party(a,b)` |
| 141 | `P.create(leader,opts)` |
| 166 | `P.set_visibility(leader,visibility)` |
| 174 | `can_enter(p,pid)` |
| 185 | `join(p,pid,s,old,accepted)` |
| 196 | `P.join(pid,party_id)` |
| 202 | `P.invite(from,to,opts)` |
| 246 | `P.get_invite(from,to)` |
| 251 | `P.list_invites()` |
| 256 | `P.accept(pid,invite_id)` |
| 267 | `P.decline(pid,invite_id)` |
| 272 | `P.cancel_invite(pid,invite_id)` |
| 277 | `P.leave(pid)` |
| 282 | `P.kick(leader,target)` |
| 287 | `P.set_leader(leader,target)` |
| 297 | `P.disband(leader)` |
| 307 | `P.handle_disconnect(pid)` |
| 319 | `P.handle_join(pid)` |
| 345 | `P.on_tick(dt)` |
| 357 | `P.install()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-scripts/ezemitter`

Net event subscriptions: `tick`, `player_disconnect`, `player_join`, `player_area_transfer`

Net API references: `on`

> Static source scan: 337 lines, SHA-256 prefix `a09d053cf72b5a28`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
