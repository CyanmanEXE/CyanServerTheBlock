# 🎮 Universal party browser

[🏠 Documentation home](index.md) · [Party API](PARTY_API.md) · [Map interactions](PARTY_INTERACTIONS.md)

## Player flow

`Recruitment.prompt` and `Recruitment.browse` open the same live MenuAPI list. Four rows are visible; the list scrolls, with Create party (when unaffiliated or in another activity) and Cancel actions. Each party row displays the leader mugshot, nickname and reserved member count. A selects an offset options menu; Cancel returns to the list. Successful create/join/leave/visibility actions refresh the root rather than transferring the player. The current party is visible even if private. The service validates scope and membership again on confirmation and displays errors in the child menu.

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

`list_visible(player_id, region_id, filter)` returns candidate records with party, invite and joinable fields. `party_filter` is a synchronous predicate. `EzPartyMenu.select(pid,candidates,opts)` is the lower-level UI promise; `candidates`, `get_actions`, `options_for`, `apply`, and `valid` callbacks support live state. The root polls every 0.2 seconds, updates changed rows via `Menu.set_rows(pid,rows,true)`, and defers refresh while a child owns the stack. Transfer or invalid scope closes the menu. The recruitment service owns mutations; MenuAPI owns rendering and cleanup.

[Browser source reference](ezlibs-scripts/ezparty-menu/index.md) · [Recruitment source reference](ezlibs-scripts/ezparty-interactions/index.md)

## Activity and mission labels

The recruitment browser filters by the activity and optional mission destination supplied by its recruitment context. A tagged Liberation party displays its mission area ID alongside the leader name. Remote parties shown by the Golden Prog cannot be joined until both players are in the same map. Confirm **Switch & create** or **Switch & join** to replace a party of another activity tag automatically. A failed or canceled action leaves the old party intact. Other members remain, with leader transfer or empty-party deletion as required. An unrelated independent waiting queue is withdrawn automatically only after a successful party action, including direct EzParty API calls. Tournament registration and spectating also remove incompatible recruitment parties automatically. The explicit Leave current party action remains for same-tag/different-mission cases. Active sessions and linked ready checks cannot be switched by recruitment menus.
