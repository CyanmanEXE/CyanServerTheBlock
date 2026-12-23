# 🏆 Tournament board menu

[🏠 Documentation home](../index.md) · [Tournament guide](readme.md)

The board menu is a live MenuAPI view of tournament registration, not a social party browser. Registration and launch are owned by `tournament-manager.lua` and EzLobby. The nonselectable roster appears above actions with mugshots, two fixed columns at every roster size. Host names are green; other members use the normal blue highlight color. No host asterisk is necessary.

## Waiting member management

On a hosted board, the current waiting host can choose **Kick member**, select a registered player or waiting spectator, and confirm removal. The shared MenuAPI child uses exact reservation tokens and rechecks the host and open lobby before mutating membership. Selecting Back or pressing B cancels. The board refreshes the counts and NPC shortage against the remaining roster. Scheduled/public automatic boards retain their existing admission policies; registration order alone does not grant ejection powers. Launching and active tournaments cannot be kicked through this menu.

## UI-only feedback and activity switching

Tournament registration, withdrawal, spectating, schedule countdown and bracket progression use the existing interface; there are no native tournament message textboxes; the explicit custom title and hex-color text-entry prompts are the only native inputs. Admission or start failures appear as nonselectable status rows in the lobby (for example, Need 1 more NPC.), and the player can retry or open Settings without dismissing a message box. The live schedule countdown replaces unsolicited registration/five-minute announcements. Champion indication, cheer and configured money rewards are retained; no separate prize textbox opens.

Registering, Spectate Next and Spectate replace an unrelated party tag and any independent waiting registration in another activity only after valid admission. Other party members retain their seats; empty nonpersistent parties/lobbies are cleaned up. Tournament board queues themselves remain persistent for future tournaments. Same-activity queue changes still require explicit withdrawal; launching/active games and linked ready checks are protected. Spectators reserve an activity seat too; waiting spectators can stop spectating explicitly. Active matches and active spectators remain reserved until their tournament cleanup. Scheduled starts use the live EzLobby roster. Tournament participant and spectator membership has no duplicate index; bracket records track gameplay only. The shared battle wrappers check the exact reservation before applying tournament HP/input settings and before invoking PvP/PvE, so stale bracket entries cannot start a battle in another activity.

## Registration and rules

On a board with `Board Type = hosted`, the first registered player is the host. Register and select **Battle Settings** to configure matches or **Board Visuals** to configure presentation. The two menus are separate, and Battle Settings starts with Match format. Use Up/Down to focus a row and Left/Right to change its value directly; no separate value-selection screens are needed. Changes take effect immediately on the waiting lobby and are visible in other players' rule views.

- Match format and all categorical board appearance fields wrap through their supported choices.
- Best of, Wins required, Battle HP and Timeout / battle use bounded ordered choices. Battle HP changes by 100 and includes Current HP below 100 HP. The visible series-count field follows the selected format; Best of 1 remains a valid single-battle series.
- Press A on an adjustable value to restore that field's board default, except color rows (enter a custom RGB hex value). Press A on Title text to enter a new custom title. The **Reset defaults** action restores only the current menu's defaults, including the NPC pool for Battle Settings. **NPC opponents** opens the only settings submenu.
- Press B or select Back to return to the lobby, keeping the already applied settings. Select **Start** when ready.

The settings menu uses MenuAPI's settings input policy: physical-axis isolation, vertical navigation priority, guarded A/B presses and the shared delayed repeat cadence. A diagonal or held horizontal component cannot change the next row when navigating vertically.

Waiting non-hosts, unregistered players and spectators can select **View Rules** to inspect current rules without editing them. The view opens at the first rule, not Back. Up/Down browse the read-only rows one line at a time, with no cursor on inert text. All rules contribute to the fixed-size viewport scrollbar; Back becomes selectable when it enters view, and B returns at any time. Editable Settings skips informational rows for selection and counts all rows for its scrollbar. Other board types retain their existing automatic start behavior and expose read-only rules.

The lobby uses browse navigation too, but its scrollbar counts selectable
actions only by default. Roster, notice and countdown rows remain physically
visible and scrollable; they do not contribute to the scrollbar's count or
progress. The fixed outer width is retained even when the track is hidden.
The editable settings screen and NPC toggle list use selectable-row navigation. The NPC list retains its own ordinary input policy. All current actionable rows use the MenuAPI highlight tint.
The scrollbar indicates position without adding a row range to the header.
The rules and settings titles remain unchanged while scrolling; the NPC
selector retains its live allowed count and shortage, and the lobby retains
its player-capacity count.

| Setting | Host choices |
|---|---|
| Match format | Single battle, Best of, First to wins |
| Best of | 1, 3, 5, 7, 9; play N−1 initial battles (one when N=1), then a deciding battle only if tied |
| Wins required | 2–5 wins in First to wins format; stops as soon as the target is reached |
| Timeout / battle | 1, 2, 3, 5, 10, 15, 20 or 30 minutes per actual battle |
| Battle HP | Current HP, or 100–3000 HP in steps of 100 (temporarily force every human fighter to the chosen amount) |
| NPC opponents | Toggle individual registered NPCs, Allow all, Allow none, or Board default |
| Background | Seven BN4 gradients and eight original solid/checkered backgrounds |
| Grid | Match background, No grid, or any of the seven independently animated BN4 grids |
| Topper | BN4, BN4.5 |
| Mug frame | Animated, Simple |
| Bracket color | RGB presets or custom hex; controls both the tree and temporary concealment |
| Progress color | RGB presets or custom hex; applies to every tier's fill |
| Reveal animation | Enabled or Disabled |
| Title banner | Four authored banners, Custom title |
| Banner color | Color presets; press A for a custom six-digit RGB hex value (Custom title only) |
| Title text | Press A to type a 1–30 character custom title (Custom title only) |
| Title font | Thick, Thin, Small, Wide, Tiny, Shimmer (Custom title only) |
| Text color | RGB presets or custom hex (Custom title only) |

