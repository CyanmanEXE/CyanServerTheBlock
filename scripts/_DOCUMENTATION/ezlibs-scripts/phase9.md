# Phase 9 integration audit

[MenuAPI developer guide](../net-games/menuAPI/README.md) · [EZLibs dependencies](MODULE_DEPENDENCIES.md)

## Findings

The server contains 409 Lua files before cleanup and 403 afterward. The six root files below have replacements in the current dispatcher. The only direct root dependency among them is the old pushback module importing the old triggers module. Retire them together. The cleanup checks all eligible paths before moving any.

| Root file under scripts/ezlibs-scripts | Current module under scripts |
|---|---|
| ezlogger.lua | logger/logger.lua |
| ezannounce.lua | ezlibs-scripts/ezannounce/ezannounce.lua |
| ezbottriggers.lua | ezlibs-scripts/eztriggers/ezbottriggers.lua |
| ezpushback.lua | ezlibs-scripts/eznpcs/ezpushback.lua |
| eztriggers.lua | ezlibs-scripts/eztriggers/eztriggers.lua |
| ezmail.lua | ezlibs-scripts/ezemail.lua |

Both announcement feeds are identical in the snapshot. Keep both. ezemail reads deletion markers from the root feed and the announcer watches the nested feed. Check any updater or administrative writer before unifying those paths. Neither feed is included in this patch. The delivery system on the deployed server was not exercised.

Keep ezmenus for the once-item BBS interaction, both avatar utility trees for their separate imports, and ezchristmas as an optional seasonal component. Keep the party adapters and the legacy Liberation menu entry point. The optional scripts/ezlibs-custom/pets.lua module referenced through safe_require in events/eznpcs_onceitem.lua is absent. Pet management needs that module. No substitute was added.

## Integration changes

- FootBomb's mode, opponent and waiting lists use ordinary navigation. A fresh Confirm after settling now works with a direction inherited from approaching the referee. Adjustments retain settings isolation. The previous PvE Ready fix remains in place.
- The free-camera test locates Phase 7 prompt and arrow IDs. When the selected actor disappears, it checks manual control at the last viewed point before reopening the live roster. The trace test enables tracing only inside its fixture and uses an in-memory log.
- The MenuAPI guide links the eight implementation phases by task. Player-interface retains camera and input ownership. ActivityAPI retains authoritative party and lobby validation.

## Verification limits

59 standalone offline test programs passed in the updated snapshot with the legacy files present and after moving them. The count excludes the input-owner fixture, demo scripts and server-only test entry points. Tests use simulated engine calls. The full post-cleanup tree parses under Lua 5.4. Six pre-existing avatar parser files use Lua 5.4 constant declarations that a Lua 5.3 parser rejected. The patch leaves those files unchanged.

The dependency scan checks literal imports. Computed paths, separately installed plugins, external scripts and live server configuration may differ. Review local integrations before applying cleanup. A cold start and multiplayer checks remain necessary.

## Live checks

1. Start the server from a stopped state and check startup logs for module errors. Exercise a location trigger, bot trigger and NPC pushback.
2. Verify BBS access and announcement delivery on a test account. Confirm a previously deleted message stays deleted.
3. Approach the FootBomb referee with Right held, release the opening A press and confirm mode. Check score and toggle controls on the setup form.
4. Run solo PvE Ready, then a multiplayer tracking session with target departure. Check a tournament takeover from a nested menu and verify the HUD and input return.
