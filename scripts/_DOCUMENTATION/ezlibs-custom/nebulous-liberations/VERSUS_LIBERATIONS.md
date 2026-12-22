# ⚔️ Versus Liberations — Player Boss

[🏠 Documentation home](../../index.md) · [⬆ Nebulous Liberations](index.md) · [Mission runtime](liberations/instance/index.md)

## Modes and admission

Regular Cooperative missions use their existing boss bots, encounters, rewards/clear policy, phases and player sessions. Versus is a separate lobby setting, using the same gate and Golden Prog recruitment. New Liberation-scoped parties can recruit up to nine players (existing parties retain their capacity). Players vs NPCs supports one to eight liberators. Players vs Player supports two to nine participants: one to eight liberators and exactly one human boss, provided the map has enough distinct liberator Spawn Points.

1. Create/join a Liberation party, gather the roster at the gate or mission selector, and have the leader select the mission.
2. The host opens **Liberation Setup**. Game Mode selects PvE (Players vs NPCs) or PvP (Players vs Player); a nine-member party is locked to PvP. Solo play uses cooperative mode. PvP exposes Boss Max HP, Liberator Max HP, HP Increment, Reset Map Defaults, Choose Teams and Cancel. Left/Right adjusts HP to the previous or next multiple of the chosen increment (1, 10, 100, 1000), clamping at 1 and 9999. At increment 100, increasing from 1 gives 100 and decreasing from 9999 gives 9900. A on an HP field opens the precise digit editor (Left/Right selects digits; Up/Down edits; A saves; B discards). Manual HP supports 1–9999. Map defaults remain inherited unless overridden. PvE hides the versus-only fields.
3. In PvE, everyone (including a solo host) receives **Mission Ready Check**, showing a live roster with Ready/Waiting statuses and no team or PvP rules. Select Ready; selecting Not Ready withdraws approval. PvE launches only once every participant is ready. In PvP, everyone, including the host, receives **Choose Your Team**. Liberators has eight slots; Boss has one. Counts, your team, the boss nickname and the number ready update live. The first valid boss selection reserves that slot; other players cannot take it until its occupant changes teams. Both HP rules are read-only and browsable above team actions. Select Ready after choosing a team; selecting Not Ready or switching teams clears your approval. The host can select **Edit Rules** to open a child settings menu. Ready is disabled while editing; other members may still choose teams. Applying changed rules updates every menu, clears all ready statuses through the shared lobby and re-arms input. Canceling or applying unchanged values retains prior readiness.
4. A PvP match launches only when exactly one participant is boss, all remaining participants are liberators, and everyone is ready. All-liberator selections cannot launch versus. B/Cancel cancels setup for everyone. The waiting lobby expires after 120 seconds; a roster or activity change also cancels setup. The shared lobby reserves everyone before the map is cloned and transferred.
5. The boss player is placed at the authored boss's actual spawn coordinates with their currently equipped Navi. No duplicate boss bot is created. Only liberators consume normal Spawn Points. The boss tile is reserved separately.

**Map constraints:** Versus currently requires exactly one enabled, registered boss definition with a valid dark-panel spawn. It is not offered for DEBUGLIB. In versus the boss is instantiated at the start, including maps whose PvE boss has a delayed spawn. Maps with multiple or disabled bosses remain cooperative-only; the host is not silently assigned an arbitrary boss. Existing Indestructible Panel and linked Dark Hole conversion rules are preserved. The human uses the map's configured enemy template for its overworld attacks, not the battle package of that template.

### Removing a waiting member

The host can use **Kick member** from either the PvE ready check or PvP team selection when other party members are present. While the member-management menu is open, the ready check cannot launch. Cancel restores team selection and readiness controls. A confirmed kick removes the selected player from the linked party and the waiting lobby using ActivityAPI, cancels the existing frozen ready check, and releases all remaining waiting reservations. The host selects the mission again with the remaining party; no active mission participant can be ejected using this action.


## Commanding pieces

The boss can watch the liberators' turns; normal movement is captured by PlayerControl. During the enemy phase, a MenuAPI roster lists the player boss, associated Dark Hole monsters and Dark Hole Buffed Viruses, with current HP. Explicit `Boss ID 1` … `Boss ID 9` links identify associated dark holes; unlinked holes on a single-boss map belong to that boss. Other enemies keep their normal AI. A newly respawned linked monster appears on the next enemy-phase roster.

