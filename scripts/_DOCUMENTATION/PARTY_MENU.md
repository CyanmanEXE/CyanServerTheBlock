# 🎮 Universal party browser

[🏠 Documentation home](index.md) · [Party API](PARTY_API.md) · [Map interactions](PARTY_INTERACTIONS.md)

## Player flow

`Recruitment.prompt` and `Recruitment.browse` open the same live MenuAPI list. Up to four rows are visible; the list scrolls when there are more rows, with Create party (when unaffiliated or in another activity) and Cancel actions. Each party row displays the leader mugshot, nickname and reserved member count. Your own eligible party is pinned first, labeled **Your party: [leader]** in green, and the header displays your member count, capacity and Host/Member role. This marker is independent of the cursor. Private parties remain visible to their own members if in scope.

Confirm opens an offset options menu with a read-only roster above the actions. Roster entries show mugshots and names; `* ` marks the leader, `You: ` marks the viewer in green, and offline slots are muted. Rosters always use two evenly spaced columns, regardless of membership count. Members fill rows from left to right; an unpaired final member leaves the right cell empty. Joining or leaving never changes the column count. Only actions are selectable. All recruitment and roster panels switch between plain and scrollbar artwork based on actual overflow while retaining their full configured width. Create/Join/Leave, visibility changes and live member changes update the displayed party without transferring the player. Cancel returns to the browser. The service validates scope and membership again on confirmation and displays errors in the child menu.

The [Golden Prog](ezlibs-custom/nebulous-liberations/GOLDEN_PROG_MISSIONS.md) also uses the read-only roster in a party overview before mission selection. This is separate from the browser's four-row scrolling list, and does not create a second party registry.

```lua
local Recruitment = require("scripts/ezlibs-scripts/ezparty-interactions")
Recruitment.browse(player_id, {
    region_id = region_id,
    menu_options = {
        width = 180, row_advance = 15, mugshot_scale = 0.5,
        popup_offset_x = 30, popup_offset_y = 8,
        title = "Available parties", anchor = "center",
        default_color = {r=55,g=70,b=80,color_mode=2},
        highlight_color = {r=35,g=90,b=180,color_mode=2},
    }
})
```

## Integration

`list_visible(player_id, region_id, filter, opts)` returns candidate records with `party`, `invite`, `joinable` and `is_own` fields. `party_filter` is a synchronous predicate. `EzPartyMenu.select(pid,candidates,opts)` is the lower-level UI promise; `candidates`, `get_actions`, `options_for`, `apply`, and `valid` callbacks support live state. The browser polls every 0.2 seconds and refreshes only changed rows on the currently active menu (root or options child). After the child closes, the root refreshes from the latest party snapshot. Transfer or invalid scope closes the menu. Recruitment owns mutations; MenuAPI owns rendering, guarded input and cleanup.

`EzPartyMenu.roster_rows(party, player_id, opts)` constructs passive MenuAPI rows from the party snapshot. `EzPartyMenu.overview(player_id, build, valid)` opens a live roster/action panel; `build()` returns rows with an optional `.title`, and `valid()` returns whether the session can stay open. It resolves to a currently enabled action ID or nil on cancellation. Its rows and title are refreshed only when changed. Both helpers are UI-only; callers must still use ActivityAPI party/lobby checks before mutation or launch.

[Browser source reference](ezlibs-scripts/ezparty-menu/index.md) · [Recruitment source reference](ezlibs-scripts/ezparty-interactions/index.md)

## Activity and mission labels

The recruitment browser filters by the activity and optional mission destination supplied by its recruitment context. A tagged Liberation party displays its mission area ID alongside the leader name. Remote parties shown by the Golden Prog cannot be joined until both players are in the same map. Confirm **Switch & create** or **Switch & join** to replace a party of another activity tag automatically. A failed or canceled action leaves the old party intact. Other members remain, with leader transfer or empty-party deletion as required. An unrelated independent waiting queue is withdrawn automatically only after a successful party action, including direct EzParty API calls. Tournament registration and spectating also remove incompatible recruitment parties automatically. The explicit Leave current party action remains for same-tag/different-mission cases. Active sessions and linked ready checks cannot be switched by recruitment menus.
