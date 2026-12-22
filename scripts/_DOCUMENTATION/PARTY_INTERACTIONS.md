# EzParty map interactions

This map-facing service provides gate-controlled party regions and the live party browser. It does not add a second party registry or launch activities. The four entry points share
EzParty for membership/invites and EzLobby for availability.

## 1. Configure in Tiled

Import the updated `scripts/ezlibs-scripts/ezlibs-types.json` into your
Tiled project (or use the generated types already deployed by your project).
Liberation Gate and NPC support party-region properties; Party Area Trigger is a dedicated rectangle class. You can also set the properties manually with the exact names below.

| Entry point | Tiled location | Exact configuration |
|---|---|---|
| Player → player | Map properties | Boolean `Party Area = true` |
| Regional player + tile recruitment | Liberation Gate + rectangle | Gate object reference `Party Area Trigger` |
| A-button location | Object layer at the correct elevation | Draw a rectangle or ellipse; class `Party Recruitment Trigger` |
| NPC | NPC + Dialogue object | NPC `First Dialogue` references a Dialogue with string `Event Name = Party Recruitment` |
| Object | Object layer | Place a normal interactable object/tile object with class `Party Recruitment Board` |

The optional map class `Party Area` exposes both boolean map properties
(`Party Area`, `Party Tile Prompt`). You do not have to change the class of
an existing map: adding the boolean property is enough.

### Player recruitment

- A on a nearby player on the same floor in a party-enabled map or shared linked party region prompts
  whether to recruit them, accept their pending invitation, or join their
  nearby public party. A member cannot issue an invitation on a leader's
  behalf. A private party cannot be joined without an invitation.
- New parties created by direct invitation are private. The recipient sees
  the recruiter's question emote (only they see it); A on the recruiter
  accepts or declines via a prompt. The same invitation can also be accepted
  at a recruitment point. Invites expire through EzParty (30 seconds by default).
- NPC-linked recruitment regions are menu-only: neither participant may be inside one when using direct player recruitment, even when a gate or map-wide flag also permits invitations. The restriction respects elevation and also applies during pending confirmations.
- Both players must be in the same area (and share the same region for regional recruitment). Walking around, using another
  button, and interacting with a bot are not direct player recruitment.

### Liberation Gate-controlled Party Area

Each Liberation Gate now has two properties: boolean `Party Area` and
object reference `Party Area Trigger`. The gate's mission destination
stays in `Liberation Map File Name`.

| Gate mode | Party Area | Party Area Trigger |
|---|---|---|
| Whole source map | true | unset / 0 |
| Regional | false | select a Party Area Trigger rectangle in this map |
| No recruitment | false | unset / 0 |

A nonzero reference takes precedence over the boolean. Invalid references
warn and do not broaden recruitment to the whole map. Explicit map-wide
`Party Area` / `Party Tile Prompt` properties are independent; they
override runtime whole-map defaults. A valid whole-area gate on the same
map intentionally enables whole-map actor recruitment, except within NPC menu-only regions or when an NPC explicitly blocks actor recruitment for the whole map.

A `Party Area Trigger` is different from the v1.1 `Party Recruitment Trigger`:
it is a **rectangle covering a party area** with optional A-button tile prompts. Gate-linked regions allow direct player recruitment; NPC-linked regions do not. The rectangle's `Party Tile Prompt` (boolean, default true) controls the tile prompt independently. Unreferenced
Party Area Triggers are inert metadata until a gate or trusted script
registers them. No separate Event Name is needed. Select the rectangle
using the gate's Tiled object-reference picker, rather than a text ID.

The migration links every Liberation Gate and Mission Selector NPC to a 3x3-tile region on its own layer. On 64x32 isometric maps this is **96 x 96 object-coordinate units**. The origin is aligned one tile around the anchor, clamped inward at map boundaries. The NPC retains its original First Dialogue and mission event. Both NPC and gate support Party Area and Party Area Trigger; a valid reference takes priority. NPC-linked regions preserve NPC and tile-menu recruitment while preventing player-to-player invitations. No object or map migration is required to apply this policy.

