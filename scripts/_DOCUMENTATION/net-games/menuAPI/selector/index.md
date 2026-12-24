# Directional selectors

[MenuAPI index](../index.md) · [Source](../../../../net-games/menuAPI/selector.lua) · [Input safeguards](../input/index.md)

Use a selector for a preview, tile cursor or directional choice that already has its own artwork. It needs a focused polling session supplied by player-interface. It draws nothing and never locks input, creates a new session, changes camera focus or registers an engine listener.

## Example: pick a skin

Call the returned function once per existing game tick. Supply a nonempty list of skins, a preview function and a completion callback. Keep the handle to close early on interruption.

```lua
local Menu = require("scripts/net-games/menuAPI/main")

local function choose_skin(session, skins, preview, done)
    if #skins == 0 then return nil, "No skins" end
    local picker, err = Menu.selector(session, {axis="horizontal"})
    if not picker then return nil, err end
    local index = 1
    preview(skins[index])
    local function tick(dt)
        local action, delta = picker:poll(dt)
        if action == "navigate" then
            index = (index - 1 + delta) % #skins + 1
            preview(skins[index])
        elseif action == "confirm" then
            picker:close()
            done(skins[index])
        elseif action == "cancel" then
            picker:close()
            done(nil)
        end
    end
    return picker, tick
end
```

For gameplay modules that don't need MenuAPI rendering, `require("scripts/net-games/menuAPI/selector").open(session, spec)` is the same constructor.

## Options

| Option | Behavior |
|---|---|
| `axis="horizontal"` | Default. Left returns −1 and Right returns +1. Diagonals use their horizontal component. |
| `axis="vertical"` | Up returns −1 and Down returns +1. Diagonals use their vertical component. |
| `axis="cardinal"` | Returns Left, Right, Up or Down. Ignores diagonals. |
| `axis="grid"` | Returns all eight direction names, including UpLeft and DownRight. |
| `directions={Left="left", Up="center", Right="right"}` | Overrides the axis map. Only the listed directions navigate. Use exact controller direction names. |
| `repeat_enabled=true` | Accept player-interface repeat events. Default false gives a single step per press. |
| `cancel_first=true` | Prioritize Cancel over navigation. Default priority is navigation, Cancel, Confirm. |
| `phase` | Optional caller label on the handle. |
| `input` | Optional table. Defaults are input_settle_seconds=0.20, allow_released_tap=true and release_ticks_to_arm=2 for the logical input fallback. |

## Lifetime and ownership

- Open returns a handle or nil and an error. Opening requires a current session that accepts polling. Do not use the same session for callback delivery or poll the same actions elsewhere.
- `picker:poll(dt)` returns `"navigate", mapped_value, raw_direction`, `"confirm"`, `"cancel"` or no action. Pass delta time in seconds. The game decides how to apply the result and when to close. Confirm and Cancel do not automatically close a selector.
- A successful replacement on the same session retires its predecessor. `is_alive()` includes suspended handles. `is_current()` additionally requires focus. `close()` retires only this handle and leaves the caller's session alive.
- Use a managed child with `parent_session=session` for confirmations. While suspended the selector does not read input. Focus return re-arms it immediately, even if both transitions happened between ticks. Close the selector when leaving a phase and stop the caller's preview work on teardown.
- FootBomb uses horizontal and vertical taps and a three-direction map. The liberation commander uses grid navigation with repeats and Cancel priority. The mission rechecks legal destinations before moving a piece. ActivityAPI continues to authorize participation.