- **Choose Piece**: Up/Down changes the highlighted piece, A selects it. Camera centers on that piece and a world cursor marks its tile.
- **Move / Attack / Free Camera / Back** replaces the roster. Move hides the menu and opens world-tile selection; Attack lists legal directional patterns or individual targets. The selected piece remains the center of the camera.
- Attack preview uses the existing selected-tile indicator for the entire impact shape, and the red attack indicator on hittable living liberators. Guard/invincibility retain their existing combat rules and may alter actual damage. Only the boss sees planning markers, while executing attacks uses the usual shared telegraph/effects.
- **Move selection:** all reachable destinations glow yellow (the existing liberating-panel tile). The current candidate has the red attack indicator and down arrow. Use the D-pad to navigate reachable tiles in screen-space/isometric directions. The camera stays centered on the piece. A opens the confirmation menu: **Move** executes the order, **Change** resumes tile selection at the same destination, and **Back** returns directly to the enemy roster. B cancels to the roster from either selection or confirmation. Entry and exit use MenuAPI's guarded input handling.
- **Free Camera** on Choose Piece starts at the boss; on a piece's action menu it starts at that piece's current tile. Pan with the D-pad; L opens the live target-tracking menu (liberators, other bosses, and the viewing boss’s linked Dark Hole and Dark Hole Buffed Virus bots), and the viewer’s nickname is its first selectable target. Highlighting the viewer’s nickname or Cancel recenters the coordinate preview on the boss. The survey does not install a native actor target; the same position-based camera follows highlighted actors using short, non-overlapping slides. B in tracking freezes the highlighted entity’s latest valid position and returns to manual survey there. A on Cancel returns to manual survey at the boss. A fresh B from manual survey restores native tracking of the boss player and returns to the command menu; its initial preview does not override the restored camera. Subsequent deliberate command navigation centers the selected piece. Planning markers are hidden while surveying. Spent pieces remain selectable for surveying (marked Done); their spent actions are still disabled. Surveying does not consume either action, but the 90-second enemy-phase timer continues.
- During the liberators' turn, press L to survey from the boss's current location. The player boss remains movement-locked. B or L returns to the boss view. An enemy phase, PvP challenge, or mission exit closes the spectator camera before taking over. The existing camera and MenuAPI input guards apply on both sides of the handoff.
- Liberators who have already completed their action may press L to survey while teammates are still acting, using the same waiting-player policy as cooperative missions. They remain movement-locked and cannot take a second action. B exits, L opens the target list; shared cinematics, the enemy phase, or match completion close their survey.
- After a successful move, the piece action menu returns with Move disabled; A on an attack confirms the attack as before. Back returns to the roster. Already spent actions are disabled.
- Each piece gets up to one movement order and one attack per enemy phase (no further moves after attacking). The existing authored attack can include its own temporary ambush movement or healing follow-up. Movement follows legal contiguous dark, item, or trap panels, respects occupancy, and uses the existing template's movement limit (default two tiles; maximum three; stationary means zero).
- **End enemy phase** advances without requiring every piece to act. There is a 90-second commander decision window. Controlled pieces do not also take AI turns. Authored healing and respawns still happen on schedule.

The human keeps their equipped avatar; monster-specific animation names are not forced onto an unrelated player Navi. Existing attack effects, damage, player reactions and directional idle poses are used. Bot pieces use their original animations.

### Movement styles

The same template-based presentation is used for normal AI and manually commanded pieces. BigBrute, ShadeMan and Roll default to `warp`; Mettaur and other templates without an explicit style default to `smooth`. Warp shows the existing disappearance/reappearance blur in a single transition to the destination, restoring enemy bot scale. The player boss uses a native position snap (or zero-duration keyframe fallback), never an off-map teleport or avatar scale change. Smooth pieces follow the validated tile path. A failed move does not spend an action unless the piece actually moved. Markers are private to the boss and removed before movement or on cancellation, timeout or mission cleanup.

Set `OW Movement Style` to `Auto`, `Warp` or `Smooth` in a Bot Config. Auto inherits the template/default configuration; placed overrides, shared Bot Config, category defaults and global defaults follow the normal configuration priority. Movement style controls presentation, not movement range or valid territory. Authored special attack movement and Dark Hole respawn behavior remain intact.

## Boss battle and HP

A liberator adjacent to the human boss can interact with the boss actor or its current occupied panel and select **Liberation**. This is a native one-on-one PvP battle, not the map's PvE boss package. All other panel and Dark Hole encounters remain ordinary PvE. Shared ActivityAPI verifies both exact lobby reservations before dispatch. A boss can be challenged only once at a time; a busy or failed dispatch does not consume the requesting player's turn.

The host HP menus offer map/default values or 100–3,000 in increments of 100. All liberators share the selected cap, and the boss has a separate cap. HP does not reset on each PvP challenge. OW damage, authored healing, and reported battle health modify current HP; private world HP digits display the same values. Each side's maximum and current HP are applied to the actual player before PvP. Both result and exit paths must settle before the mission accepts a winner. A losing challenge consumes a liberation turn; the surviving boss retains its reported HP. A confirmed liberator win defeats the human boss and ends versus. All liberators at zero HP results in a boss victory. A defeated liberator recovers the same amount as Pass (50% of maximum HP, rounded up) when their existing paralysis period ends, provided at least one other active liberator still has positive HP. Ordinary paralysis traps do not grant healing. A disputed or missing result cannot award a win; a zero-HP boss with no confirmed win aborts safely. Disconnects/unsupported avatar changes cancel the match.

