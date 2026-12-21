# 🎮 Universal party browser

[🏠 Documentation home](index.md) · [Party API](PARTY_API.md) · [Map interactions](PARTY_INTERACTIONS.md)

## Player flow

`Recruitment.prompt` and `Recruitment.browse` open the same live MenuAPI list. Four rows are visible; the list scrolls, with Create party (when unaffiliated or in another activity) and Cancel actions. Each party row displays the leader mugshot, nickname and reserved member count. A selects an offset options menu; Cancel returns to the list. Successful create/join/leave/visibility/kick actions refresh the root rather than transferring the player. The current party is visible even if private. The service validates scope and membership again on confirmation and displays errors in the child menu.

```lua
local Recruitment = require("scripts/ezlibs-scripts/ezparty-interactions")
Recruitment.browse(player_id, {
    region_id = region_id,
    menu_options = {
        width = 180, row_advance = 15, mugshot_scale = 0.5,
        popup_offset_x = 30, popup_offset_y = 8,
        title = "Available Parties", anchor = "center",
        default_color = {r=55,g=70,b=80,color_mode=2},
        highlight_color = {r=35,g=90,b=180,color_mode=2},
    }
})
```

## Rosters and member management

Party and hosted tournament lobby rosters display mugshots and nicknames in two fixed columns. The leader/host uses green text (`18,112,56`, color mode 2); all other members use the normal blue highlight color (`35,90,180`, color mode 2, or the supplied highlight color). There is no `* You:` prefix or leader asterisk. The browser header remains **Available Parties** whether or not the viewer belongs to a party (unless a caller explicitly supplies a custom title). The green Your party row and member count identify the current party in the body; the Golden Prog party overview remains a separate view with its role/capacity header.

The waiting leader sees **Kick member** in their own party options if another removable seat exists. The Golden Prog's party overview and hosted tournament board expose the same action. Select a player in the scrollable, single-column member list, then confirm **Kick member**; Back is the default focus on the confirmation. B returns without removing anyone. The centered member-management menu temporarily hides the party browser and its offset options popup using MenuAPI’s `hide_ancestors=true`. Closing it restores the preceding menu and selection without leaving any kick-menu text, portraits or panel sprites behind. Invalid recruitment scope or an area transfer closes the entire browser stack. The leader cannot select themselves, guests cannot open management, and the UI revalidates the exact roster, role and membership token before removing anyone. Offline party reservations may also be removed; independent lobby kicks include waiting spectators. Kicking releases the seat, not the player's connection, and is not a permanent ban.

### Shared API

```lua
local PartyMenu = require("scripts/ezlibs-scripts/ezparty-menu")
local options = {
    kind = "party",             -- "lobby" for a waiting activity lobby
    id = party.id,              -- exact PartyAPI or LobbyAPI ID
    valid = function() return still_in_scope() end,
    -- parent = MenuAPI.get_state(player_id), -- optional exact parent
}
if PartyMenu.can_kick(player_id, options) then
    local result = Async.await(PartyMenu.kick_menu(player_id, options))
    -- result.player_id is the removed member; nil means no removal.
end
```

`PartyMenu.roster_rows(party, viewer, opts?)` and `lobby_roster_rows(lobby, viewer, opts?)` return passive, two-column rows; `kick_menu` is the selectable management UI. Both the parent browser and child management screen refresh only when content changes. Management is limited to waiting rosters, never an active match. Linked Liberation team selection explicitly removes the target from the source party and closes its frozen ready check; select the mission again with the remaining roster. Independent lobbies retain their existing start policies.

## Integration

`list_visible(player_id, region_id, filter)` returns candidate records with party, invite and joinable fields. `party_filter` is a synchronous predicate. `EzPartyMenu.select(pid,candidates,opts)` is the lower-level UI promise; `candidates`, `get_actions`, `options_for`, `apply`, and `valid` callbacks support live state. The root polls every 0.2 seconds, updates changed rows via `Menu.set_rows(pid,rows,true)`, and defers refresh while a child owns the stack. Transfer or invalid scope closes the menu. The recruitment service owns mutations; MenuAPI owns rendering and cleanup.

[Browser source reference](ezlibs-scripts/ezparty-menu/index.md) · [Recruitment source reference](ezlibs-scripts/ezparty-interactions/index.md)

## Activity and mission labels

The recruitment browser filters by the activity and optional mission destination supplied by its recruitment context. A tagged Liberation party displays its mission area ID alongside the leader name. Remote parties shown by the Golden Prog cannot be joined until both players are in the same map. Confirm **Switch & create** or **Switch & join** to replace a party of another activity tag automatically. A failed or canceled action leaves the old party intact. Other members remain, with leader transfer or empty-party deletion as required. An unrelated independent waiting queue is withdrawn automatically only after a successful party action, including direct EzParty API calls. Tournament registration and spectating also remove incompatible recruitment parties automatically. The explicit Leave current party action remains for same-tag/different-mission cases. Active sessions and linked ready checks cannot be switched by recruitment menus.
