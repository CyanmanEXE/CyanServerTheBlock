# Universal Party & Activity API
For the Internal Test Server (ONB Lua 5.2-compatible syntax). This is an original shared implementation based on the existing server architecture and the lobby/recovery design patterns reviewed in MonopolyEXE. It does not require that repository or copy its code.

## Choosing the correct abstraction

| Module | Owns | Does not own |
|---|---|---|
| `ezparty.lua` | Social membership, invitations, persistent-in-process party ID, leader, online/offline seat, public/private visibility | Match state, player transfers, UI |
| `ezlobby.lua` | Activity registration, participants/spectators, ready flags, settings, cross-activity reservation, launch lifecycle | Battle state, map cloning, scoring, UI |
| `ezmapinstance.lua` | Cloned areas, physical instance membership, map host and lifecycle | Social party membership, game rules |
| Game module | Activity-specific rules, prompts, transfer/return policy, battle/camera/UI cleanup | Shared social and pending registration state |

Require the canonical modules, not an old game-local party module:
```lua
local Party = require("scripts/ezlibs-scripts/ezparty")
local Lobby = require("scripts/ezlibs-scripts/ezlobby")
local Map = require("scripts/ezlibs-scripts/ezmapinstance")
```
The ezlibs main dispatcher calls `Lobby.install()` once. Standalone tournament initialization also calls it safely. It installs Party's lifecycle handlers and Lobby's lifecycle handlers idempotently. Do not create duplicate tick/disconnect handlers or manually tick the service in production. In isolated mocks, use the explicit `on_tick(dt)`, `handle_disconnect(pid)`, `handle_join(pid)` (Party) and `handle_transfer(pid)` (Lobby) hooks without installing.

**Conventions:** creators and lookups return a detached snapshot or nil; fallible creation/begin/admission methods return nil/false and an error message. Boolean mutations return true/false, optional error. IDs are opaque strings. Store IDs, not mutable records. Query again after an async operation. Pass authenticated player IDs from engine events; never treat a client-supplied ID as authority. Modules are for trusted server Lua, not remotely callable RPCs. All times are seconds of server tick delta. No persistence across server restart. Do not store secrets in settings, metadata, UI, or event payloads.

## Map-facing recruitment

Use `scripts/ezlibs-scripts/ezparty-interactions` for optional map-wide actor
recruitment, gate-linked regional actor/tile recruitment, NPC dialogue events, recruitment
boards and the live MenuAPI browser. All four entry points mutate the same EzParty service;
none creates an activity lobby automatically. See [PARTY_INTERACTIONS.md](PARTY_INTERACTIONS.md)
for Tiled setup, API examples, routing and the deployment checklist.

## EzParty

A party may have one member and survives normal area changes and game completion. Default capacity 4, privacy private, invitations 30 seconds, reconnect reserve 60 seconds. A player must voluntarily leave an existing party before joining another. Only the leader recruits or changes management settings. Party IDs remain constant for their lifetime, including leader changes. A member's slot stays constant through reconnection; IDs are process-local, not save-file IDs. Offline members count against capacity until expiration or kick. Social membership does not grant a game seat. Parties carry an immutable `activity` tag (default `social`) and optional `mission_area_id` for `nebulous-liberations`. Activity-specific recruitment filters these tags; generic social parties remain usable by explicit launch APIs. Tournament and FootBomb registrations use their existing activity-keyed EzLobby records.

### Quick start
```lua
local party, err = Party.create(leader_id, { max_members = 4 })
if not party then return false, err end
local invite, err = Party.invite(leader_id, recruit_id, { seconds = 30, area_id = "default" })
if not invite then return false, err end
-- At the recruit's confirmation, reuse the EXACT token captured before awaiting.
local joined, err = Party.accept(recruit_id, invite.id)
if not joined then return false, err end
for _, member in ipairs(joined.members) do
    if member.online then print(member.player_id) end
end
```
`invite` also creates a solo party if the sender isn't in one. Never call accept with a requester ID; use the invitation ID. Invitation area scope checks both endpoints on invitation and acceptance; transfer invalidates scoped invitations. Wrong recipient, expired, cancelled, full, or wrong leader cannot admit a member. Unscoped invitations can be used by other scripted recruitment systems.
The optional `recruitment_region_id` (nonempty string, requires area_id) is
opaque invitation metadata. The shared interactions service applies region
geometry when issuing, displaying, and accepting regional invitations.
EzParty itself remains independent of maps and geometry; trusted scripts
calling its low-level API directly own any additional spatial constraints.

