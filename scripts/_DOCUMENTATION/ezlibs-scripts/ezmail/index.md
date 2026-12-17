# 📄 `scripts/ezlibs-scripts/ezmail.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../ezlibs-scripts/ezmail.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 16 | `_preload_email_assets(player_id, mail)` |
| 30 | `_get_bucket(player_id)` |
| 38 | `_dbg(...)` |
| 44 | `_percent_decode(s)` |
| 51 | `_get_tombstone_set()` |
| 83 | `_find_mail_in_bucket(bucket, email_id)` |
| 108 | `_mark_email_read(player_id, email_id)` |
| 128 | `_notify_new_mail(player_id, msg, delay_seconds)` |
| 142 | `send_msg()` |
| 157 | `ezemail.resend_all(player_id)` |
| 219 | `ezemail.send_once(player_id, mail, opts)` |
| 265 | `ezemail.send_temp(player_id, mail, opts)` |
| 287 | `ezemail.send_test_email(player_id, delay_seconds)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/logger/logger`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/ezconfig`, `scripts/ezlibs-scripts/ezannounce/ezannounce`

Net event subscriptions: `player_join`, `email_read`

Net API references: `get_player_mugshot`, `message_player`, `on`, `provide_asset_for_player`, `ring_player_hud`, `send_player_email`

> Static source scan: 340 lines, SHA-256 prefix `b3a252ad6661224c`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
