# 📄 `scripts/displayer/timer-display.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../displayer/timer-display.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 20 | `dump(o)` |
| 33 | `TimerDisplay:init()` |
| 250 | `TimerDisplay:createPlayerTimerDisplay(player_id, display_id, x, y, options)` |
| 260 | `TimerDisplay:createPlayerCountdownDisplay(player_id, display_id, x, y, options)` |
| 269 | `TimerDisplay:createGlobalTimerDisplay(display_id, x, y, options)` |
| 291 | `TimerDisplay:createGlobalCountdownDisplay(display_id, x, y, options)` |
| 313 | `TimerDisplay:_createDisplay(player_id, display_id, x, y, type, options)` |
| 345 | `TimerDisplay:updateTimerDisplay(player_id, display_id, seconds)` |
| 352 | `TimerDisplay:updateCountdownDisplay(player_id, display_id, seconds)` |
| 360 | `TimerDisplay:_updateDisplay(player_id, display_id, seconds, is_countdown)` |
| 483 | `TimerDisplay:removeDisplay(player_id, display_id)` |
| 503 | `TimerDisplay:setDisplayPosition(player_id, display_id, x, y)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/displayer/logging`, `scripts/displayer/font-system`, `scripts/displayer/timer-system`

Net event subscriptions: `timer_update`, `countdown_update`, `timer_remove`, `countdown_remove`, `timer_global_update`, `countdown_global_update`, `timer_global_create`, `countdown_global_create`, `timer_global_remove`, `countdown_global_remove`, `player_join`, `player_disconnect`

Net API references: `on`

> Static source scan: 530 lines, SHA-256 prefix `c97f39df1715232d`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