Authored map settings are defaults. Even authored best-of values normalize to the preceding odd number; authored HP defaults use the same supported 100-step range. Reward amounts, GP stakes, schedule and player cap remain server-controlled. The settings/rules menu displays whether battle rewards are enabled and the configured Money/BugFrags per match-winning battle as read-only rows. See [Tournament battle rewards](BATTLE_REWARDS.md) for the board settings; the default is disabled, including skipping the native results scene after each NPC battle. Existing timeout result policies are unchanged; a PvP timeout may still use the existing random-battle-result fallback. Battle HP applies to every human fighter in both PvP and player-versus-NPC encounters. NPC health is unchanged. The original current and maximum HP are restored after each completed battle or failed initiation; when a battle times out but is still running, restoration waits for the actual battle-completion callback. Current HP mode does not force or restore HP. The existing pvp_hp/force_pvp_hp API and Tiled property names are retained. Each fight gets the configured timeout, including any decider. The tournament orphan cleanup limit scales to the three-round maximum battle budget.

## Board appearance

The background and grid animate independently; matching the background selects its paired grid if present, otherwise no grid. All existing named themes remain available. The board uses an authored banner unchanged for the four standard titles. The custom title uses one bright grayscale 9-slice 240×24 virtual-pixel base, a pair of stretchable 3-slice decals, and centered Displayer text. The text scales down only if needed to fit. Title font and text color are independent of the banner color. Colors can be selected with Left/Right or entered as RRGGBB or #RRGGBB using A. Preset colors show their names, including Deep Purple and Charcoal. Other RGB values show Custom in the selected color; press A to view or edit the actual value. A canceled prompt does not change the lobby. Host authority is rechecked after typing, and the settings menu is reopened only if the waiting lobby is still valid. The reopened menu restores the edited title or color row and its prior scroll position, including when input is canceled. Invalid input keeps the old value and reopens at the same field with an explanatory header. Returning to the lobby restores the prior action. Returning to either settings section within the same board interaction restores its own selection and scroll position. **Reset defaults** restores only that section.

### Path colors and reveal

The canonical bracket and moving concealment mask are pure-white, binary-alpha textures, always tinted with the same Bracket color. The mask starts completely concealing the path and gradually reveals its animated fill and outline. Both fill and outline lie within the original bracket silhouette, so the concealed pixels blend exactly into the tree. All three tiers share the host's Progress color, but the fill's five grayscale brightness levels (119, 153, 187, 221, 255) preserve its animated bands. The separate white outline layer always inherits the bracket color. It is revealed with the fill and remains unchanged when the fill switches to a darker static elimination state. It cannot be edited or unlinked.

Existing Tiled boards may keep Board Bracket (blue_moon or red_sun) for a default RGB when Board Bracket Color is absent. Board Path Overlay accepts mask or none; the previous enabled style names are interpreted as mask. Explicit Board Bracket Color and Board Progress Color are preferred for new maps. The obsolete Board Outline Color property is ignored; remove it from maps when convenient.

All selected art is included in the launch snapshot; it is not a per-viewer preference. The join-prewarm manifest supplies the individual textures and animations, not the original combined progress atlases.

## Selecting NPC opponents

Choose **NPC opponents** in Battle Settings. This pushes a child MenuAPI screen; Back/B restores the same parent settings menu, selected row and scroll position, with the allowed count refreshed. Each NPC row shows its catalog mugshot to the left of its name at the same quarter-size scale as the EZParty browser (0.5 sprite scale relative to normal 2.0), with the name vertically aligned and On/Off status on the right. Portraits use the tournament bracket’s existing shared `mug.anim` UI state; action rows have no portrait. The existing MenuAPI sprite lifecycle replaces portraits as the list scrolls and clears them when closed. Press A on an NPC to toggle On/Off without closing the list, or use Allow all/Allow none/Board default. The header displays the allowed count and the additional NPCs needed (max(0, 8 − registered players − enabled NPCs)) for the live roster. The start error reports the same shortage. The default pool is the entire registered NPC catalog. A full eight-player bracket needs zero NPCs. A partial bracket can start only if enough distinct allowed NPCs exist to fill its empty slots; excluded NPCs are never added as a fallback.

## Layout and updates

All screens use the same 180 virtual-pixel panel width, liberation theme and scrollbar-backed artwork. The roster screen fits its rows on screen (up to nine visible); settings and NPC lists use up to six visible rows and scroll rather than compressing long lists. Adjustable value columns reserve the longest supported labels and values, maintaining a consistent width, arrow positions and text size as settings change. The lobby shows its current match format beside Battle Settings/View Rules. The board adapter polls every 0.2 seconds and refreshes changed rows while preserving the selected row and valid scroll position. The selected action and host authority are checked again before mutation. Changing area, losing host authority while editing, or replacing/launching the lobby closes the affected settings screen and its NPC child, if open.

Settings overrides are held in EzLobby, so rescanning Tiled properties does not erase the current group's changes. They survive host transfer and are locked into a tournament config snapshot on launch. After the tournament completes or all registered players leave, the next group begins with the board defaults.

[Board menu source](board-menu/index.md) · [Host settings](host-settings/index.md) · [Manager source and API](tournament-manager/index.md) · [Activity API](../PARTY_API.md)
