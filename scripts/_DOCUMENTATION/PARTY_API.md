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
local Party = require("scripts/activityAPI/party")
local Lobby = require("scripts/activityAPI/lobby")
local Map = require("scripts/activityAPI/map")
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

A party may have one member and survives normal area changes and game completion. Default capacity 4, privacy private, invitations 30 seconds, reconnect reserve 60 seconds. A player can belong to only one party. Creating, joining or accepting an invitation to a **different activity tag** replaces the existing party after destination validation succeeds. Switching between parties with the same activity tag still requires leaving first (including different mission destinations under the same Liberation tag). Creating, joining or accepting also withdraws any independent waiting lobby for a different tag. Active, launching and linked readiness reservations reject admission in the core API, even if a caller bypasses the recruitment UI. A failed admission preserves the previous membership and registration. Only the leader recruits or changes management settings. Party IDs remain constant for their lifetime, including leader changes. A member's slot stays constant through reconnection; IDs are process-local, not save-file IDs. Offline members count against capacity until expiration or kick. Social membership does not grant a game seat. Parties carry an immutable `activity` tag (default `social`) and optional `mission_area_id` for `nebulous-liberations`. Activity-specific recruitment filters these tags; generic social parties remain usable by explicit launch APIs. Tournament and FootBomb registrations use their existing activity-keyed EzLobby records. Confirming a different activity moves only the consenting player; the old party retains other members, elects an online leader if needed, cancels stale invitations, and disbands when its final seat is removed. A reconnect-reserved offline seat still counts as a member.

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
`invite` also creates a solo party if the sender isn't in one or explicitly supplies a different `party_options.activity`. The sender switches on successful invitation creation; the recipient switches only on acceptance. Never call accept with a requester ID; use the invitation ID. Invitation area scope checks both endpoints on invitation and acceptance; transfer invalidates scoped invitations. Wrong recipient, expired, cancelled, full, or wrong leader cannot admit a member. Unscoped invitations can be used by other scripted recruitment systems.
The optional `recruitment_region_id` (nonempty string, requires area_id) is
opaque invitation metadata. The shared interactions service applies region
geometry when issuing, displaying, and accepting regional invitations.
EzParty itself remains independent of maps and geometry; trusted scripts
calling its low-level API directly own any additional spatial constraints.

### Reference

| Method | Returns / purpose |
|---|---|
| `create(leader, opts?)` | party, error. Options: max_members integer 1–64, visibility private/public, reconnect_seconds 0–600, activity string, mission_area_id optional Liberation destination. |
| `can_enter_activity(pid,activity,opts?)` | bool, error; checks connection, identity, activity reservation, map instance, native battle and whether joining/creating the tag is allowed. Optional area_id and check_widget apply interaction preflight; does not check destination capacity/visibility. |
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
| `kick(leader,target)` | bool, error; leader only, never self; releases the target party slot and emits member_left with reason kicked. |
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
Subscribe with `Party.events:on(name, function(...) ... end)`. Remove with `Party.events:remove_listener(name, fn)`. Events are synchronous after state changes; isolate listener failures and keep handlers lightweight. During a party switch, the new membership is indexed before the old party’s `member_left`, `leader_changed` and `disbanded` notifications (reason `activity_switched`). Use captured IDs and query current state in deferred callbacks.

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
A connection can occupy **one** activity seat or spectator reservation at any time, even while waiting. A party and lobby may coexist only when their activity tags match or when the lobby explicitly links that generic social party. This lets a Liberation party enter its mission while preventing an unrelated FootBomb or tournament membership from remaining.

Every confirmed participant admission (join, join_many) and spectator admission (spectate) automatically replaces an unrelated independent waiting registration and removes an incompatible party. The party APIs perform the inverse handoff automatically. Both services validate before modifying old membership and publish roster changes only after indexes are committed. Other players are never moved automatically; remaining party members keep their seats and leadership is transferred when necessary. An empty nonpersistent lobby closes; persistent board lobbies remain available for future registrations. Offline reserved party seats count until they expire.

Active or launching sessions, linked party readiness checks, and same-activity queues are not automatically withdrawn. An attempted switch fails without removing the old membership. Use `switch_activity=false` for automatic entry, independently validated ready checks, or scripts that must not replace anything. The Endless Runner area watcher uses this strict mode; a deliberate Runner entry uses normal switching. A successful admission is the switch point, not a later match start; if the new game's setup fails afterwards, the previous registration is not silently restored.

Admission rejects duplicate identity reservations, foreign map instances and existing native battles. Optional widget checks protect interactions before consent. The area_id constrains waiting registration and launch; it does not constrain active game transfers. Returning to a different map is not itself active gameplay cleanup.

### Authoritative activity entry and battle dispatch

