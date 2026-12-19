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
| 202 | `ezannounce.start_deployment_watch()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/logger/logger`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/ezemail`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/ezannounce/deployment_notice`

Net event subscriptions: `player_disconnect`

Net API references: `on`

> Static source scan: 207 lines, SHA-256 prefix `d5e0b8db102bf70b`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.

## Deployment notices

`start_deployment_watch()` initializes the idempotent [deployment notice bridge](../deployment_notice/index.md), separate from the persistent authored feed.