Run the generator from the server root with `lua scripts/ezlibs-scripts/generate-ezlibs-tiled.lua --update-party-regions scripts/ezlibs-scripts/ezlibs-types.json` to regenerate schema and explicitly migrate maps (Python 3 required). To preview only, run `python3 scripts/ezlibs-scripts/update-liberation-party-regions.py`. The map migration backs up changed maps and preserves existing region IDs.

For direct regional recruitment, both players must share at least one actor-enabled region at the same elevation, and neither can occupy a menu-only region. For A within a region, the list contains
eligible public party leaders inside that region and valid invitations.
Overlapping rectangles resolve to one prompt, with the lowest
lexicographic matching object ID taking priority; nearby actors may
interact through any region they share. Regional direct invitations
record their originating region, remain pending until expiry, and the
shared interaction service requires both participants to be in that
region when accepting. Walking out does not disband an existing party.
Boundaries are checked from server-authoritative player positions and
are half-open (for a width of 3, the upper boundary is not included).

`Waiting Area` and `Respawn Area` on Liberation Config remain unchanged:
they are not recruitment declarations. The regional scope affects party
recruitment, not mission admission from an already formed party. The
existing same-map + ready-confirmation gate launch and return rules are
unchanged.

### Button-activated trigger

Place a rectangle/ellipse object, not a point, on the object layer at the
correct elevation and assign class `Party Recruitment Trigger`. Size the
region in Tiled as usual. No Event Name is necessary for this dedicated
class. A player must **stand within the region** and press A on a tile
interaction; entering, leaving, or standing idle does nothing. The event's
target tile is not trusted as evidence of the player's position. Any other
button, other floor, or outside position does not trigger the prompt.

The rectangle/ellipse uses the same world-unit convention as eztriggers
location triggers. If two action regions overlap, the lowest lexicographic
object ID is tried first; one consumes the event. Keep regions away from
other actions that should receive A, including battle-panel interactions.
This does not change regular `Location Trigger` entered/exited behavior.

Optional **map boolean `Party Tile Prompt = true`** opens the same prompt
on tile A across the entire map (outside dedicated triggers). Default false
on new maps. Only use this for dedicated social/waiting areas because it
reserves otherwise unclaimed tile A events.

### NPC recruiter

1. Place an ordinary `NPC` with its normal `Asset Name`, direction, etc.
2. Place a `Dialogue` object, normally with `Dialogue Type = first`.
3. Set the Dialogue's string `Event Name` to exactly `Party Recruitment`.
4. Set the NPC's object reference `First Dialogue` to that Dialogue.
   The service uses the NPC's regular mugshot where supported by native
   message/quiz overloads. The recruitment event ends the NPC dialogue chain.
   It can also be reached from a previous ordinary dialogue node.

No new NPC art or custom NPC implementation is required. Existing NPC
conversation ownership and cleanup remain in charge. This is the same
EzNPCs custom-event mechanism used by the Liberation Mission Selector.

### Recruitment board

Place a normal client-interactable object (a visible tile object or other
object shape appropriate to your map) with class `Party Recruitment Board`.
Unlike cached metadata objects, boards remain in the map, similar to
Tournament Boards. They must be within interaction range, on the same
floor, and still exist when pressed. No map-wide Party Area flag is needed.
The map author's choice of visual asset is unchanged; no new asset is included.

## 2. Player flow

Recruitment opens the live [party browser](PARTY_MENU.md) directly, even with no available parties. Create party opens a public party (default four slots). Selecting a party opens an offset options menu; eligible players can join, existing members can leave, and leaders can change visibility. The list refreshes every 0.2 seconds when the root is active. Full or unavailable candidates cannot be joined; private parties are visible only to their members or eligible invitees. Joining revalidates scope, capacity, activity availability and membership. Direct actor invitations retain their confirmation flow. Social membership does not transfer players or reserve a game seat.