Use high-level EzLobby operations instead of maintaining separate activity membership tables or cross-game exclusion lists. Game modules retain gameplay state (positions, brackets, scores, timers, results and resources); EzMapInstance retains spatial membership only.

**Solo game:** start_solo creates the lobby, optionally links a compatible party, admits the player, marks them ready, and transitions to launching. Active sessions cannot be displaced. The caller commits after game setup and finishes after cleanup.

```lua
local Lobby = require("scripts/activityAPI/lobby")
local roster, err = Lobby.start_solo("my-game", player_id, {
    link_party = true,
    lobby = {area_id = Net.get_player_area(player_id)}
})
if not roster then return false, err end

-- Set up the game or clone its map using roster.id.
-- On failure: clean up any game resources and finish the lobby.
local ok, why = Lobby.commit(roster.id)
if not ok then
    Lobby.finish(roster.id, "commit_failed") -- clean up game resources first
    return false, why
end

local session = {activity="my-game", lobby_id=roster.id}
local started, result = Lobby.initiate_encounter(
    player_id, "/server/assets/my-encounter.zip", {}, {session=session}
)
if not started then
    -- result is the reason; never award victory or consume a trigger.
    -- Restore game resources first.
    Lobby.finish(roster.id, "battle_rejected")
    return false, result
end
local stats = Async.await(result)
-- Resolve the game-specific result; restore input/UI/camera/map.
Lobby.finish(roster.id, "completed")
```

For a waiting group, use `open(activity, player_ids, lobby_options, join_options)`. It creates and admits the initial roster in one call and discards the unsuccessful new lobby. A persistent scheduled board with no initial participants still uses create. Use get_compatible_party when selecting a specific party roster and can_enter for read-only interaction preflight. Party APIs handle cross-activity cleanup automatically. The old manual activity-switch cleanup helpers are removed: do not call them after admission. Use normal explicit leave/cancel only when the player really leaves an activity.

**Battle entry:** `initiate_encounter` and `initiate_pvp` are the only battle-engine entry points used by the supplied gameplay scripts. Pass the exact session table for a managed game; omit it for an ordinary overworld battle. A malformed supplied session is rejected rather than treated as an overworld battle. The wrappers validate all participants and map binding, invoke the engine method, and report success plus its result (normally an Async promise), or failure plus a reason. Native callers pass native=true and retain their own battle_results/battle_exit processing.

The optional prepare callback is synchronous game-specific setup (temporary tournament HP and input capture, for example). It runs only after authorization; the dispatcher validates again immediately before the engine call and prevents reentrant battle dispatch or activity admission during that call. On failure the caller undoes its own resources. Use wait_for_battle for bounded waiting between battles; it checks the exact reservation after each wait. Native battle status protects players throughout the actual battle.

```lua
local started, promise = Lobby.initiate_pvp(player1, player2, {
    session = session,
    prepare = function()
        -- Set tournament-specific HP/capture here; caller owns cleanup.
    end
})
if started then
    local result = Async.await(promise)
end
```

For non-battle asynchronous gameplay such as menu fades, countdowns and map arrival, owns(pid, id, activity, role, state) checks the original reservation; an old callback must not act on a new session. Retain local menu tokens, connection checks, resource cleanup, asset handling and game results. Map creates, transfers and registration enforce can_use_instance internally. The exact launch roster is validated at commit so a disconnected participant cannot leave a stale launch active.

Tournament scheduled starts use prune_waiting against the live roster, and participant/spectator departure events update bracket/viewer metadata. Tournament membership is queried from EzLobby, not a separate player/spectator index. CyberSimon, FootBomb NPC and Endless Runner use start_solo; Liberation and FootBomb group setup use open. Runner retains EzEncounters reward processing; Liberation uses native dispatch and its existing result lifecycle.