### Reference

| Method | Returns / purpose |
|---|---|
| `create(leader, opts?)` | party, error. Options: max_members integer 1–64, visibility private/public, reconnect_seconds 0–600, activity string, mission_area_id optional Liberation destination. |
| `get(party_id)` | snapshot or nil |
| `get_for_player(player_id)` | snapshot or nil (offline previous ID can be retained until reconnect) |
| `get_members(party_id)` | copied member array (empty if unknown) |
| `list(visibility?, activity?)` | copied snapshots, optionally filtered by public/private and activity |
| `is_leader(pid)`, `same_party(a,b)` | bool |
| `invite(from,to,opts?)` | invite snapshot, error; seconds 0–600 exclusive of 0, area_id optional, party_options used on implicit creation |
| `get_invite(from,to)` | current, unexpired invitation or nil |
| `list_invites()` | all current invitation snapshots (server-only) |
| `accept(recipient,invite_id)` | party snapshot, error |
| `decline(recipient,invite_id)` | bool, error |
| `cancel_invite(sender,invite_id)` | bool, error |
| `join(pid,party_id)` | party, error; public parties only |
| `leave(pid)` | bool, error; disband when last seat removed |
| `kick(leader,target)` | bool, error |
| `set_leader(leader,target)` | bool, error; target must be online member |
| `set_visibility(leader,"public"/"private")` | bool, error |
| `disband(leader)` | bool, error |

Party snapshot:
```lua
{
  id="party_1", leader_id="connection-id", visibility="private",
  max_members=4, revision=3,
  members={{player_id="connection-id", online=true, slot=1},
           {player_id="previous-connection-id", online=false, slot=2}}
}
```
Revision changes on roster, leader and online status changes, so it can invalidate an asynchronous ready check. Visibility does not change the roster. No private recovery identity is returned. Invitation snapshot fields: id, party_id, from, to, expires_in, area_id.

### Events
Subscribe with `Party.events:on(name, function(...) ... end)`. Remove with `Party.events:remove_listener(name, fn)`. Events are synchronous after state changes; isolate listener failures and keep handlers lightweight. Use captured IDs and query current state in deferred callbacks.

- created(party_id, snapshot)
- updated(party_id, snapshot)
- member_joined(party_id, snapshot, pid)
- member_left(party_id, snapshot, pid, reason)
- leader_changed(party_id, snapshot, new_id, old_id)
- member_offline(party_id, snapshot, previous_pid)
- member_reconnected(party_id, snapshot, new_pid, previous_pid)
- disbanded(party_id, snapshot, reason)
- invite_created(invite_snapshot)
- invite_removed(invite_id, reason, sender, recipient)

On disconnect the service uses the private identity captured when the member joined, never fetching it for a disconnected player. If identity was unavailable or grace is zero, the social member leaves immediately. Otherwise it reserves the seat, elects the first remaining online member, and lets a new connection with matching private identity reclaim its slot. Leader does not automatically revert on reconnect. Active game state is intentionally not restored by social reconnection.

## EzLobby / activity sessions

Lifecycle:
```
create -> open -> begin -> launching -> commit -> active -> finish -> closed
                    ^       |
                    |rollback
                    +-------+
open -> cancel / timeout / empty -> closed
```
A connection can occupy **one** activity seat or spectator reservation at any time, even while waiting. A social party may span activities but a matchmaking lobby may not double-book a player. If private identity is available, simultaneous connections with that same identity cannot reserve separate seats. Admission rejects existing instance membership and battles; optionally check native widgets and managed input ownership. `area_id` constrains waiting registration and launch; it does not constrain active game transfers. Returning to a different map is not, by itself, an active session's teardown event.

