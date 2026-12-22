# 🎮 PlayerInterface — unified player integration

[🏠 Documentation home](../index.md) · [📘 API reference](API_REFERENCE.md) · 🔄 Migration · 🧪 Tests

**Public import for every gameplay script:**

```lua
local Players = require("scripts/player-interface/main")
```

The input registry, stateful scoped player controller, and free-camera
controller still exist as internal components of **one** `scripts/player-interface`
folder. Existing `PlayerControl.begin`, `InputAPI.get_controller`, camera
operations, capture/HUD operations, and input configuration methods are
available from the same `Players` table. `main.lua` is the **only public entry**;
internal component `.lua` files are private, not additional plugins to load.

## 📁 Folder structure

| Script or folder | Source-based responsibility |
|---|---|
| [`main.lua`](main/index.md) | Unified public API; loads components in dependency order and registers camera events |
| [`control.lua`](control/index.md) | Scoped input ownership, native-UI handoff, named capture, HUD/camera leases |
| [`input/api.lua`](input/api/index.md) | Single raw input registry and `Net:on("virtual_input")` listener |
| [`input/input-controller.lua`](input/input-controller/index.md) | Per-player action state, press/release/repeat, logical ownership |
| [`camera/events.lua`](camera/events/index.md) | Player join, tile interaction, transfer, disconnect, tick |
| [`camera/camera-manager.lua`](camera/camera-manager/index.md) | Camera controller registry and routing |
| [`camera/camera-controller.lua`](camera/camera-controller/index.md) | Player-controlled and custom camera input + movement |
| [`camera-focus.lua`](camera-focus/index.md) | Exclusive protected scripted camera leases |
| [`resources/ui-suppression.lua`](resources/ui-suppression/index.md) | Reference-counted movement/HUD suppression |
| `tests/` | Mock-Net Lua regression checks |

## 🔒 Input ownership and locks

A **named capture** (`acquire_capture`, `release_capture`) prevents default
world movement. It does **not** claim the logical controller. A **session**
(`begin` with a `profile`) can acquire both engine capture and logical button
focus. Reusing an owner for named capture is idempotent; two overlapping tasks
need distinct owners. The last successful release unlocks the engine.

```lua
local Players = require("scripts/player-interface/main")

-- Lock world movement but leave native dialog controls available:
local scope, err = Players.begin_capture_scope(player_id,"my_event:dialogue")
if not scope then error(err) end
-- ... async dialogue; close only when its work actually ends ...
scope:close()

-- A button-driven menu uses a logical session instead:
local menu = assert(Players.begin(player_id, {owner="my_menu",profile="menu"}))
menu:on_pressed("Cancel",function() menu:close() end)
```

## 📸 Cameras: player controlled vs server controlled

**Free camera** uses a `PlayerControl` session internally and thus cannot
steal a currently focused menu. The built-in tile interaction is disabled
inside `liberation_` and `footbomb_` instance areas.

```lua
local Players = require("scripts/player-interface/main")
Players.activate_free_camera(player_id, Players.CameraMode.PlayerControlled, true)
-- Call when done, transfer, or on interruption:
Players.deactivate_free_camera(player_id, false)
```

**Borrowed free camera** is available to a feature that already owns the current
PlayerControl root and camera lease. Close its visual menu before entering:

```lua
Players.activate_free_camera(player_id, Players.CameraMode.PlayerControlled, true, {
    parent = current_root,
    start_position = {x=10.5, y=20.5, z=1},
})
```

The child camera begins at the explicit world coordinates without moving the
actor. Its normal B/L exit returns the parent lease and retains parent input
capture. The parent feature must restore its own view and guard its resumed
input before reopening UI. Without options, activation retains the original
player-position behavior. See [commander](../ezlibs-custom/nebulous-liberations/liberations/commander/index.md)
for a complete mission integration.