### Minimal example: two consenting Navis
```lua
local l, why = Lobby.open("my-game", {host,guest}, {
    key = "board-7", min_players = 2, max_players = 2,
    area_id = "default", timeout_seconds = 60,
    settings = { rounds = 3 },
})
if not l then return false, why end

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
| `create(activity, opts?)` | snapshot, error; empty lobby |
| `open(activity, ids, lobby_options?, join_options?)` | admitted open lobby snapshot or nil, error; cleans failed new lobbies |
| `start_solo(activity,pid,opts?)` | launching roster, error; opts.link_party, opts.lobby (create options), opts.switch_activity, opts.check_widget; caller sets up and commits |
| `get_compatible_party(pid,activity)` | matching-tag or generic social party snapshot, or nil |
| `can_enter(pid,activity,opts?)` | advisory preflight; opts.area_id, check_widget, switch_activity (default true), party_id for an explicit link, waiting_lobby_id for interaction with one's own open lobby |
| `get(id)`, `find(activity,key)`, `list(activity?)` | snapshots |
| `get_for_player(pid)` | snapshot, role ("player"/"spectator") or nil |
| `is_available(pid, opts?)` | bool, error; opts.lobby_id allows checking same reservation, opts.area_id, opts.check_widget; opts.switch_activity = destination activity string permits an unrelated independent waiting seat. |
| `can_switch_waiting(pid,activity)` | bool; checks for an open unrelated registration without linked party or cancel-on-leave ready check. |
| `join(id,pid,opts?)` | bool, error; opts.ready, opts.check_widget, opts.widget_exempt_player (optional consenting leader), opts.switch_activity (default true) |
| `join_many(id,{pid,...},opts?)` | validates all participants before reservation; by default withdraws unrelated independent waiting seats and cleans mismatched parties. Pass switch_activity=false to reject rather than replace. Explicitly linked generic social parties remain intact; a linked lobby only admits members of its party. |
| `spectate(id,pid,opts?)` | bool, error; same admission and activity switching rules for an open/active spectatable lobby |
| `owns(pid,id,activity,role,state?)` | bool; checks exact indexed reservation; activity, role and state can be omitted for read-only membership queries. |
| `can_dispatch(pid,id,activity)` | bool, error; exact active participant and availability (low-level query) |
| `can_start_battle(pid,session?)` | bool, error; optional exact activity/lobby context; nil means ordinary overworld |
| `can_start_battles(ids,session?)` | bool, error, blocked player ID; validates all participants without dispatch |
| `wait_for_battle(ids,session,seconds)` | Async promise of readiness; bounded wait only for battle busy status, never missing reservation |
| `initiate_encounter(pid,path,data?,opts?)` | bool, native result or Async promise / error; opts.session, native, prepare; built-in final authorization |
| `initiate_pvp(pid,opponent,opts?)` | bool, native result or Async promise / error, optionally blocked player ID; same options as encounter |
| `can_use_instance(pid,id?)` | bool; linked map accepts launching/active exact reservation, unlinked map cannot claim a reserved player |
| `prune_waiting(id)` | removed player IDs; withdraws unavailable entrants from an independent open lobby |
| `set_ready(id,pid,bool)` | bool, error; open participant |
| `set_settings(id,host,table)` | bool, error; host only |
| `set_host(id,current_host,target)` | bool, error; open/active participant |
| `kick(id,host,target,opts?)` | bool, error; open host only, never self; opts.member_token rejects a stale reservation. opts.remove_linked_party explicitly removes a player from the linked source party as well. |
| `leave(id,pid,reason?)` | release an individual reservation after departure/forfeit; does not transfer |
| `cancel(id,host)` | host-only open cancellation |
| `begin(id,host,opts?)` | immutable-by-convention copied roster, error; transitions to launching once |
| `commit(id,instance_id?)` | bool, error; validates original launching roster and activates session |
| `rollback(id,reason?)` | bool, error; launching -> open after safe failed setup, keeps valid reservations |
| `finish(id,reason?)` | bool, error; releases entire reservation |

`begin(..., {system=true})` is trusted scheduler-only authority, used by tournaments. It bypasses host identity check, not validation. Don't use it for ordinary player commands. `check_widget=true` opts into optional widget/control checks; when responding to a native dialogue the engine can still report a widget during its callback, so do preflight before opening the prompt and use final area/battle/ownership check after consent.

Lobby snapshots include id, activity, key, state, host_id, party_id, player_ids (array), spectator_ids (array), member_tokens (pid to opaque reservation token), ready (pid to bool), settings, revision, min_players, max_players, area_id, instance_id. Settings, member tokens and arrays are copied; never modify them to register or ready a player. Reservation tokens change when a participant or spectator leaves and rejoins. A waiting host removal emits the normal departure event with reason `kicked`; an explicitly linked party kick updates both indexes before emitting events. Linked ready checks with cancel_on_leave still close when a player is removed. Active/launching lobby removal via kick is rejected; independent lobby kicks do not mutate party membership.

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

### Cross-activity verification

From the server root, run `lua scripts/ezlibs-scripts/tests/test_party_activity_switch.lua`, `test_party_interactions.lua`, `test_party_footbomb_migration.lua`, `test_party_tournament_migration.lua` and `test_party_runner_migration.lua` (all in the same tests directory). The Liberation mission-selector regression also exercises cross-activity solo admission. The test doubles validate membership cleanup, leader migration, invite cancellation, destination rejection without old membership loss, and waiting-queue handoff without interrupting active games. The MenuAPI input-owner fixture tests the actual menu stack using synthetic font/animation metrics when the server assets are missing.

Admission is the transaction boundary: once a new lobby accepts the player, the previous party/queue is not recreated if subsequent map or battle initialization fails. Actual client rendering, native battle transport and map transfers require a live server test.