### Minimal example: two consenting Navis
```lua
local l, why = Lobby.create("my-game", {
    key = "board-7", min_players = 2, max_players = 2,
    area_id = "default", timeout_seconds = 60,
    settings = { rounds = 3 },
})
if not l then return false, why end
local ok, why = Lobby.join_many(l.id, { host, guest })
if not ok then Lobby.finish(l.id, "admission_failed"); return false, why end

-- From each player's authenticated ready action:
Lobby.set_ready(l.id, host, true)
Lobby.set_ready(l.id, guest, true)

local roster, why = Lobby.begin(l.id, host, { check_widget = true })
if not roster then Lobby.finish(l.id, "launch_rejected"); return false, why end

local instance, why = Map.create("arena-template", "arena_" .. l.id, {
    lobby_id = roster.id, party_id = roster.party_id,
    host_id = roster.host_id, player_ids = roster.player_ids,
    metadata = { game = "my-game" },
})
if not instance then Lobby.finish(l.id, "clone_failed"); return false, why end
if not Lobby.commit(l.id, instance.id) then
    Map.remove(instance.id)
    return false, "Could not commit lobby"
end

-- Game code: validate all spawn positions, transfer, then wait for actual
-- area arrival events before starting gameplay. On partial failure, return
-- transferred players, wait until the map is empty, and remove it.
-- During normal exit: Map.unregister_player(instance.id, pid) AFTER the
-- player has left the game map/has disconnected. At end Map.remove(instance.id).
-- Map.remove automatically closes its owning lobby.
```
Never call `finish` merely because a menu closed. A ready check is consent to a specific set of settings and roster. Default roster changes reset all readiness; setting new settings always resets readiness. If a host creates a two-player challenge and a guest directly consents to those fixed settings, use reset_ready=false and join with ready=true (FootBomb). Registration without explicit ready is available for event queues via require_ready=false. No ready bypass on a normal ready-checked lobby.

### Options and reference

| `create(activity, opts)` option | Default / meaning |
|---|---|
| key | optional unique key within this activity (referee/board) |
| party_id | optional existing social party ID; provenance only |
| party_revision | optional exact social revision + leader validation at begin |
| area_id | optional waiting area constraint |
| min_players / max_players | 1 / 4; 0 min allowed for NPC-only tournament, max 64 |
| require_ready | true |
| reset_ready | true on roster change; false only with explicit consent to fixed rules |
| allow_spectators | false |
| persistent | false; open lobby with no remaining players closes unless persistent |
| timeout_seconds | nil; if set, expires waiting lobby when timer runs out |
| cancel_on_leave | false; true cancels whole open lobby when participant leaves |
| release_key_on_commit | false; true frees named waiting key for another private match |
| settings | detached table of game-specific values |

| Method | Returns / purpose |
|---|---|
| `create(activity, opts?)` | snapshot, error |
| `get(id)`, `find(activity,key)`, `list(activity?)` | snapshots |
| `get_for_player(pid)` | snapshot, role ("player"/"spectator") or nil |
| `is_available(pid, opts?)` | bool, error; opts.lobby_id allows checking same reservation, opts.area_id, opts.check_widget |
| `join(id,pid,opts?)` | bool, error; opts.ready, opts.check_widget |
| `join_many(id,{pid,...},opts?)` | atomic all-or-none registration |
| `spectate(id,pid)` | bool, error; only open/active spectatable lobby |
| `set_ready(id,pid,bool)` | bool, error; open participant |
| `set_settings(id,host,table)` | bool, error; host only |
| `set_host(id,current_host,target)` | bool, error; open/active participant |
| `kick(id,host,target)` | bool, error; open host only |
| `leave(id,pid,reason?)` | release an individual reservation after departure/forfeit; does not transfer |
| `cancel(id,host)` | host-only open cancellation |
| `begin(id,host,opts?)` | immutable-by-convention copied roster, error; transitions to launching once |
| `commit(id,instance_id?)` | bool, error; activates session |
| `rollback(id,reason?)` | bool, error; launching -> open after safe failed setup, keeps valid reservations |
| `finish(id,reason?)` | bool, error; releases entire reservation |

`begin(..., {system=true})` is trusted scheduler-only authority, used by tournaments. It bypasses host identity check, not validation. Don't use it for ordinary player commands. `check_widget=true` opts into optional widget/control checks; when responding to a native dialogue the engine can still report a widget during its callback, so do preflight before opening the prompt and use final area/battle/ownership check after consent.