**Optional survey UI:** `activate_free_camera` also supports
`hud="hidden"` and `on_frame(dt,direction)` in its options. The first uses the
camera session's native HUD lease; the second receives the movement
direction (nil when idle/guarded) after the existing camera tick.
The callback must not consume input or yield. Use it for presentation in manual mode; an explicitly delegated tracking child may drive the still-current camera lease while manual movement is paused;
register any associated display cleanup on the camera session's
`on_close`. Nebulous Liberations uses these options for its
[directional survey overlay](../ezlibs-custom/nebulous-liberations/liberations/free_camera_overlay/index.md).
The normal overworld path leaves them unset. Optional `on_shoulder_l(camera)` replaces the PlayerControlled L exit behavior, while B remains the exit. The callback may synchronously open one direct input-only child of the camera scope. It receives guarded menu input while the camera frame hook continues with nil manual direction. Closure re-arms the parent camera’s input guard. Loss of child focus or camera lease closes the survey.

**Server-directed camera** uses an exclusive lease; do not call raw `Net`
camera restore methods from a different owner during a lease:

```lua
local shot, err = Players.begin_scripted_camera(player_id,"scene:camera")
if not shot then error(err) end
local camera = assert(shot:camera())
camera:move_to(10,20,1)
camera:slide_to(11,20,1,0.5)
-- Close `shot` when the animation/hold finishes (not immediately).
shot:close()
```

The Liberation mission retains direct scripted `Net.move_player_camera` and
`Net.slide_player_camera` calls in its existing timed sequences: those calls
were not silently refactored to lease-based camera scopes because their
asynchronous lifetime and multiple participants need a separate migration.

## 📸 Automatic camera authority and diagnostics

Gameplay imports `scripts/player-interface/main`. Each Lua environment has its own controller and ownership registries. Only `scripts/ezlibs-scripts/main.lua` calls `Players.enable_overworld_camera()` for automatic overworld activation. Do not call this bootstrap from other plugins. Explicit camera activation remains available to mission/game code. The automatic handler accepts tile button `1` (L), excludes `liberation_` and `footbomb_`/`footbomb-` areas, and checks active input ownership. Liberation uses its own mission policy in [free_camera.lua](../ezlibs-custom/nebulous-liberations/liberations/free_camera/index.md).

### Player-controlled motion

Free camera uses the newest active physical direction on each server tick,
not UI repeat events. If opposite buttons overlap, the most recently
pressed direction wins on that axis; simultaneous new opposite presses in
the same input packet cancel. Releasing the newer button restores the older
direction only if it is still reported held. Move/UI alias handoffs and
repeated Held packets do not change priority. This rule is isolated from
menu navigation, regular D-pad directional cancellation, and minigame
input.

Movement uses tick delta, speed 5, and a 0.075-second maximum movement delta.
The eight directions use equal projected speed on the standard 2:1
isometric map (cardinal speed unchanged; diagonal world steps multiplied
by 2/√5). Manual movement sends a direct `moveTo` target each movement
tick, with zero requested duration after starting or changing direction
and at most `min(interpolation_seconds, movement_delta)` (default cap 0.03
seconds) during continuous movement. There are no manual slide queues,
acceleration or stored movement requests; neutral input sends no new
movement command. This adjusts the server's requests, not the client's
rendering or network latency.

The 0.20-second activation/deactivation settle defaults and release
guards are unchanged. Cancel or ShoulderL exits PlayerControlled mode.
Custom camera handlers and scripted slides retain their existing timing
and direction rules. Liberation's waiting and commander cameras use
the same controller, with their existing parent-session restoration.

Diagnostics are opt-in: set `CameraController.DIAGNOSTICS = true` in `camera/camera-controller.lua` for timing, or `enabled=true` in `camera-trace.lua` for global tracing, then restart. The latter writes `scripts/_DEBUGGING/_CAMERA_TRACE.log`. Timing uses the shared player-control logger. Trace identifiers and source attribution depend on sandbox support. Ownership is not shared across independent Lua environments; do not assume a local lease is a server-wide mutex.

## 🧩 Compatibility and installation

All first-party Lua requires in the supplied archive have been changed to the
one entry. The old **runtime directories** `scripts/player-control`,
`scripts/input-controller`, `scripts/camera`, `scripts/player-manager` are
removed from the replacement tree. When applying a partial ZIP over an
existing installation, physically delete those four old directories **only
after** replacing the updated Lua imports. Any external bootstrap not included
in the upload must load `scripts/player-interface/main` instead of the old
camera module. See the migration checklist.

**Scope:** Static inspection and mock-Net tests, not proof of live ONB client
behavior. See tests and live-verification checklist.
