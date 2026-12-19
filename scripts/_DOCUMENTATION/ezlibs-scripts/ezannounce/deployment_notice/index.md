# Server update announcements

[🏠 Documentation home](../../../index.md) · [⬆ Ezannounce](../index.md) · [Source](../../../../ezlibs-scripts/ezannounce/deployment_notice.lua)

The canonical `ezannounce/ezannounce.lua` starts the deployment notice bridge automatically. The normal authored announcement feed is unchanged. Deployment notices are session-only emails (same maintenance example: icon 1, title Server Maintenance, sender Admin). Players online when the update is scheduled receive the initial email. Players joining later receive the remaining time. At approximately one minute remaining, a separate reminder is sent. Cancelled updates produce a cancellation email for players who received the warning.

The HUD rings on successful native mail dispatch. The message popup waits until the client is not battling, in a native widget, input-locked, or owned by a PlayerInterface session. Busy players still receive the email and HUD ring. No stale deployment mail is saved in ezmemory. Normal persistent announcements and tombstones are unaffected.

## Runtime protocol

The root-owned systemd monitor publishes a bounded plain-text file atomically at `/run/net-battle-server-repo-monitor/notice`. The server reads it every two seconds. Custom service names can set the `ONB_UPDATE_NOTICE_PATH` environment variable in the ONB service. The parser accepts only the protocol header, an attempt ID, the state (`pending`/`cancelled`) and the deadline (UTC Unix seconds). Invalid/expired notices are ignored; no Lua code is evaluated.

The bridge writes an atomic `ack/ack` file adjacent to the notice under the monitor's service-user-owned ACK directory. The ACK contains the attempt ID and observed Unix time. A pending notice is acknowledged only when the native mail API has accepted the required notices for all current online players. Empty servers acknowledge too. ACKs indicate dispatch, not that players opened/read their messages. The monitor requires a fresh ACK before it stops the live service and waits at least 300 seconds after the initial acknowledgment.

## Developer API

- `start(email, bus)`: starts the singleton, idempotent asynchronous polling loop. The canonical ezannounce module invokes this.
- `new(email, bus, options?)`: creates a controller with `poll()` and `disconnect(player_id)`. Dependency overrides for tests include `path`, `clock`, `read_notice`, `ack` and `players`.
- `read_notice(path, now)`: parses the bounded data format; returns a notice table or nil.

## Verification

`scripts/ezlibs-scripts/tests/test_deployment_notice.lua` tests the real temporary email implementation with mock native calls, delivery failures, busy clients, late joins, reminder deduplication, cancellation, file parsing, and the actual ACK file writer. Real ONB client presentation and systemd/file permissions require a live droplet test. See the root `REPO_MONITOR_SETUP.md` for installation and recovery.