## 3. Coder API

```lua
local Recruit = require("scripts/ezlibs-scripts/ezparty-interactions")
local Party = require("scripts/activityAPI/party")
local Lobby = require("scripts/activityAPI/lobby")
```

| API | Description |
|---|---|
| `Recruit.prompt(player_id[, opts])` | Returns native async promise; nil if offline, busy, or already prompting. Opens live join/create/manage browser; resolves when closed. |
| `Recruit.list_joinable(player_id[, region_id])` | Detached EzParty snapshots, area- or region-filtered, public and available; excludes full parties and players already in a party. |
| `Recruit.enable_area(area_id[, {actor=true, tile=false}])` | Set runtime fallback flags; explicit map properties override the defaults except that `block_actor=true` explicitly disables direct invitations for the whole map, until `disable_area`. |
| `Recruit.disable_area(area_id)` | Remove runtime flags (does not override an authored true map property). |
| `Recruit.is_party_area(area_id)` | Effective whole-map actor-recruitment flag. Does not imply every player is in a gate region. |
| `Recruit.is_player_in_party_area(pid)` | Check whole-map recruitment (including menu-only NPC areas) or membership of any registered regional rectangle. |
| `Recruit.get_player_party_regions(pid)` | Sorted region ID strings currently containing player on their floor. |
| `Recruit.is_player_in_party_region(pid, region_id)` | Check one registered region in player's current area. |
| `Recruit.register_party_area(area_id, object[, opts])` | Register a rectangle. `opts.actor` defaults to true; false makes it menu-only and vetoes direct invitations for either actor inside it. Shared identical rectangles retain the opt-out regardless of registration order. Activity/mission scope must still agree. Returns true or false/error. |
| `Recruit.unregister_party_area(area_id, region_id)` | Remove runtime rect and its optional A trigger. |
| `Recruit.register_trigger(area_id, object)` | Register runtime A trigger; returns boolean and optional error. |
| `Recruit.register_board(area_id, object)` | Register runtime board, which must still exist with the canonical type/class. |
| `Recruit.register(eznpcs)` | One-time bootstrap; main.lua already calls this before object preload. |
| `Recruit.handle_player_transfer(pid)`, `Recruit.handle_player_disconnect(pid)`, `Recruit.on_tick(dt)` | Main's lifecycle hooks; do not duplicate in production. |

Example custom FootBomb-style NPC or gate-adjacent interaction (trusted
server Lua, after confirming target ID/button, not on every tick):

```lua
if event.button == 0 and event.actor_id == recruiter_bot_id then
    Recruit.prompt(event.player_id)
end
```

Use `Recruit.prompt(pid, {region_id=object_id})` to constrain discovery to a registered rectangle; it also rechecks standing position after each await.

Use `Recruit.prompt(pid, {mug={texture_path=path, animation_path=anim}})`
for a custom portrait. The internal `npc_dialogue=true` option is reserved
for calls from within an already-owned EzNPCs dialogue; do not use it to
bypass other menus. Normal callers honor the existing widget/input owner
and activity availability guard. The service never adds another Net
listener; central dispatcher calls consume only dedicated party targets
or map-wide opt-in interactions.

### Generic eztriggers A/button interactions for other scripts

```lua
local Triggers = require("scripts/ezlibs-scripts/eztriggers/eztriggers")
local ok, err = Triggers.add_tile_interaction_trigger(area_id, region_object, 0,
    function(pid, object, button, target_x, target_y, target_z)
        Recruit.prompt(pid)
        return true -- consume this tile interaction in the main dispatcher
    end)
-- When a dynamically created trigger is destroyed:
Triggers.remove_tile_interaction_trigger(area_id, region_object.id)
```

