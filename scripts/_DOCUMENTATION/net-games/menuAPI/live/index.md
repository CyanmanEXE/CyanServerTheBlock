# Live lists and menu lifetime

[MenuAPI](../index.md) · [Source](../../../../net-games/menuAPI/live.lua) · [Public API](../main/index.md)

Use a live list when a teammate, server event or timer can change the contents while someone is reading it. The following example takes a caller-owned list and an action callback.

```lua
local Menu = require("scripts/net-games/menuAPI/main")

local function show_list(pid, model, choose)
    local state, err = Menu.live(pid, {
        type = "option_menu", visible_rows = 4, auto_cancel = true,
        refresh_interval = 0.2,
        is_valid = function() return model.active end,
        build_rows = function()
            local rows = {}
            for _, item in ipairs(model.items) do
                rows[#rows+1] = {
                    id = item.id, text = item.label, right = tostring(item.count),
                    enabled = item.available
                }
            end
            return rows, model.title
        end,
        on_confirm = function(row, index, current)
            -- The game must still check permissions and availability.
            choose(pid, row.id)
            current.view:invalidate()
            return true
        end
    })
    if not state then return nil, err end
    return state.view
end
```

## Data and refresh

- Return a dense list of plain, acyclic rows and an optional title. Use unique stable IDs, including reservation tokens when seats can be reused. Avoid generated index IDs in changing data. Return an empty table for an empty list or nil to close. Keep all builders and validators synchronous and free of gameplay mutations.
- An adapter may pass prebuilt initial `rows` with a matching `title`. Otherwise MenuAPI calls the builder on open. A failed initial build returns nil and an error. Always handle this path when wrapping a promise.
- The existing MenuAPI tick polls focused live menus every 0.2 seconds by default. Set `refresh_interval=0` to refresh on invalidation, resume and confirm only. An optional `revision=function() return model.version end` skips unchanged scheduled builds after sampling the first revision. Update this scalar for every visible change. Confirm always checks fresh data, even with revision caching.
- Nested cell values, status colors, icons and text participate in comparison. Keep function identities stable. Updates preserve selection by ID and reuse the existing scroll policy. Dynamic lists may return `rows.visible_rows`, `rows.width_samples`, `rows.right_width_samples` and `rows.title_width_samples`. Open a new view to switch themes or layout types.
- `is_valid` runs before opening and on refresh. Returning false closes that view with `scope_changed`. A failed refresh closes the current view with `error`. Check the activity authority again before mutating data. A UI row never grants membership or host privileges.

## Exact view handles

Both `Menu.open` and `Menu.live` return the normal menu state. Save its `state.view` for callbacks. The handle identifies only that instance.

| Call | Effect |
|---|---|
| `view:is_alive()` | True until the managed session ends, including during suspension. |
| `view:is_current()` | True only when the menu is on top and has player-interface focus. |
| `view:invalidate()` | Queue one rebuild on the next focused tick. Multiple requests merge. |
| `view:refresh(reset)` | Rebuild immediately if focused, otherwise queue it. Pass true to reset selection and guard input. |
| `view:update(rows,title,reset)` | Update an exact focused list directly. A live builder can supersede it on the next refresh. |
| `view:close(reason)` | Close only this focused instance. A stale handle cannot close its replacement. |
| `view:defer(fn)` | Release a caller-owned resource once at teardown. Callbacks run in reverse order with the close reason. |

Use deferred callbacks for releasing resources, including on transfer, disconnect and takeover. Suspension alone does not dispose resources. Keep callbacks synchronous. Use the normal `on_close` callback for subsequent navigation after PlayerControl teardown. MenuAPI handles its own text, panels and sprites. Leave control, camera restoration and input locks to player-interface.
