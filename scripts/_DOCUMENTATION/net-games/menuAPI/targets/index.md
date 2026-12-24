# Phase 7 · Live targets and camera presentation

MenuAPI manages the list and the graphics. Player-interface owns input, camera commands, the HUD lease and capture arbitration. The game chooses permitted targets and rechecks their eligibility. ActivityAPI continues to authorize the activity.

## Target picker

```lua
local Menu=require("scripts/net-games/menuAPI/main")
local function choose(pid,session,list,preview,commit,cleanup)
    return Menu.open_targets(pid,{
        parent_session=session,title="Track target",refresh_interval=.3,
        candidates=function()
            local rows,targets={},{}
            for _,actor in ipairs(list(pid)) do
                local key="actor:"..actor.id
                rows[#rows+1]={id=key,text=actor.name}
                targets[key]=actor
            end
            rows[#rows+1]={id="cancel",text="Cancel"}
            return rows,targets
        end,
        on_preview=function(actor,row,st) preview(actor) end,
        on_confirm=function(actor,row,st) commit(actor) end,
        on_close=function(reason,st,actor) cleanup(reason) end,
    })
end
```

Use ordinary option rows with stable, unique IDs. Reserve cancel for the optional Cancel row. Supply its target to preview the viewer or handle nil in preview. Actor references stay outside render data. If candidates creates fresh records, supply same_target(old,new) comparing the actual actor or membership generation. Matching names or reused IDs alone are unsafe.

- The opener returns a menu state or nil and an error. An empty or Cancel-only list returns no_targets without capturing input. Use is_valid for ongoing scope checks.
- Hover previews the initial and newly focused targets. Changed labels and unchanged actors do not restart the preview. For a continuous survey omit on_confirm. For a selection action return true from on_confirm to keep the menu open. Confirm refreshes the list first.
- on_lost(actor,st) reports a removed, disabled or replaced focused target. The picker closes with target_lost. B or selecting Cancel invokes on_cancel(actor,st). Use on_close for shared teardown. Never issue a camera command after losing ownership.
- MenuAPI uses its existing live view tick. Keep callbacks synchronous. Give each picker a single input owner.

## Camera preview

Launch the managed child synchronously from the player-controlled camera's on_shoulder_l callback with its parent_session. Call camera:ownsView(session) before updating. It accepts the original owner or its delegated child while the camera lease remains current.

Use Players.CameraPreview.new(camera,session,{slide=.06,warp_distance=2}). Call preview:update(position,true) on selection and preview:update(position,false) from the existing camera on_frame callback to interpolate. Position contains numeric x, y and z. No overlapping slides are queued. A change of elevation or large jump snaps to the latest point. preview:freeze(position) retires the preview and returns a copied position. Omit position to use the last valid sample. Call camera:resumeManualAt(point) only after the parent regains input. Full camera exit remains a separate player-interface operation.

Set interrupt_on_capture=true at activation to detect new managed input locks except the delegated menu's own lock. Optional on_interrupt(reason,session) runs during interrupted scope teardown. Use session:on_close for unconditional cleanup. Avoid opening a successor from inside teardown.

## Passive presentation

Require scripts/net-games/menuAPI/directional_overlay and scripts/net-games/menuAPI/pulse_hint directly. Both accept new(pid,options) and use existing assets. They own no listeners or input. Supply a palette with period, idle and high RGB tables, color_mode, pulse(phase) and channel(key,active,pulse). The Liberation free_camera_palette module is a working example.

- Arrows use show(), update(dt,direction), hide() and close() as instance methods. Supply cardinal names or combined names such as UpRight. Optional distance, interval, z, texture, animation and directions customize the default 240 × 160 layout. The default atlas uses 2× scale.
- Hints use update(text,dt) and hide(). Supply samples for consistent scaling across prompts. Optional font, scale, x, bottom, max_width, interval, z and on_error customize the hint. A missing font retries after two seconds.
- The mission adapter suppresses and restores its own gauge and HP indicators. The shared widgets do not modify mission state.

## Live checks

1. Solo with no valid target, verify the tracking hint stays hidden and L opens no list.
2. With two liberators, press L in free camera. Hover the other player, press B, and pan away. Verify the camera stays free as the other player moves. Hover your nickname or Cancel to preview yourself.
3. As boss, follow an owned Dark Hole virus and remove it. Check that manual control resumes at its last position. Confirm unrelated viruses are absent.
4. Leave free camera fully to restore native tracking. Repeat during a cinematic, transfer and disconnect. Look for stale prompts, arrows or camera jumps.