Temporary versus HP is not written to saved HP memory. Pre-mission live HP snapshots are restored on normal return, with the destination's usual health policy still applied. Versus completion does not mark the standard PvE gate as cleared.

## Map and scripting configuration

Optional **area custom properties** (integer 1–9999):
 
| Property | Default |
|---|---|
| `Versus Boss HP` | Authored boss maximum HP |
| `Versus Liberator HP` | Each liberator's normal effective max HP |

Host selections override these values. Set these properties manually in Tiled if you want a map-specific default. No new tilesets or object types are required. Each map needs a valid Spawn Point named `Spawn` and enough distinct authored liberator spawn tiles for the party (eight for a full lobby). Follow the optional `Next Spawn` object references to define order; if the chain is short or cyclic, remaining explicitly authored Spawn Points are used in object ID order. Duplicate tiles and the human boss tile do not count. Insufficient spawns reject launch before any transfer; never place two players on the same start tile. Maps are not included in the scripts-only update. Keep existing selected-tile/attack-indicator tilesets and the shared text cursor asset available.

The normal public launcher accepts an optional fourth argument:

```lua
local Liberation = require("scripts/ezlibs-custom/nebulous-liberations/main")
Liberation.start_game_for_player(host_id, mission_area_id, return_destination, {
    mode = "versus", -- open live team selection for everyone
    boss_hp = 1800, -- optional
    liberator_hp = 600, -- optional
})
-- Trusted scripts may instead specify commander_id = boss_player_id
-- for a preassigned boss, with individual recruit consent.
-- Omit options or use mode = "cooperative" for ordinary PvE.
```

The UI launcher `choose_mode_for_player(host_id, mission_area_id, return_destination)` prompts for mode and settings. Both entry points enforce leader, same-party, active-lobby, readiness, map and spawn checks.

## Runtime modules

| Module | Responsibility |
|---|---|
| [host_settings](liberations/host_settings/index.md) | Unified mode/HP setup and live host edits |
| [versus_health](liberations/versus_health/index.md) | Shared HP validation for UI and runtime |
| [team_selection](liberations/team_selection/index.md) | Live team choices and readiness backed by the shared lobby |
| [spawn_plan](liberations/spawn_plan/index.md) | Distinct authored player spawns and separate boss tile |
| [commander](liberations/commander/index.md) | Managed command menu, camera and private previews |
| [commander_rules](liberations/commander_rules/index.md) | Pure command eligibility, BFS paths and attack previews |
| [enemy_actor](liberations/enemy_actor/index.md) | Player-backed enemy operations, retaining bot operations for normal enemies |
| [versus_battle](liberations/versus_battle/index.md) | Native PvP reservation, outcome and temporary HP synchronization |

## Troubleshooting team selection

If the team selection cannot open for one participant, all setup menus and reservations are released and the host receives one failure message. Check `scripts/_DEBUGGING/nebulous-liberations/_TEAM_SELECTION.log` or the system's `_FULL-log.log` for the logged lobby ID, participant ID and original opening error. Restart the setup after addressing the logged cause. DEBUGLIB intentionally uses ordinary cooperative admission and does not display the versus team-selection menu.

## Verification

Offline tests include the ordinary Liberation regression suite, shared activity/party/tournament tests, and `liberations/tests/test_versus_commander.lua`. The new tests check player-backed movement, linked enemies, occupancy, actual selection geometry, piece-menu navigation and preview cleanup, concurrent duel rejection, two participant reports, retained HP, victory, restoration, and actual ActivityAPI roster admission with separate spawn positions. Admission tests cover eight-player cooperative, nine-player versus, two-player versus, concurrent boss-slot attempts, switching teams, readiness, cancellation, timeout, disconnect, and the host mode selector. Spawn planning tests cover cyclic links, duplicate tiles, deterministic unlinked Spawn Points and rejection of insufficient spawns. The real MenuAPI renderer regression in `scripts/net-games/menuAPI/tests/test_slice_fit.lua` opens two-player and full nine-player team menus including the host HP selector handoff, drives physical Confirm and navigation events through PlayerInterface, verifies live role/readiness displays and tests opening/refresh failure cleanup and successful retry with simulated native drawing APIs. The same renderer test also exercises the private yellow/red/arrow world selector, navigation, guarded confirmation, Change/Back, movement and timeout. `liberations/tests/test_enemy_movement_style.lua` exercises real BigBrute AI, bot scale restoration, Tiled configuration, blocked/special destinations, smooth movement and the human native snap and keyframe fallback. Actual live ONB client/server PvP results, camera/marker layering, player property keyframes and avatar animations require an in-game multiplayer test; the script archive does not contain a runnable server/client or art assets.
