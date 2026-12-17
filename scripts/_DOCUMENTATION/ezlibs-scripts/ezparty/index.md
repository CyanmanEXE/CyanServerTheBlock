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
| 70 | `P.get(party_id)` |
| 71 | `P.list(visibility)` |
| 77 | `P.get_for_player(pid)` |
| 78 | `P.get_members(party_id)` |
| 79 | `P.is_leader(pid)` |
| 83 | `P.same_party(a,b)` |
| 84 | `P.create(leader,opts)` |
| 104 | `P.set_visibility(leader,visibility)` |
| 112 | `can_enter(p,pid)` |
| 121 | `join(p,pid,s)` |
| 127 | `P.join(pid,party_id)` |
| 133 | `P.invite(from,to,opts)` |
| 164 | `P.get_invite(from,to)` |
| 169 | `P.list_invites()` |
| 174 | `P.accept(pid,invite_id)` |
| 186 | `P.decline(pid,invite_id)` |
| 191 | `P.cancel_invite(pid,invite_id)` |
| 196 | `remove_member(p,pid,reason)` |
| 210 | `P.leave(pid)` |
| 215 | `P.kick(leader,target)` |
| 220 | `P.set_leader(leader,target)` |
| 230 | `P.disband(leader)` |
| 240 | `P.handle_disconnect(pid)` |
| 252 | `P.handle_join(pid)` |
| 272 | `P.on_tick(dt)` |
| 284 | `P.install()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-scripts/ezemitter`

Net event subscriptions: `tick`, `player_disconnect`, `player_join`, `player_area_transfer`

Net API references: `on`

> Static source scan: 297 lines, SHA-256 prefix `05663added31ecb3`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
