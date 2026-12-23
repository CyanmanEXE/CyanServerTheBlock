# 🟡 Golden Prog — Persistent Liberation Mission Selector

[🏠 Documentation index](../../index.md) · [🌌 Nebulous Liberations](index.md) · [📜 Selector API](liberations/mission_selector/index.md)

## Contents

- [Overview](#overview)
- [Map configuration](#map-configuration)
- [Mission discovery](#mission-discovery)
- [Menu and input](#menu-and-input)
- [Assets and folders](#assets-and-folders)
- [Flow and testing](#flow-and-testing)

## Overview

A permanent, ordinary **eznpcs NPC** named `Golden Liberation Prog` stands near the **Home Warp** in `areas/default.tmx`. It is not a destructible Liberation Gate. Interacting with it runs the custom eznpcs dialogue event `Liberation Mission Selector` from `mission_selector.lua`.

- **Solo:** the existing centered profile list of missions and Gold Prog mugshot opens, with a `Browse / manage parties` row.
- **In a compatible party:** a live overview shows each member's mugshot and nickname, displays the host in green and all other members in the default blue highlight color, without self or host prefixes, and shows the count/capacity and your role in the header. All rosters use two even columns, including parties with only one member. An unpaired final member leaves the right cell empty. Member rows remain read-only; the leader can select **Kick member** to open a scrollable member-selection and confirmation menu. The live overview then reflects the new roster.
- **Host:** choose `Select mission` to open the mission list. A party tied to a mission area is limited to that mission.
- **Member:** the mission action reads `Host selects mission` and is disabled. Browse/manage parties remains available.

The recruitment browser uses the same [shared party menu](../../PARTY_MENU.md) as the surrounding recruitment region: four scrollable list rows, own party pinned first in green, live member counts, and an offset roster/actions popup. Closing it returns to the appropriate overview or solo mission list.

## Map configuration

In the most recent supplied `areas/default.tmx`, the selector is on the raised `Object Layer 4`:

| Object ID | Type | Name | TMX position | Relevant properties |
|---:|---|---|---|---|
| **272** | `NPC` | `Golden Liberation Prog` | `(1776, 1544)` | `Asset Name=prog-gold`, `Direction=Down Left`, `First Dialogue=273`, `Mug Animation Name=prog-gold` |
| **273** | `Dialogue` | `Golden Liberation Mission Selector` | `(1808, 1536)` | `Event Name=Liberation Mission Selector` |

**Required Tiled NPC fields:** `Asset Name`, `Direction`, and `First Dialogue` pointing to the event's Dialogue object. The Dialogue requires `Event Name = Liberation Mission Selector`. `Mug Animation Name` and `Dont Face Player` are optional.

**Return tile:** When a player starts a mission using this NPC, the mission stores the center of the next tile in its authored `Direction` (here, `Down Left`). It also stores the NPC's runtime `z` elevation and source area. When the victory textbox is dismissed (or a mission boot-to-lobby exit is triggered), `Player:boot_to_lobby()` consumes this per-instance saved destination **before** detaching the player and requesting cleanup. The returning player is transferred to that precise tile instead of the mission's generic `Liberation Respawn`. This works for other selector NPC placements and all eight directions without extra Tiled return-coordinate properties.

The `Direction` used for the return point is read from the original Tiled object rather than from a bot temporarily facing the person interacting with it. Moving or rotating the NPC in Tiled therefore changes its return tile automatically. If the area is no longer loaded on return, the normal mission respawn fallback is used. Regular Liberation Gates continue using their original configured return behavior.

**Do not set return points using TMX pixel coordinates manually.** The code uses the engine-provided object world/tile position (`Net.get_object_by_id`) and snaps it to a tile center before transferring.

The NPC and Dialogue IDs above are from the latest supplied default-map snapshot; if you edit or replace the map, preserve the `First Dialogue` reference and keep the object IDs unique.

## Mission discovery

`Selector.available_missions()` scans `Net.list_areas()` and includes a base area only if it has:

1. A `Liberation Config` object with a nonempty `Liberation Tileset` custom property.
2. A `Spawn Point` object named exactly `Spawn` (the source used by `Mission:get_spawn_position()`).
3. A runtime ID that does not start with `liberation_` (instance clones are excluded).

The display order gives priority to the six currently compatible imported maps, then sorts newly discovered compatible maps alphabetically. **The mission ID passed to the launcher comes from `Net.list_areas()`, never from the display label.** As compatible areas are added, they appear automatically.

| Display choice | Base TMX file | Status in extracted source |
|---|---|---|
| Easy Liberation | `LiberationEasyMode.tmx` | Compatible |
| Normal Liberation | `LiberationNormalMode.tmx` | Compatible |
| Hard Liberation | `LiberationHardMode.tmx` | Compatible |
| Beta Liberation | `NewLiberation1.tmx` | Compatible |
| Debug Liberation | `DEBUGLIB.tmx` | Compatible |
| Practice Liberation | `testlib.tmx` | Compatible |

The latest supplied maps `testground.tmx`, `liberation1.tmx` and `example liberation friendly.tmx` also contain a named Spawn and a valid Liberation Config tileset. They are discovered automatically if loaded, along with future compatible base areas. Clone IDs starting with `liberation_` are excluded.

If none are available, the panel displays **No missions available** and Cancel; no mission launches.

## Menu and input

The mission list uses `MenuAPI.select(player_id, {type="profile_list", profile_layout="inline", ...})` with up to five visible mission rows, automatic Cancel, a fixed-width menu and the inline Gold Prog profile. The track and thumb appear only when the content exceeds its measured viewport; both plain and scrollable panels retain the same configured outer width. The party overview uses the shared `EzPartyMenu.overview` live roster/action menu. Within one Prog interaction, returning from party management or the mission list restores the previous action/viewport; changing party or mission scope starts fresh. The mission list and overview keep separate bookmarks.

MenuAPI's PlayerControl menu session owns input, movement lock and cleanup. The eznpcs dialogue's separate named capture remains scoped to the conversation. The lists opt into vertical navigation priority and changed-glyph replacement; they retain the ordinary input settle and Confirm/Cancel release safeguards, without adding a new cooldown. Up/Down changes selectable rows, A confirms and B returns or closes. Native textbox confirmations elsewhere in Liberations remain native. After selecting PvE (including solo or DEBUGLIB), all participants receive the shared **Mission Ready Check** with live nickname/status rows and a Ready/Not Ready toggle. All must ready up before transfer; B/Cancel, roster changes, or the 120-second timeout release the waiting lobby. PvP continues to use team choice and readiness.

Party rows and available actions are refreshed from the authoritative party data every 0.2 seconds when changed. The launcher checks the current party ID, roster revision, host permission and area before calling `choose_mode_for_player` (or the standard launcher). Membership changes during selection return to the party overview instead of launching a stale selection. Existing party scope and return point rules are preserved.

### API

```lua
local Selector = require("scripts/ezlibs-custom/nebulous-liberations/liberations/mission_selector")
Selector.register(LibPlugin)   -- executed by main.lua during startup
local available = Selector.available_missions()
```

Each `available` entry is `{ id = area_id, label = string, order = number }`. Avoid registering the same event twice. No new Net APIs are required.

## Assets and folders

| Path | Role |
|---|---|
| `assets/ezlibs-assets/eznpcs/sheet/prog-gold.png` | Golden Prog overworld sprite |
| `assets/ezlibs-assets/eznpcs/sheet/prog-gold.animation` | Overworld animations |
| `assets/ezlibs-assets/eznpcs/mug/prog-gold.png` | 3-frame Gold Prog mugshot |
| `assets/ezlibs-assets/eznpcs/mug/prog-gold.animation` | Explicit `IDLE` and `TALK` animation states cropping mugshot frames |
| `assets/ui/menuAPI/options-header.png/.animation`, `options-body.png/.animation` | Shared plain 9-slice menu panels |
| `assets/ui/menuAPI/options-header-with-scrollbar.png/.animation`, `options-body-with-scrollbar.png/.animation` | Shared options panels for overflowing lists |
| `assets/ui/menuAPI/scrollbar-track.png/.animation`, `scroll.png` | Overflow-only track and thumb |
| `assets/ui/menuAPI/profile-header.png/.animation`, `profile-body.png/.animation` | Shared inline profile panels |
| `assets/ui/menuAPI/mugshot-backdrop.png/.animation` | Inline mugshot backdrop |

Gold Prog and the menu are provisioned through existing eznpcs/Net/Displayer APIs. MenuAPI supplies its own assets as needed; the old mission-specific options UI directory is not required. Menu asset paths follow the canonical `/server/assets/...` convention.

## Flow and testing

1. Confirm all six compatible mission maps from the organized Cyan drop-in are installed and loaded by the server.
2. Open `default`, locate the Golden Prog near Home Warp, and interact with it.
3. As a solo player, verify the Gold Prog profile, mission list, and Browse/manage parties entry. Create a party and close the browser; the party overview should now appear.
4. Join with another player. Check that both players see the correct header, role and live roster. Verify the viewer label and leader marker, and verify two columns for every party size from one to nine, including the transition from four to five members and back.
5. Scroll through the list and manage parties with A/B; only action rows are selectable. Hold A through a menu transition and verify it does not confirm the next screen. The guest cannot choose the mission.
6. Select a mission as host and press B to return. Change leadership or membership while selection is open and check that an old selection cannot launch the changed party.
7. Launch a mission, confirm that no one transfers until the last participant selects Ready, and verify all eligible participants transfer, and return to the tile directly in front of the same Prog. Spam A during panel interaction and verify existing selection remains stable.
8. Disconnect or leave while a menu is open and verify its menu resources and captures are cleared.

Offline tests exercise the real MenuAPI input/roster lifecycle with mocked native renderer and networking, party admission and live role change, mission launch/return, and duplicate tile/object interactions. Live ONB client rendering, latency and transfers must be verified in-game.

## Normal mission-exit timing and diagnostics

After victory, `liberations/instance.lua` dismisses the victory textbox and calls `player:boot_to_lobby(true, area_name)`. The player exit function:

1. Reads `player.activity.return_destination`, which `main.lua` saved from the selector at launch.
2. Verifies the source area is still loaded and the saved `x`, `y`, `z` are valid numbers. If unavailable, uses the mission's configured `Respawn Area` / `Liberation Respawn`, then the default spawn.
3. Logs `Liberation exit transfer requested` with the chosen return source, area, and coordinates, and stores a one-time `pending_return_verification` record for the transfer observer.
4. Requests `Net.transfer_player()` **before** disconnecting the player from the mission. A reported failure keeps the activity/session intact and logs `Liberation exit transfer failed`.
5. On accepted transfer, detaches the player, applies victory-gate memory where applicable, and restores health. The now-empty instance may then be cleaned up normally.
6. `main.lua` observes the transfer and compares the actual destination with the saved target, logging either `Liberation exit transfer verified` or `Liberation exit destination differs from request`. The observer ignores events that still report the departing instance. To prevent early area removal during asynchronous transfers, the mission records an outgoing-transfer marker and `main.lua` defers empty-instance cleanup while `Net.get_player_area` still reports that player inside. A transfer still pending after 10 seconds logs a warning for investigation; the instance is not silently deleted. Empty missions also skip their normal enemy/turn tick while waiting.

**Expected log sequence:** `Liberation exit transfer requested` → `Player disconnected from liberation` → `Removing liberation instance` → `Cleaning up liberation instance`. The word *disconnected* here refers to leaving the Liberation mission; it does **not** by itself prove a network disconnect. EzNPCs `Waypoint ... incorrect type` warnings are unrelated to this return-coordinate selection.

If the player still appears on the wrong tile, inspect the `Liberation exit transfer requested` log to see whether `return_source=mission_selector`, `return_area=default`, and `return_x/y/z` match the Prog's intended tile. If the chosen values are wrong, trace the Tiled placeholder via `Selector.return_destination_for_npc()`. If the values are right but the character appears elsewhere, inspect other systems that also transfer or reposition the player after the mission exit.
