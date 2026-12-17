# Universal party browser (v1.4)

Requires Party System v1.3 and the MenuAPI axis-fit update. The existing recruitment prompt's Join party choice now opens a scrolling MenuAPI list. Create party and existing-member management retain their native prompts. Direct player invitations retain their existing confirmation. No map migration or new art is needed.

```lua
local Recruitment = require('scripts/ezlibs-scripts/ezparty-interactions')
Recruitment.browse(player_id, {
    region_id = region_id, -- optional; otherwise current area
    party_filter = function(party) return true end, -- optional game-specific predicate
    menu_options = {
        default_color = {r=55,g=70,b=80,color_mode=2},
        highlight_color = {r=35,g=90,b=180,color_mode=2},
        visible_rows = 5,
        mugshot_scale = 0.5, -- one quarter of normal 2x UI scale
        mugshot_width = 40, mugshot_height = 40, -- native frame metrics
        mugshot_state = 'IDLE',
        popup_offset_x = 30, popup_offset_y = 8, -- virtual screen pixels, relative to list left/selected row
        text_x = 25, row_advance = 15,
        anchor = 'center', title = 'Available parties',
    }
})
```

`Recruitment.prompt(player_id, opts)` accepts the same options for the Join party branch. `Recruitment.list_visible(player_id, region_id, filter)` returns `{party, invite, joinable}` records, including full/busy public parties and private parties with an in-scope invitation. Private parties are not disclosed to other players. The leader must be in the current map (and specified region). Cloned map IDs isolate instances. A game can narrow the list with `party_filter`; it must be a synchronous, side-effect-free predicate over a party snapshot. Social parties do not have an intrinsic game tag. This browser does not join activity lobbies or already-running matches; use EzLobby for that. Existing activity reservations remain enforced.

`EzPartyMenu.select(player_id, candidates, options)` is a lower-level UI-only promise resolving to a selected party ID or nil. Supply `can_join(id)` for live validation. It does not change membership. `Recruitment.browse` supplies that validation and performs the actual EzParty.join/accept after rechecking scope, invitation and capacity. Full/busy rows are disabled. The list is a snapshot at open time; stale selections are rejected at confirmation. Reopen to refresh. Cancel in the offset child returns to the list; Cancel in the list closes it. Transfer/disconnect closes the stack via MenuAPI. Missing mugshots leave a blank portrait column; actual asset frame sizes can be configured using the width/height options. Existing UI assets are reused.

MenuAPI supports optional `row.highlight_tint` (selected, enabled rows only). Existing row tint behavior is unchanged if absent. A parent explicitly opened with `hide_on_suspend=false` retains its visual resources behind a nested child; child must have higher z. Default parent suspension still hides visuals. All resources are managed by MenuAPI.
