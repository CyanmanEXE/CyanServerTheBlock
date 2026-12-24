# Phase 8 · Visual cleanup and world numbers

Install over Phase 7 by extracting the scripts folder into the server root. Restart the server to load the changed Lua modules. Existing HP textures and animations are required. No asset changes or deletions are included.

## Managed menus

Every managed menu has a view. Use its lifetime for extra visuals created by that menu. The renderer already handles its built-in panels, text and icons.

```lua
local function attach_preview(state, arrows, hint, redraw)
    local view = state.view
    if not view:is_current() then return false end
    view:own(arrows)
    view:own(hint, "hide")
    local refresh = view:guard(redraw, "preview")
    Async.sleep(0.15).and_then(refresh)
    return true
end
```

- `view:own(handle, method)` registers a handle that belongs to this view. The default method is close. Only register a given resource once.
- `view:defer(function(reason) ... end)` registers custom cleanup. Cleanup runs in reverse order. Failure in one cleanup does not prevent the remaining callbacks.
- `view:guard(fn, key)` returns a one-shot callback. Scheduling another callback with the same key supersedes the previous one. Delivery while suspended or closed is discarded. Use live view invalidation when data must refresh on resume.
- Keep state changes behind the appropriate activity and control checks. Visual callbacks should be synchronous.

## Other owners

Use `MenuAPI.visual_scope(is_current)` for a standalone scope. The optional predicate checks whether guarded callbacks may run. Call `scope:dispose(reason)` when finished. The scope accepts own, defer and guard just like a view.

For an existing player-interface session, use `require("scripts/net-games/visual_scope").for_session(session)`. This binds disposal to session closure. The session continues to own camera, input and HUD state. See Liberation free_camera.lua for a working example.

## World numbers

The world helper uses map elements for private digits and temporary area bots for shared numbers. This example takes an area ID, a viewer ID, a position table and a preloaded digit set.

```lua
local Numbers = require("scripts/net-games/world_numbers")
local function show_score(area, viewer, position, digits)
    local labels = Numbers.new(area, {
        viewers = {[viewer]=true}, cell_width=8, offset=6, lift=3,
    })
    labels:draw_private(viewer, "minigame_score", 1500, position, digits)
    labels:flash("points_gained", 50, position, digits, 0.8, 18, 4)
    return labels
end
```

Each digit set maps string keys from "0" through "9" to tables with texture, animation and state. Provide those paths before drawing. Use a unique private key per viewer across simultaneous activities. Positions contain x, y and z. The helper uses 64 × 32 isometric projection and fixed-width cells. Values must be finite and nonnegative. Fractions round down.

| Operation | Effect |
|---|---|
| `labels:move(key, position)` | Moves all private copies of one label. |
| `labels:clear_private(viewer, key)` | Removes one private label. |
| `labels:flash(key, value, position, digits, seconds, offset, lift)` | Replaces a temporary area number. Only viewers explicitly suppressed are excluded. |
| `labels:clear(key)` | Removes a temporary number before expiry. |
| `labels:suppress(viewer, redraw)` | Returns a release function. Call it with true to redraw current values on the final release or false for departure. |
| `labels:forget(viewer)` | Removes private copies and invalidates old releases. The activity maintains the viewers table and decides when to remove membership. |
| `labels:dispose()` | Removes all remaining labels and invalidates pending expiry callbacks. |

Liberation chooses the digit palette and decides who sees HP. Normal HP is white. Zero and values below 25% are red. Damage stays red, including blocked hits shown as zero. Shared damage numbers expire after 0.8 seconds.

## Live checks

1. Trigger a tournament board over a nested party menu. Close and reopen it during a fade. Check for leftover glyphs, overlays or input locks.
2. With two players, enter and exit free camera during damage feedback. Verify only the surveying viewer loses their indicators and the latest HP returns.
3. Check one through four digits after an enemy warp. Compare 25 HP and 24 HP on a 100 HP target. Block a hit and check for a red zero.
4. Leave the mission while a number is visible. Confirm it disappears and no old digits appear after rejoining.
