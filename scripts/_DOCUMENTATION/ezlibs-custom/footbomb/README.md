# ⚽ FootBomb

[🏠 Documentation home](../../index.md) · [⬆ FootBomb components](index.md)

FootBomb is a two-Navi penalty-kick minigame. The roles alternate each round.
It supports VS NPC and VS Player, private map instances, configurable match
rules, ball/Navi skin selection and guarded input.

## 🎮 Match setup

Interact with a FootBomb referee in a source area. Choose VS NPC, VS Player,
Explanation or Cancel. The host sets the rules in the scrollable setup
menu. A second player joining a waiting lobby uses the host's settings.

| Setting | Default | Control |
|---|---:|---|
| Winning Score | 10 (or referee's Tiled Points to Win) | Left/Right: 1–999 |
| Grace | On | A or Left/Right: toggle |
| Power-Ups | On | A or Left/Right: toggle |
| Small Bomb Pts | 1 | Left/Right: 1–99 |
| Big Bomb Pts | 3 | Left/Right: 1–99 |

Up/Down moves among rows. A selects Start Match; B cancels setup without
starting a lobby. Each bomb value is independently adjustable.

The referee uses MenuAPI's opt-in settings input policy. A deliberate
direction press acts immediately; numeric adjustments and list navigation
repeat after 0.42 seconds, then every 0.16 seconds while held. Toggles
never repeat. Releasing a diagonal into a held Left/Right cannot change
the next row's value: both horizontal directions must first be released.
Opposing directions are ignored until their axis is released. Release the
D-pad before pressing A/B. Menu entry and focus return discard held input
and stale presses; late held-button packets do not rearm confirmation.
A genuine release and re-press works without additional neutral polling
ticks, even during the short opening guard. The first fresh A/B after
settling is accepted immediately. Directional settings protections
remain specific to the referee; all menus and FootBomb selectors share
the responsive button policy.

With Grace off, reaching or exceeding the winning score ends the match.
With Grace on, the trailing player gets a final chance; a tie continues
the match, and overtaking the leader switches the final chance to the
other player. Multi-point rounds use the actual accumulated scores.

## 🎲 Round power-ups

After the skins are confirmed, the first round begins with one power-up
selection per role. After each round, roles swap and fresh offers are
generated. Each player receives three different options randomly sampled
from their role's pool. Both players can choose concurrently; the opponent
does not receive your menu selection. Press A to select. While a power-up
menu is active, B does not skip the selection. NPCs choose randomly from their own
three role-specific offers automatically every round, independently of
the human selection. No NPC menu or confirmation is required. Once both have chosen, the bomb and Navis
are prepared behind the camera fade before the direction phase begins.

| Kicker | Effect |
|---|---|
| Big Bomb | Uses Big-Bomb instead of Small-Bomb, making the round worth the configured large-bomb value. |
| Power Kick | Scores even against a correctly guessed direction unless Power Guard is selected. An uncaught Power Kick has a deliberately faster flight. |
| Trick Shot | If the defender selects the exact shot lane, redirects to an adjacent lane unless Wide Guard is selected. |
| Bonus Point | Adds 1 point for a successful goal. |
| Standard Kick | No modifier. |

| Defender | Effect |
|---|---|
| Bomb Guard | Reduces a Big Bomb's point value to the configured small-bomb value, regardless of who scores. |
| Power Guard | Neutralizes Power Kick's bypass; the defender must still choose the correct lane. |
| Wide Guard | Covers the chosen lane and its adjacent lane(s); prevents exact-read Trick Shot redirection. |
| Bonus Catch | Adds 1 point for a successful catch. |
| Standard Guard | No modifier. |

The winning side receives the relevant bomb value, including 3 points for
catching a default Big Bomb unless Bomb Guard was used. Bonus abilities
add 1 only on their own successful outcome. Trick Shot redirects Left or
Right to Up, and Up to Left. There is no random failure roll after choices
are locked. Wide Guard catches animate to the actual ball lane.

A successful Power Kick is the only flight-speed exception; ordinary
shots preserve the existing synchronized flight and catch timeline.
During direction selection, the player's selected ability is visible in a
small label. After resolution, both abilities and the earned score are
shown with the scoreboard during the transition. All choices expire
before the next round. Switching Power-Ups off skips the menu and always
uses the configured small-bomb value.

## 🕹 Selection controls and input handoffs

| Phase | Navigation | Confirm (A) | Cancel (B) |
|---|---|---|---|
| Ball skin | Left/Right | Lock ball, proceed to Navi | No action |
| Navi visual | Up/Down | Yes/No confirmation | Return to ball selection |
| Power-up | Up/Down | Lock one of three choices | No action |
| Direction | Left/Up/Right | Yes/No confirmation after selecting | No action |
| Yes/No | Up/Down | Accept highlighted answer | Return to selector |

Skin and direction selectors use the shared MenuAPI polling guard. All
confirmation and power-up menus are child sessions of the match's
PlayerControl session. Held Confirm, Cancel, incompatible directional
inputs and stale inputs after navigation or a phase change are discarded.
A genuine release and re-press is recognized between polls; the guard
does not impose additional idle ticks before accepting a new A or B.
The parent match retains camera/input ownership until the match ends.
Menus and labels are erased on completion, disconnect, transfer or
match teardown.

## 🖼 Role labels and HUD

The Kicker and Defender use the same measured fixed-width and fixed-height
9-slice envelope, with role-specific textures and icons. It includes the
widest actual text, largest actual sprite frame at 2× scale, minimum
icon/text gap and both levels of padding. The icons remain at the padded
left and right edges, and the label is horizontally and vertically
centered without a second text alignment offset. The rectangle remains
centered on the physical screen and its bottom does not exceed the screen.

Passive selector text panels use MenuAPI's hp-indicator artwork and
160/255 background opacity. The direction confirmation prompt remains
between the arrows and the ball; the power-up reminder uses the top of
the screen. Scoreboard numbers scale down together if necessary for
larger scores.

## 🔗 Related components

- [Map setup](AREA_SETUP.md): source referee and instance template objects.
- [Result timing](TIMING.md): flight, jump and camera timing.
- [Power-up rules and API](powerups/index.md).
- [Role-panel layout](role_panel_layout/index.md).
- [Referee menus](referee_menu/index.md).
- [Selector input](selector_input/index.md).
- [Controller](main/index.md).
- [Configuration](constants/index.md).

## 🧪 Verification

Run the tests in `scripts/ezlibs-custom/footbomb/tests/` from the server
root with Lua. The shared MenuAPI input-owner fixture also exercises the
actual referee settings and child menus. Offline tests use synthetic
engine assets where necessary; verify the real icon artwork, camera fade,
power-up menu visibility, catch attachment, and both player modes in the
OpenNetBattle client.
