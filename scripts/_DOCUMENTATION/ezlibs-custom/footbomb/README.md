> **Current result timing:** all shots share the flight and response clocks described in [TIMING.md](TIMING.md).

# FootBomb animation parser versioning

**Current timing/motion behavior:** [FootBomb result timing guide](TIMING.md) (supersedes historical speed/attachment notes below).

**Current map/observer setup:** [FootBomb source and train-station configuration](AREA_SETUP.md) (2026-11-19).

**Current referee interaction:** [Unified 9-slice referee menu, aligned score/Grace value fields (1–999), and explanation lifecycle](referee_menu/index.md).

> 📡 **Current-source update · 2026-11-11:** This authored guide is retained from the uploaded `internal_test_server(2).zip`. Its existing narrative/examples have **not** been exhaustively rewritten. For refreshed function signatures, parameters, dependencies, table initializers, and source line numbers, see the [regenerated module index](index.md) and current systems guide. If older instructions here conflict with the current Lua implementation, follow the linked source references.
> **Cross-system references:** For exact current input-controller and instance integration code, use the latest per-script references rather than assuming older hand-written examples are current.


## 🎮 Selection controls and input handoffs

FootBomb keeps its custom arrows, ball preview and on-field Navi preview. All
three selectors now use the same guarded polling implementation as
[MenuAPI](../../net-games/menuAPI/README.md), via
[selector_input.lua](selector_input/index.md). The referee uses `MenuAPI.select` directly for mode, join, waiting and setup menus; native explanation textboxes remain unchanged.

| Phase | Navigation | Confirm (A) | Cancel (B) |
|---|---|---|---|
| Ball/bomb skin | Left / Right | Lock ball choice, switch to Navi selection | No action |
| Navi visual | Up / Down | Open Yes/No confirmation | Return to ball skin selection |
| Kick/defense direction (every round) | Left / Up / Right | Open Yes/No confirmation after choosing a direction | No action |
| Yes/No confirmation | Up / Down | Accept highlighted answer | Return to selector |

While browsing Navi visuals, the centered bottom hint reads
**Press B To Go Back To Bomb Skin Selection**. Pressing B returns to ball
skin selection with the last ball already previewed and available to change.
After confirming a ball again, the Navi selector resumes with the previously
previewed Navi. This does not recreate the Navi bot or leave the match. The
hint is removed during the ball picker, confirmation menu, round and match
cleanup. Its text, preferred scale and bottom/side margin are configured by
`UI.BACK_PROMPT`, `UI.BACK_PROMPT_SCALE` and `UI.BACK_PROMPT_MARGIN` in
constants.lua; the text is measured and shrunk if needed to fit the screen.

Selector labels use passive Displayer.SlicedPanel 9-slices with MenuAPI's
`/server/assets/ui/menuAPI/hp-indicator.png` and `hp-indicator.animation`.
Confirm, Back, waiting, Navi name and ball skin name each have their own
centered panel. The ball name appears below its preview. Panel dimensions
are measured from text, with raw-pixel padding and independent axis fitting;
long labels shrink to fit. The existing selector cleanup removes both the
panel and any plain-text fallback. No input ownership is acquired by labels.
Background sprites use `SELECTOR_PANEL_OPACITY` (default 160/255); text remains fully opaque.
Configure `SELECTOR_PANEL_PADDING`, `SELECTOR_PANEL_SLICE_SCALE` and
`BOMB_NAME_Y` in constants.lua (114 pixels). The Navi name is centered at screen midpoint + 5 pixels. Actual artwork/state names and live client
rendering require verification with the server assets installed.

A confirmation rejection (No or B) restores the previous skin/direction,
not the next item. Both local selectors and the confirmation menus discard
inputs during the handoff. They require a new press after release; the
button that opens a confirmation cannot also accept it. A navigation edge
and A arriving together in a FootBomb selector only changes the preview or
direction, avoiding confirmation of the previously selected item. Each
skin/direction movement is one step per press; held directions do not
repeatedly replace bots or cycle skins. An unambiguous direction tap that is
already released by the next tick is still recognized.