The callback uses server-authoritative standing geometry and correct floor.
Returns true on consumption, or explicitly false to fall through to another
overlapping trigger / normal tile handlers. Registration rejects invalid
geometry, duplicates and missing IDs. These triggers don't enter the automatic
movement caches and don't add per-tick scans. Static triggers and boards
register on the existing object preload path; dynamically created regions
need explicit registration. This extension does not change the legacy
unused flat eztriggers module.

## 4. Migration and testing

- All eight Liberation Gates now reference regional Party Area Trigger objects in
  four maps. Gate policy replaces the automatic waiting-area-wide recruitment
  introduced in v1.1. An author may set a gate's Party Area flag to enable
  whole-map recruitment or use explicit map flags. Existing gates and in-mission
  panel interactions retain their own handlers.
- FootBomb, tournament, Endless Runner, EzParty, EzLobby and EzMapInstance
  keep their v1.0 interfaces; no migration adapter is introduced.
- No other map files have been changed. Other areas keep explicitly authored opt-ins and standalone recruitment points.
- A new native UI sequence locks out duplicate prompts and checks the
  player's area/availability after each await. Transfer/disconnect clears
  the prompt token; stale responses cannot edit membership. Joining always
  rechecks party visibility/capacity/leader/activity or the exact invite ID.
- Tests exercise the real social/lobby implementation under mocked Net and
  coroutine-based Async. Live ONB client interaction and asset rendering
  are not verified by these tests.

### Live smoke-test with two or more clients
1. In a map without flags, verify ordinary NPC/object/tile behavior.
2. Enable Party Area, reload/restart, A on nearby teammate, confirm recruit;
   teammate sees emote, A on inviter, accepts; both share party membership.
3. Set up a Party Recruitment Trigger; stand inside, press A; cross the
   region without A, use another button, and try from another layer.
4. At the point create a public party or publish your private party. Have a
   third client browse it from the same map and join; try another map.
5. Repeat via the NPC and board; check normal NPC/board/mission interactions
   still work. Inside an NPC-linked party area, A on another player must not open an invitation; the NPC and its enabled tile menu must still work. Try a full party, transfer, disconnect, and invite expiry.
6. Start Liberation/FootBomb/Runner/Tournament with the same party, verify
   readiness flows; ensure a busy party is not discoverable and game
   completion does not clear social membership.

## Activity-scoped recruitment

General recruitment shows `social` parties. Liberation Gate regions create and display `nebulous-liberations` parties tagged with the gate destination `mission_area_id`. The Golden Prog recruitment region displays public Liberation parties for all missions, including remote leaders; remote parties are not joinable until the leader and recruit are in the same map. The selector may recruit a party without a fixed mission; the leader chooses its mission at launch. Gate-tagged parties cannot launch a different mission. A player in another activity tag can create or join the displayed activity directly; confirmation switches membership and cleans empty parties, cancels stale invites, and transfers leadership as necessary. No switch occurs on opening the browser, canceling or failed admission. Same activity with a different mission requires explicit leave. Invitations to another activity switch the recipient on acceptance. Tournament and FootBomb use activity-keyed lobbies; confirmed cross-activity recruitment automatically withdraws an independent incompatible waiting registration in the core service but cannot interrupt an active/launching game or a linked ready check. Spectator registrations use the same exclusivity rules. Trusted scripts can pass `activity`, `mission_area_id` and `selector` to `register_party_area(area, object, opts)` or `prompt(pid, opts)`.


## Recruitment capacity

Trusted scripts may set optional `max_members` in the options passed to `register_party_area`, `enable_area`, or `prompt`. This capacity applies to newly created parties and actor-invited new parties within that scope; existing parties keep their current capacity. Nebulous Liberation Gate and Mission Selector regions set nine slots for up to eight liberators plus one human boss. Cooperative missions have an eight-liberator cap. Other activities and unconfigured scopes retain their normal party capacity. See [Versus Liberations](ezlibs-custom/nebulous-liberations/VERSUS_LIBERATIONS.md).
