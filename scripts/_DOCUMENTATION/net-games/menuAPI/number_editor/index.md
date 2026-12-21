# 📄 `scripts/net-games/menuAPI/number_editor.lua`

[🏠 Documentation home](../../../index.md) · [⬆ MenuAPI](../index.md) · [Source](../../../../net-games/menuAPI/number_editor.lua)

## Integer editor

Use the public MenuAPI entry points to open the reusable numeric editor. It uses the same dynamic option-menu background, cursor, managed parent/child input ownership and settings input policy as other menus. The active digit is marked by brackets; the remaining digits retain their places. No custom sprites or native text prompt are required.

```lua
local Menu = require("scripts/net-games/menuAPI/main")

Menu.select_number(player_id, {
    title = "Boss Max HP",
    value = 1800,
    min = 1,
    max = 9999,
}):and_then(function(value)
    if value ~= nil then
        print("Confirmed HP:", value)
    end
end)
```

| Field | Description |
|---|---|
| `title` | Header (default: Set Number) |
| `value` | Starting integer, clamped to range (default: min) |
| `min`, `max` | Inclusive whole-number bounds; defaults 1 and 9999. Supported bounds are 0 through 999999999; the max determines digit count. |
| `layout` | Standard MenuAPI layout overrides |
| `parent_session` | Optional exact PlayerControl parent for a non-MenuAPI owner. An active MenuAPI menu is automatically the parent. |
| `is_current` | Optional predicate returning true while the editor is still valid |
| `silent` | Disable standard menu sounds |

Left/Right moves between digits. Up/Down adjusts the current digit with 0–9 wrapping, without carrying or borrowing. A saves a value only when it is within bounds. B, disconnect, transfer, parent close, stale scope, or render failure returns nil. The value is private until confirmed. Invalid intermediate digits may be corrected before saving.

For callers that track exact menu states, use `Menu.open_number(player_id, spec, on_done)`. It returns the state or `nil, reason`; the completion callback receives `value, close_reason` after teardown if the editor opened. A draw failure can also emit the close callback during open; handle completion idempotently. The promise facade `select_number` always resolves nil on failure or cancellation. The parent is restored with the existing fresh-press guards.

The module itself exports `open(Menu, pid, spec, on_done)`; prefer the public entry points.