FootBomb uses its existing match-level PlayerControl session, not a raw
controller owner token. The token is shared by a parent and its child, so
the token alone cannot determine focus. The actual current session is
required for polling. Confirmation runs as a child MenuAPI session;
closing it restores the parent without releasing the match's engine input
lock, hidden HUD or camera lease. If a different child takes focus, the
selector cannot read its buttons and re-arms on resume. Confirmed players
see a non-interactive waiting prompt. A round starts/resolves only after
all human participants have confirmed; NPC choices remain server-owned.
No additional acknowledgement textbox or direction-selection sleep blocks
the round. Match/round transitions, transfers and disconnects invalidate
old confirmation results; match cleanup closes the exact confirmation
child and removes all selector UI.

### Tuning

The defaults in [constants.lua](constants/index.md), under `INPUT`, match
MenuAPI's standard guard:

- `input_settle_seconds = 0.20`: discard edges for the initial 200 ms
  after opening, switching phase, or resuming a custom selector; the end
  of the guard discards queued edges and requires held action release.
- `release_ticks_to_arm = 2`: Confirm and Cancel need two consecutive
  neutral input samples before the next accepted press.
- `allow_released_tap = true`: accept a single unambiguous navigation
  press between polls when no other direction is active.

These are transition guards, not a delay applied to each arrow or skin
change. The MenuAPI child uses MenuAPI.config's own input settings. Camera
fades, result animations and game timing are unaffected.

### Verification

From the server root, use the real MenuAPI/PlayerInterface integration
fixture (no server assets needed) and FootBomb's matchmaking/round tests:

```bash
lua scripts/net-games/menuAPI/tests/test_input_owner_fixture.lua
lua scripts/ezlibs-scripts/tests/test_party_footbomb_migration.lua
lua scripts/ezlibs-custom/footbomb/tests/test_result_timeline.lua
```

The fixtures exercise actual shared input polling and managed child menus,
held A/directions, rapid taps, simultaneous navigation/Confirm, No/B,
child focus handoff, cleanup, actual selection-phase transitions, two-player
confirmation barriers and stale responses. The live OpenNetBattle client
rendering, actual network packet cadence, and multiplayer matches require
in-game verification.

## Animation format versions

- **v2.0 (active FootBomb format):** `.animation` files using `animation state="STATE"` and `frame duration="0.0833333"`. FootBomb continues to select these paths from `navi_options.lua`.
- **v2.5 (alternate format):** `.ani` files using `!frame_rate 60`, `!image_path "..."`, `anim STATE`, and frame durations such as `dur=5f`. The parser converts frame counts to seconds using the declared frame rate.
- `boom.load(path)` detects the format from the file contents and returns `animation.version` and `animation.format_version` as `"2.0"` or `"2.5"`. Unknown/non-v2.0 syntax is handled as v2.5 and returns a diagnostic error if it cannot be parsed.

The public API remains compatible: `get_state`, `get_frame`, `get_point`, `duration`/`get_duration`, `refresh`, and `update`. Animation points are optional and are retained when present.

## Optional diagnostics

Verbose diagnostics are disabled during normal gameplay to avoid dumping every frame and point to the server log on every module load. To enable them temporarily, set `RUN_ANIMATION_DIAGNOSTICS = true` in `constants.lua`. The `animation_diagnostics.lua` module checks each active `.animation` file and its matching `.ani` counterpart and logs detected format/version, image path, states, frame counts, frame rectangles/origins/flips/durations, labeled points, and whether the configured initial state exists. This is read-only and does not change live bot animations. Failures are logged and do not intentionally stop FootBomb startup.

Set `RUN_DIRECTION_MAPPING_TEST = true` in the same `DIAGNOSTICS` section to print the nine Left/Up/Right kicker/defender mapping predictions at module load. This test logs predictions only; it does not simulate a live round. Both flags default to `false`.

## Install

Copy the package paths into the server project, preserving directory structure:

- `scripts/boom/main.lua`
- `scripts/ezlibs-custom/footbomb/*.lua`
- `scripts/ezlibs-custom/footbomb/README.md`

Keep the Navi assets in the server project at `assets/net-game-footbomb/bots/` (the game APIs may identify these assets as `/server/assets/net-game-footbomb/bots/`). The `.ani` companions are inspected for compatibility but are not switched into gameplay automatically.


## Defender jump catches using v2.0 `Ball` points

FootBomb assumes the Navi animation assets used for gameplay are in the v2.0 `.animation` format. The `scripts/boom/main.lua` parser is used to read each selected Navi's jump animation frames and their named `Ball` points.

