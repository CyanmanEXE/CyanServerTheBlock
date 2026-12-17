# 🏆 Tournament board menu

[🏠 Documentation home](../index.md) · [Tournament guide](readme.md)

The board menu is a live MenuAPI view of tournament registration, not a social party browser. Registration and launch are owned by `tournament-manager.lua` and EzLobby. The nonselectable roster appears above actions with mugshots, one column for up to four members and two columns for five to eight members. Host names carry ` *`.

## Registration and rules

On a board with `Board Type = hosted`, the first registered player is the host. Register, select **Settings**, select a field, then confirm a value. Each confirmed value is applied immediately. **Board default** clears that field's override; **Reset to board defaults** clears all overrides. Back/B leaves the current screen without applying an unconfirmed choice. The host can return to the lobby and select **Start**.

Waiting non-hosts, unregistered players and spectators can select **View Rules** to inspect current rules without editing them. Other board types retain their existing automatic start behavior and expose read-only rules.

| Setting | Host choices |
|---|---|
| Match format | Single battle, Best of, First to wins |
| Best of | 1, 3, 5, 7, 9; play N−1 initial battles (one when N=1), then a deciding battle only if tied |
| Wins required | 2–5 wins in First to wins format; stops as soon as the target is reached |
| Timeout / battle | 1, 2, 3, 5, 10, 15, 20 or 30 minutes per actual battle |
| PvP HP | Current HP, or 100–3000 HP in steps of 100 (temporarily force both players to the chosen amount) |
| NPC opponents | Toggle individual registered NPCs, Allow all, Allow none, or Board default |
| Bracket color | Red orange, Blue, Green, Pink yellow, Pink, Lemon lime, Green blue |
| Title banner | Free Tourney, Den Battle, Eagle, Red Sun |

Authored map settings are defaults. Even authored best-of values normalize to the preceding odd number; authored HP defaults use the same supported 100-step range. Reward amounts, GP stakes, schedule and player cap remain server-controlled. Existing timeout result policies are unchanged; a PvP timeout may still use the existing random-battle-result fallback. HP configuration applies only to PvP, not NPC encounters. The original current and maximum HP are restored after each completed PvP battle. Each fight gets the configured timeout, including any decider. The tournament orphan cleanup limit scales to the three-round maximum battle budget.

## Selecting NPC opponents

Choose **NPC opponents** in Settings. Press A on an NPC to toggle On/Off without closing the list, or use Allow all/Allow none/Board default. The header displays allowed count and number needed for the live roster. The default pool is the entire registered NPC catalog. A full eight-player bracket needs zero NPCs. A partial bracket can start only if enough distinct allowed NPCs exist to fill its empty slots; excluded NPCs are never added as a fallback.

## Layout and updates

All screens use the same 180 virtual-pixel panel width, liberation theme and scrollbar-backed artwork. The roster screen fits its rows on screen (up to nine visible); settings and value lists use up to six visible rows and scroll rather than compressing long lists. The lobby shows its current best-of beside Settings/View Rules. Asterisks mark current choices. The board adapter polls every 0.2 seconds and refreshes changed rows while preserving the selected row and valid scroll position. The selected action and host authority are checked again before mutation. Changing area, losing authority while choosing a value, or replacing/launching the lobby closes the affected settings screen.

Settings overrides are held in EzLobby, so rescanning Tiled properties does not erase the current group's changes. They survive host transfer and are locked into a tournament config snapshot on launch. After the tournament completes or all registered players leave, the next group begins with the board defaults.

[Board menu source](board-menu/index.md) · [Host settings](host-settings/index.md) · [Manager source and API](tournament-manager/index.md) · [Activity API](../PARTY_API.md)
