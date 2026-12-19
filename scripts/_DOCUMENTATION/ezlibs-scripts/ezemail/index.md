# 📄 `scripts/ezlibs-scripts/ezemail.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../ezlibs-scripts/ezemail.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 16 | `_preload_email_assets(player_id, mail)` |
| 30 | `_get_bucket(player_id)` |
| 38 | `_dbg(...)` |
| 44 | `_dbg_player(player_id, ...)` |
| 50 | `_percent_decode(s)` |
| 57 | `_get_tombstone_set()` |
| 89 | `_find_mail_in_bucket(bucket, email_id)` |
| 114 | `_mark_email_read(player_id, email_id)` |
| 134 | `_notify_new_mail(player_id, msg, delay_seconds)` |
| 148 | `send_msg()` |
| 163 | `ezemail.resend_all(player_id)` |
| 225 | `ezemail.send_once(player_id, mail, opts)` |
| 271 | `ezemail.send_temp(player_id, mail, opts)` |
| 297 | `ezemail.send_test_email(player_id, delay_seconds)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/logger/logger`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/ezconfig`, `scripts/ezlibs-scripts/ezannounce/ezannounce`

Net event subscriptions: `player_join`, `email_read`

Net API references: `get_player_mugshot`, `message_player`, `on`, `provide_asset_for_player`, `ring_player_hud`, `send_player_email`

> Static source scan: 350 lines, SHA-256 prefix `e3340301066fd3e7`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.

## Temporary email dispatch

`send_temp(player_id, mail, opts)` returns true when the native session mail send succeeds, false if it fails or is unavailable. It does not persist the email. The deployment announcement bridge uses `notify=false` to avoid opening a textbox during a battle or owned menu.