When the Kicker and Defender choose the same **Left** or **Right** direction, the ball travels to the Defender's `Ball` point at the midpoint of the Defender's movement. It then follows the point's frame-relative X/Y offset while the Defender finishes the jump and remains attached through the result hold until the camera fade begins. The point offset is calculated from the parsed frame bounds (`w`/`h`) and that frame's `originx`/`originy`. The resulting sprite-pixel offset is **not** added directly to `Net` bot X/Y: bot positions are in isometric map coordinates, not sprite pixels. FootBomb converts the screen-pixel offset through the inverse isometric projection using `Net.get_tile_width()` and `Net.get_tile_height()` for the bot's area (with the documented 64x32 defaults as fallback). Horizontal/vertical flips mirror both the point and pivot within the frame bounds. This avoids treating a 12x24-pixel sprite offset as a 12x24-map-unit movement that would send the ball off the field.

If a matching jump state cannot be parsed or has no `Ball` point, FootBomb logs `BALL_CATCH` and preserves the normal bomb path instead of claiming a catch. Non-matching directions and the stationary **Up** defense keep the existing result movement.

The code can be syntax-checked and its parser can be tested against supplied v2.0 assets, but live position updates and visual alignment still need to be confirmed in the OpenNetBattle runtime.


### Center catches, ball animation, and draw order

When both players choose **Up** (the center direction) and the Defender wins, the ball first reaches the center target, then attaches to the Defender's `Ball` point in `FOOTBOMB_READY_DEFENSE`. The attached ball stays at the stationary ready-defense Ball point until the result camera fade begins; this does **not** need a moving follower.

The ball bot stores its selected looping animation state (`Small-Bomb` by default; `Big-Bomb` if configured) on the bomb-bot record. Its movement keyframes and attached-ball track contain position properties only; animation state is set separately so a position track cannot overwrite the intended looping animation. The moving attached-ball track is built once with blended points and uniform ~0.05s position keyframes, rather than frame-boundary-only positions or a polling loop. Immediately before the result camera fade, FootBomb reasserts the bomb's stored looping animation so it remains selected through the transition.

While attached, the ball's Z coordinate is `defender Z + Gameplay.RESULT_BALL_Z_LIFT` (default `4`). The initial catch travel stays on the defender's current Z layer; Z is excluded from horizontal travel-distance calculations. During the remaining defender jump, the ball track uses the same quadratic start-to-target path used by the defender's jump movement, avoiding a handoff snap if `Net.get_bot_position` still reports a stale position. The full position track is submitted to `Net.animate_bot_properties`; it does not switch to a live-position polling loop at the end of the jump.


### Instance-area bot asset preflight

When a FootBomb instance is created, `main.lua` now validates every selectable Navi and bomb animation with `Boom.load` before creating any bots. It verifies the states used by gameplay (including `Small-Bomb`, `Big-Bomb`, and `Preview`), checks that each referenced texture/animation file exists on the server, then calls `Net.provide_asset(instance_area_id, path)` for the instance area's Navi textures, animations, mug textures, shared mug animation, and all bomb textures/animations. If an asset is missing, malformed, or cannot be provided, instance setup fails before bots or players are exposed to a partially provisioned match. Player-specific provisioning remains in place for UI assets.

Result movement uses a short positive-duration start frame followed by timed position-only frames. The start-frame duration is deducted from the first movement segment so it does not extend the planned total duration. Animation state is applied separately through `Net.animate_bot`, avoiding competing animation writes from the movement property track. The attached-ball track also uses position-only keyframes and refuses to proceed if `Net.animate_bot_properties` is unavailable. `Boom` parses and validates animation-file states and named points; it is not itself the network keyframe scheduler.


### Avoiding client-side animation reloads

Navi avatars are assigned when the bot is created. During gameplay, defense, jump, idle, and walk phases should only change the animation state (and direction when needed); they should not call `Net.set_bot_avatar` again. Reassigning the same texture/animation path on every state transition can trigger client-side asset reload/loading indicators and may briefly interrupt rendering. The bomb avatar is assigned when each round's bomb bot is spawned; subsequent movement/result phases only select its animation state.


## Pass 1 maintenance notes

