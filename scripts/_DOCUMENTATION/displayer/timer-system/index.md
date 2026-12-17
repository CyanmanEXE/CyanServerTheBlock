# 📄 `scripts/displayer/timer-system.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../displayer/timer-system.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 7 | `Timer:init()` |
| 48 | `Timer:handlePlayerJoin(player_id)` |
| 63 | `Timer:handlePlayerLeave(player_id)` |
| 70 | `Timer:updateTimers(delta)` |
| 210 | `Timer:emitToAllPlayers(event_name, data)` |
| 224 | `Timer:pausePlayerTimer(player_id, timer_id)` |
| 230 | `Timer:resumePlayerTimer(player_id, timer_id)` |
| 236 | `Timer:pausePlayerCountdown(player_id, countdown_id)` |
| 242 | `Timer:resumePlayerCountdown(player_id, countdown_id)` |
| 248 | `Timer:removePlayerTimer(player_id, timer_id)` |
| 254 | `Timer:removePlayerCountdown(player_id, countdown_id)` |
| 260 | `Timer:createGlobalTimer(timer_id, duration, callback, loop)` |
| 284 | `Timer:createGlobalCountdown(countdown_id, duration, callback, loop)` |
| 307 | `Timer:pauseGlobalTimer(timer_id)` |
| 314 | `Timer:resumeGlobalTimer(timer_id)` |
| 321 | `Timer:pauseGlobalCountdown(countdown_id)` |
| 328 | `Timer:resumeGlobalCountdown(countdown_id)` |
| 335 | `Timer:removeGlobalTimer(timer_id)` |
| 344 | `Timer:removeGlobalCountdown(countdown_id)` |
| 353 | `Timer:getGlobalTimer(timer_id)` |
| 357 | `Timer:getGlobalCountdown(countdown_id)` |
| 362 | `Timer:syncGlobalTimers(player_id)` |
| 392 | `Timer:createPlayerTimer(player_id, timer_id, duration, callback, loop)` |
| 422 | `Timer:createPlayerCountdown(player_id, countdown_id, duration, callback, loop)` |
| 452 | `Timer:getAllGlobalTimers()` |
| 456 | `Timer:getAllGlobalCountdowns()` |
| 460 | `Timer:clearAllGlobalTimers()` |
| 466 | `Timer:clearAllGlobalCountdowns()` |
| 472 | `Timer:getPlayerTimer(player_id, timer_id)` |
| 479 | `Timer:getPlayerCountdown(player_id, countdown_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/displayer/logging`

Net event subscriptions: `player_join`, `tick`, `player_disconnect`

Net API references: `emit`, `on`

> Static source scan: 490 lines, SHA-256 prefix `a762ab6e060ef020`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
