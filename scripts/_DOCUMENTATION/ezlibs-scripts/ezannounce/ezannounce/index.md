# 📄 `scripts/ezlibs-scripts/ezannounce/ezannounce.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../ezlibs-scripts/ezannounce/ezannounce.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 45 | `_get_email_bucket(player_id)` |
| 53 | `_is_active(ann, now)` |
| 60 | `_feed_signature(feed)` |
| 69 | `_reload_feed()` |
| 92 | `ezannounce.get_feed()` |
| 99 | `ezannounce.send_missing(player_id)` |
| 172 | `ezannounce.broadcast_missing_to_online()` |
| 178 | `ezannounce.start_watch(interval)` |
| 183 | `loop()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/logger/logger`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/ezemail`, `scripts/ezlibs-scripts/ezbus`

Net event subscriptions: `player_disconnect`

Net API references: `on`

> Static source scan: 199 lines, SHA-256 prefix `f3f672f81a51f746`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