- Verbose animation-file diagnostics and the direction-mapping log test are opt-in through `constants.lua` and default to disabled.
- Removed two unreferenced local movement helpers from `main.lua` and removed the unused `RESULT_MOVE_STEP_SECONDS` setting. These changes do not alter live movement paths.
- The configuration's `RESULT_BALL_Z_LIFT = 4` is the active default; update this documentation alongside the value if it is intentionally tuned later.


## Pass 2: shared response timeline

The resolved response now carries a per-round timeline record for the shared bomb/defender duration, planned defender contact time, and completion barrier. The kicker impact is the response time-zero contact; matching-direction catches fire a second impact at the midpoint only once. Contact dispatch rejects stale round work and suppresses duplicate contact events across async branches. The final jump-frame deadline and result-hold duration are tied to the named timeline/configuration values. `GAMEPLAY.RESULT_HOLD_SECONDS` defaults to `1.5` seconds.

**Historical Pass 2 note (superseded by [TIMING.md](TIMING.md)):** At that time the code preserved catch-specific bomb speed adjustment. The current planner removes that adjustment while keeping the destination points, curved jump, Ball-point tracking, lift, winner rules, and position-only keyframes. The round timeline is a shared timing plan and completion barrier; the engine's animation/property APIs still own actual client-side interpolation.


## Pass 3 — Result animation ownership

The side-jump result now has one coroutine responsible for the Defender's jump-to-landing animation transition. It switches to the authored `*_END` pose near the final jump frame, then reasserts that pose once after the movement track reports completion. The movement coroutine only reports completion, and the shared result barrier no longer issues another duplicate animation write. This reduces competing animation-state writers while preserving the early transition and post-movement safety reassertion.

This pass does not remove general `Async.sleep` calls or change the shared response duration. The remaining short polling sleep in the pose owner is deliberate synchronization with movement completion; if this pass does not improve consistency in-game, the next diagnostic pass should trace which sleeps are only polling and replace those with completion signaling where the async API permits it.


## Pass 3.1 — Jump landing-state stability

The final-frame transition now uses a 120–180 ms safety margin instead of 40–80 ms.
This gives the server coroutine and client renderer more time to enter the looping
`FOOTBOMB_JUMP_LEFT_END` / `FOOTBOMB_JUMP_RIGHT_END` state before the one-shot jump
animation can finish and briefly expose a fallback state. The animation ownership
model and movement timeline are otherwise unchanged.


## Pass 4 — centralized animation writes and ezbus diagnostics

All explicit FootBomb `Net.animate_bot` requests now pass through the single
`set_bot_animation_state` owner in `main.lua`. Movement keyframes are position-only,
including the result movement helper; they no longer contain `Animation` properties
that can compete with the direct animation-state API. Bomb and defender setup use the
same owner as result, kicker, and later phase transitions. Avatar assignment remains
separate from state changes.

The owner emits synchronous diagnostics through the shared `ezbus` (which is backed
by `ezemitter`):

- `footbomb:animation:requested` — bot, instance when known, phase when supplied,
  requested state, loop flag, and monotonically increasing per-bot request revision.
- `footbomb:animation:applied` — the same request data plus success/result from the
  server API call. This means the server accepted the request; it does not prove the
  client has rendered the requested frame.
- `footbomb:animation:bot_removed` — emitted when FootBomb removes a bot and clears
  its request revision.

`ezbus` listeners run synchronously, so the event emission is protected with `pcall`
and a diagnostic listener failure will not intentionally interrupt gameplay. Consumers
should observe these events for logging/diagnostics only and must not issue their own
`Net.animate_bot` calls for FootBomb bots, or they would reintroduce competing writers.
The per-bot revision is a correlation/diagnostic ID, not a client render acknowledgement
or a substitute for a match-phase validity check. Existing result-flow ownership and
round guards remain responsible for deciding when a phase transition is still valid.

### Round reveal sequencing

First-round and subsequent round setup keep cameras opaque during bot repositioning, ball creation, camera focus, and both role pose writes. The kicker uses `IDLE_UR` facing Up Right; the defender uses `FOOTBOMB_IDLE_DEFENSE` facing Up. `ROUND_BLACK_SETTLE_SECONDS` (1.05), `ROUND_POSE_SETTLE_SECONDS` (0.35), and `ROUND_REVEAL_SETTLE_SECONDS` (0.35) in `constants.lua` control the preparation intervals. Final pose writes occur before fade-in, not after it. Failed preparation uses the existing match return path. These intervals are server-side settling margins, not client render acknowledgements.