Lobby snapshots include id, activity, key, state, host_id, party_id, player_ids (array), spectator_ids (array), ready (pid to bool), settings, revision, min_players, max_players, area_id, instance_id. Settings and arrays are copied; never modify them to register or ready a player.

Lobby event first arguments always (lobby_id, snapshot), then:
created; members_joined(ids); spectator_joined(pid); member_left(pid,reason); spectator_left(pid,reason); host_changed(new,old); settings_changed; ready_changed(pid,ready); launching; started; rollback(reason); closed(reason). Note the launch snapshot is frozen by convention, not a read-only Lua table. Game roster is independent from the live lobby after begin.

## EzMapInstance handoff

For a single cloned activity, supply lobby_id and party_id from the launching snapshot; creation rejects mismatched host/roster. Admission and instance membership are verified on transfer and registration. On actual departure, unregister releases the player's owning lobby seat; removing the instance releases the entire owning lobby. No other plugin may unregister a foreign game's record. Map registry continues to support standalone areas without an owning lobby; they cannot steal membership from another record.

For a multi-map activity (Runner), use **session_id**, not lobby_id, on each floor. A session_id is a non-owning association: the same player's membership can move between records sharing that session_id; removing a floor never ends the run. Runner ends the lobby in its stop/failure paths. Do not use session_id as an arbitrary tag to bypass validation. When caller code uses Map.transfer_player, it must still confirm arrival. Native successful return/nil is accepted request, not a transfer completion notification.

## Actual migrations

- **Liberations:** old party module removed. Actor and tile party recruitment are now delegated to the shared ezparty-interactions service; the gate can enable an entire map or reference a Party Area Trigger. Waiting/Respawn Area no longer automatically enables recruitment. Tokenized area/region-scoped invites, private emotes, discovery and acceptance use EzParty. Party leader selects mission; existing native confirmation for every other online member (30 seconds). Solo launches directly. All party members must be in source area, available, not battling/occupied, and within 4-member mission hard cap; cloned spawn chain must have enough distinct points. No automatic truncation or stacking. Outgoing transfers/cleanup release lobby, not social party. Pending inbound transfer timeout 60 seconds. Existing mission selector, gates, abilities, HP, map configs and return rules remain.
- **FootBomb:** removed State.waiting_matches and fabricated metadata.party. Public lobby keyed by area plus referee object ID, 2 players, 120 seconds, host cancellation in existing referee menu, leave map/disconnect clears waiting seat. VS NPC uses solo reservation. Fixed host rules; guest confirms; clone per actual match, wait for arrivals. Private active matches release waiting key immediately so another match can queue at same referee. Mid-match departure ends the two-player game and returns remaining player (no state restoration).
- **Tournament:** removed duplicated pending queue players/host/spectator indexes. Board stores authored config and lobby_id; shared registration is independent per board. Eight seats; NPC fill and NPC-only scheduled runs retained. Hosted start, schedule, registration windows, UI, bracket and result logic retained. Game State owns bracket participant records, admits humans/spectators only through the recorded lobby, and cleans active reservation on completion/orphan removal. Public manager get_queue now returns config snapshot with .lobby, not old mutable roster fields.
- **Runner:** remains solo, not silently turns into co-op. Shared activity reservation starts before async setup, remains during all floors and releases on stop or setup failure. Floor records refer to same non-owning session_id.
- **Other libraries:** no party import left from old path, no globals/forwarder. No change to MenuAPI/9-slice, InputAPI, ezmemory, NPC, or encounter public APIs. Current source copies of the two relevant readmes are updated; generated historical documentation snapshots may still describe earlier implementations.

## Recovery policy & deferred work
Social seats reconnect within 60s when stable identity is available. Waiting game reservations clear on disconnect/area exit. Active game disconnect continues to be owned by each game: Liberation detaches mission member safely; FootBomb ends and returns opponent; tournament existing disconnect/forfeit flow; Runner stops. There is no automatic active-game battle/camera/turn restoration, nor restart persistence. Implement per-game suspended state and resume tests BEFORE enabling that. Keep identity private. Universal menu deliberately deferred; new event APIs and defensive snapshots can power it later. MonopolyEXE is a reviewed external reference, not part of this server source or included in this patch.
