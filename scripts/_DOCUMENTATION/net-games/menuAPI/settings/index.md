# Managed settings menus

Use `Menu.open_settings(player_id, spec, done)` for a form that needs editable fields. For a simple Ready or Cancel prompt use the standard option menu. The settings input policy suppresses button presses while an axis is active.

```lua
local Menu=require("scripts/net-games/menuAPI/main")
local function configure(pid,initial,still_host,publish)
    return Menu.open_settings(pid,{
        title="Match Setup",
        initial={limit=initial.limit or 5,assist=initial.assist==true},
        defaults={limit=5,assist=false},
        is_current=still_host,
        fields={
            {id="limit",text="Score",kind="number",min=1,max=99,step=1,editor_title="Set Score"},
            {id="assist",text="Assist",kind="toggle"},
            {id="reset",text="Defaults",kind="reset",keys={"limit","assist"}},
            {id="apply",text="Apply",kind="apply"},
            {id="cancel",text="Cancel",kind="cancel"},
        },
    },function(draft,reason)
        if draft and still_host() then publish(draft) end
    end)
end
```

The caller supplies both callbacks. Recheck permissions and validate the final values in the authoritative game code. Opening returns the usual state or nil and an error. Pass the exact active parent state as `parent` for a child. Use `selection_memory`, `visible_rows` and `layout` as in Menu.open.

## Field contract

Use unique stable IDs and scalar draft values. The initial table is shallow copied. Supply a list or a function of the draft returning a list for conditional rows. A rebuild retains focus by ID. Treat the draft passed to formatting and validation functions as read-only.

| Kind | Operation |
|---|---|
| choice | Supply ordered `choices={{value=false,label="Own HP"},{value=100,label="100 HP"}}`. Left and Right step, A advances. Set `wrap=false` to clamp. |
| number | Supply integer min, max and initial value or seed(draft). Optional grid=true moves to the next multiple of step. An editor_title enables exact digit entry on A. |
| toggle | A or a horizontal press flips the boolean once. |
| readonly | Shows a value without accepting focus. |
| custom | Supply edit(pid,parent,value,finish,snapshot). Open a managed child and call finish(value) after the parent regains focus. Pass nil to discard. Old or duplicate completions are ignored. |
| reset | Restore keys from spec.defaults. Missing defaults clear overrides. |
| apply / cancel | Apply checks spec.validate(snapshot) if supplied. Cancel, B and interruption discard the draft. |

Fields support enabled=false, format(value,draft), reserve for adjustable width and validate(value,draft) returning true to accept edits. Optional spec.on_change(id,value,snapshot) reports individual writes for previews. Reset rebuilds the entire form without individual write events. Undo external previews on cancellation. Publish permanent changes only in done after a successful Apply.

## Phase 5 live checks

- Open Liberation Setup, switch modes, change increments and try 1 to 100 HP. Cancel exact entry, reset defaults and check the displayed map values.
- Edit a waiting party's rules. Cancel should leave readiness unchanged. Apply should publish the new rules through the lobby and reset readiness.
- Verify solo PvE Ready after approaching the Prog with a direction held. Release A and press it again.
- Check tournament Current HP, best-of presets and wraparound banner choices. Only the shared choice stepper changed in tournaments.
