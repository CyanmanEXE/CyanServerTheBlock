# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/free_camera_tracking.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Free camera](../free_camera/index.md)

## Live target roster

`Tracking.new(mission,pid,camera,scope,overlay)` binds the roster to
one camera scope. When at least one eligible external actor exists, `open()` creates a non-yielding MenuAPI child of width
116 virtual pixels, with four visible rows and a Cancel row. Its roster is filtered by the survey viewer:
- Liberator: other active liberators in the same instance only.
- Boss player: active liberators, other living boss actors (NPC or human),
  and living Dark Hole / Dark Hole Buffed Virus bots linked to that
  viewer's boss definition through numbered Boss ID properties (group or
  object ID). Legacy unlinked holes are accepted on single-boss maps only.
- The viewer’s own nickname is the first selectable row for either role. Highlighting it recenters the coordinate preview on their own actor. Unrelated enemies, temporary attack bots and stale actors are excluded. With no eligible external actors the tracking prompt and menu remain unavailable, preserving solo-survey behavior.

The human boss actor's `player_id` identifies the viewer independently
of `mission.commander_id`, so future additional boss players can use
the same roster without changing this API. This does not enable
multi-boss PvP mission setup by itself. Duplicate displayed names receive
ordinal suffixes; stable actor IDs preserve selection.

Target previews use the same exclusively owned CameraController as
manual free-cam. No `Net.track_with_player_camera` call is made while
the survey is active, including the viewer's own nickname. Some ONB
clients retain the external actor target even after an unlock and can
overwrite manual movement. The survey avoids installing that target.

A changed row snaps to its sampled world position with `moveTo`. While
the same actor moves, non-overlapping 0.06-second `slideTo` segments
interpolate between server position samples. Stationary actors send no
camera commands; coordinate changes smaller than 0.001 world units is ignored.
Floor changes or jumps of more than two world units snap instead of
sliding. If selection changes or an actor warps during an outstanding
segment, only the newest target is sent once the segment completes.
Moving actor previews depend on server position samples, not the
client's native actor interpolation.

The roster and tracking-hint availability refresh every 0.30 seconds,
including while manually surveying. L also checks availability immediately
before opening. Eligibility is checked on each follow tick. If all targets
disappear, the tracking menu closes and the normal manual arrows return.
Highlighting Cancel previews the same position as the viewer's own
nickname. A on a target keeps the menu open. B closes only the tracking
child and freezes the selected entity's latest valid world coordinates
(or its last valid sample if it disappears). A on Cancel freezes the
view at the viewer. No actor-follow updates continue after closure.

`resumeManualAt(position)` pins that frozen position with a zero-duration
coordinate move and re-arms the existing input release guard. It neither
unlocks the native camera nor switches its tracking target in the normal
coordinate-only path; the survey retains its camera lease, capture and
hidden HUD. If parent focus is restored later, the frozen position is
retained until the handoff completes. A separate fresh B press from
manual free-cam releases the survey and restores native self-tracking.
Returning from the tracking child never installs or restores native
actor tracking.

`close()` retires references only. The parent PlayerControl teardown
closes its exact MenuAPI child first and removes the overlay/hint without
reopening UI. No additional camera tick or input listener is installed.
The regression test models persistent native external tracking, independently interpolated client slides, sustained manual pan, and moving former targets. Actual live client interpolation still requires validation.

## Source-declared functions

| Line | Signature |
|---:|---|
| 10 | `valid_position(p)` |
| 13 | `safe(fn,...)` |
| 18 | `player_live(m,id)` |
| 23 | `viewer_boss(m,pid)` |
| 28 | `owned_minion(m,boss,e)` |
| 49 | `eligible(m,pid,target)` |
| 70 | `position(m,pid,target)` |
| 90 | `name(id)` |
| 94 | `roster(m,pid)` |
| 97 | `add(target,label)` |
| 151 | `T.new(mission,pid,camera,scope,overlay)` |
| 157 | `T:_current()` |
| 165 | `T:_follow(snap)` |
| 196 | `T:_choose(row)` |
| 212 | `T:_resume_manual()` |
| 227 | `T:_return(st)` |
| 240 | `T:open()` |
| 271 | `T:update(dt)` |
| 322 | `T:close()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-custom/nebulous-liberations/liberations/numbered_properties`, `scripts/net-games/menuAPI/main`

No literal Net event subscriptions detected.

Net API references: `get_bot_position`, `get_player_area`, `get_player_name`, `get_player_position`, `is_bot`, `is_player`

> Static source scan: 332 lines, SHA-256 prefix `c934481ce26c1c4a`. Named declarations include internal helpers; they are not necessarily public exports.
