# 🏆 Tournament board menu

[🏠 Documentation home](../index.md) · [Tournament guide](readme.md)

The board menu is a live MenuAPI view of tournament registration, not a social party browser. Registration and launch are owned by `tournament-manager.lua` and EzLobby. The nonselectable roster appears above actions with mugshots, one column for up to four members and two columns for five to eight members. Host names carry ` *`.

## UI-only feedback and activity switching

Tournament registration, withdrawal, spectating, schedule countdown and bracket progression use the existing interface; there are no native tournament textboxes. Admission or start failures appear as nonselectable status rows in the lobby (for example, Need 1 more NPC.), and the player can retry or open Settings without dismissing a message box. The live schedule countdown replaces unsolicited registration/five-minute announcements. Champion indication, cheer and configured money rewards are retained; no separate prize textbox opens.

Registering, Spectate Next and Spectate replace an unrelated party tag and any independent waiting registration in another activity only after valid admission. Other party members retain their seats; empty nonpersistent parties/lobbies are cleaned up. Tournament board queues themselves remain persistent for future tournaments. Same-activity queue changes still require explicit withdrawal; launching/active games and linked ready checks are protected. Spectators reserve an activity seat too; waiting spectators can stop spectating explicitly. Active matches and active spectators remain reserved until their tournament cleanup. Scheduled starts use the live EzLobby roster. Tournament participant and spectator membership has no duplicate index; bracket records track gameplay only. The shared battle wrappers check the exact reservation before applying tournament HP/input settings and before invoking PvP/PvE, so stale bracket entries cannot start a battle in another activity.

## Registration and rules

On a board with `Board Type = hosted`, the first registered player is the host. Register, select **Settings**, select a field, then confirm a value. Each confirmed value is applied immediately. **Board default** clears that field's override; **Reset to board defaults** clears all overrides. Back/B leaves the current screen without applying an unconfirmed choice. The host can return to the lobby and select **Start**.

Waiting non-hosts, unregistered players and spectators can select **View Rules** to inspect current rules without editing them. Other board types retain their existing automatic start behavior and expose read-only rules.

| Setting | Host choices |
|---|---|
| Match format | Single battle, Best of, First to wins |
| Best of | 1, 3, 5, 7, 9; play N−1 initial battles (one when N=1), then a deciding battle only if tied |
| Wins required | 2–5 wins in First to wins format; stops as soon as the target is reached |
| Timeout / battle | 1, 2, 3, 5, 10, 15, 20 or 30 minutes per actual battle |
| Battle HP | Current HP, or 100–3000 HP in steps of 100 (temporarily force every human fighter to the chosen amount) |
| NPC opponents | Toggle individual registered NPCs, Allow all, Allow none, or Board default |
| Bracket color | Red orange, Blue, Green, Pink yellow, Pink, Lemon lime, Green blue |
| Title banner | Free Tourney, Den Battle, Eagle, Red Sun |

Authored map settings are defaults. Even authored best-of values normalize to the preceding odd number; authored HP defaults use the same supported 100-step range. Reward amounts, GP stakes, schedule and player cap remain server-controlled. Existing timeout result policies are unchanged; a PvP timeout may still use the existing random-battle-result fallback. Battle HP applies to every human fighter in both PvP and player-versus-NPC encounters. NPC health is unchanged. The original current and maximum HP are restored after each completed battle or failed initiation; when a battle times out but is still running, restoration waits for the actual battle-completion callback. Current HP mode does not force or restore HP. The existing pvp_hp/force_pvp_hp API and Tiled property names are retained. Each fight gets the configured timeout, including any decider. The tournament orphan cleanup limit scales to the three-round maximum battle budget.

## Selecting NPC opponents

Choose **NPC opponents** in Settings. Each NPC row shows its catalog mugshot to the left of its name at the same quarter-size scale as the EZParty browser (0.5 sprite scale relative to normal 2.0), with the name vertically aligned and On/Off status on the right. Portraits use the tournament bracket’s existing shared `mug.anim` UI state; action rows have no portrait. The existing MenuAPI sprite lifecycle replaces portraits as the list scrolls and clears them when closed. Press A on an NPC to toggle On/Off without closing the list, or use Allow all/Allow none/Board default. The header displays the allowed count and the additional NPCs needed (max(0, 8 − registered players − enabled NPCs)) for the live roster. The start error reports the same shortage. The default pool is the entire registered NPC catalog. A full eight-player bracket needs zero NPCs. A partial bracket can start only if enough distinct allowed NPCs exist to fill its empty slots; excluded NPCs are never added as a fallback.

## Layout and updates

All screens use the same 180 virtual-pixel panel width, liberation theme and scrollbar-backed artwork. The roster screen fits its rows on screen (up to nine visible); settings and value lists use up to six visible rows and scroll rather than compressing long lists. The lobby shows its current best-of beside Settings/View Rules. Asterisks mark current choices. The board adapter polls every 0.2 seconds and refreshes changed rows while preserving the selected row and valid scroll position. The selected action and host authority are checked again before mutation. Changing area, losing authority while choosing a value, or replacing/launching the lobby closes the affected settings screen.

Settings overrides are held in EzLobby, so rescanning Tiled properties does not erase the current group's changes. They survive host transfer and are locked into a tournament config snapshot on launch. After the tournament completes or all registered players leave, the next group begins with the board defaults.

[Board menu source](board-menu/index.md) · [Host settings](host-settings/index.md) · [Manager source and API](tournament-manager/index.md) · [Activity API](../PARTY_API.md)
