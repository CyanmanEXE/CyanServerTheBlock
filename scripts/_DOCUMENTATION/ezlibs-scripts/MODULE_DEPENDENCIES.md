# EZLibs module dependencies

[EZLibs](index.md) · [Phase 9 migration table](phase9.md)

This inventory describes the cleaned tree. It lists direct literal imports including protected requires. Runtime paths built from variables, test modules and optional external plugins need separate review. The active dispatcher is main.lua. Both announcement feeds are retained.

| Lua source | Direct imports |
|---|---|
| [announcements_feed.lua](../../ezlibs-scripts/announcements_feed.lua) | — |
| [avatar_utils/avatar_utils.lua](../../ezlibs-scripts/avatar_utils/avatar_utils.lua) | `scripts/logger/logger`, `scripts/ezlibs-scripts/avatar_utils/lua_yes_parser/lib`, `scripts/ezlibs-scripts/avatar_utils/base64` |
| [avatar_utils/base64.lua](../../ezlibs-scripts/avatar_utils/base64.lua) | — |
| [avatar_utils/lua_yes_parser/example/main.lua](../../ezlibs-scripts/avatar_utils/lua_yes_parser/example/main.lua) | `lib` |
| [avatar_utils/lua_yes_parser/lib.lua](../../ezlibs-scripts/avatar_utils/lua_yes_parser/lib.lua) | `scripts/ezlibs-scripts/avatar_utils/lua_yes_parser/src/enums`, `scripts/ezlibs-scripts/avatar_utils/lua_yes_parser/src/element` |
| [avatar_utils/lua_yes_parser/src/element.lua](../../ezlibs-scripts/avatar_utils/lua_yes_parser/src/element.lua) | `scripts/ezlibs-scripts/avatar_utils/lua_yes_parser/src/enums`, `scripts/ezlibs-scripts/avatar_utils/lua_yes_parser/src/keyval`, `scripts/ezlibs-scripts/avatar_utils/lua_yes_parser/src/utils/trim` |
| [avatar_utils/lua_yes_parser/src/enums.lua](../../ezlibs-scripts/avatar_utils/lua_yes_parser/src/enums.lua) | — |
| [avatar_utils/lua_yes_parser/src/keyval.lua](../../ezlibs-scripts/avatar_utils/lua_yes_parser/src/keyval.lua) | — |
| [avatar_utils/lua_yes_parser/src/utils/trim.lua](../../ezlibs-scripts/avatar_utils/lua_yes_parser/src/utils/trim.lua) | — |
| [avatar_utils/main.lua](../../ezlibs-scripts/avatar_utils/main.lua) | `scripts/logger/logger`, `scripts/ezlibs-scripts/avatar_utils/avatar_utils` |
| [condition.lua](../../ezlibs-scripts/condition.lua) | `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/ezquests`, `scripts/ezlibs-scripts/helpers` |
| [direction.lua](../../ezlibs-scripts/direction.lua) | — |
| [ezannounce/announcements_feed.lua](../../ezlibs-scripts/ezannounce/announcements_feed.lua) | — |
| [ezannounce/ezannounce.lua](../../ezlibs-scripts/ezannounce/ezannounce.lua) | `scripts/logger/logger`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/ezemail`, `scripts/ezlibs-scripts/ezbus` |
| [ezbattle_results.lua](../../ezlibs-scripts/ezbattle_results.lua) | — |
| [ezbbs.lua](../../ezlibs-scripts/ezbbs.lua) | `scripts/logger/logger`, `scripts/libs/json`, `scripts/ezlibs-scripts/ezusers`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/ezconfig` |
| [ezbus.lua](../../ezlibs-scripts/ezbus.lua) | `scripts/ezlibs-scripts/ezemitter` |
| [ezbuttons.lua](../../ezlibs-scripts/ezbuttons.lua) | `scripts/player-interface/main`, `scripts/logger/logger`, `scripts/ezlibs-scripts/object_registry`, `scripts/ezlibs-scripts/eznpcs/eznpcs`, `scripts/ezlibs-scripts/eztriggers/eztriggers`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/ezcheckpoints`, `scripts/ezlibs-scripts/utils/eztiledutils`, `scripts/ezlibs-scripts/eztriggers/ezbottriggers`, `scripts.ezlibs-scripts.ezlibs-tiled-schema` |
| [ezcache.lua](../../ezlibs-scripts/ezcache.lua) | — |
| [ezcheckpoints.lua](../../ezlibs-scripts/ezcheckpoints.lua) | `scripts/player-interface/main`, `scripts/logger/logger`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/condition`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/utils/eztiledutils`, `scripts.ezlibs-scripts.ezlibs-tiled-schema` |
| [ezchristmas.lua](../../ezlibs-scripts/ezchristmas.lua) | `scripts/logger/logger`, `scripts/ezlibs-scripts/ezweather` |
| [ezconfig.lua](../../ezlibs-scripts/ezconfig.lua) | `scripts/logger/logger`, `ezlibs-config` |
| [ezcutscenes/ezcutscenes.lua](../../ezlibs-scripts/ezcutscenes/ezcutscenes.lua) | `scripts/player-interface/main`, `scripts/logger/logger`, `scripts/ezlibs-scripts/object_registry`, `scripts/ezlibs-scripts/ezcache`, `scripts/ezlibs-scripts/eznpcs/eznpcs`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/eztriggers/eztriggers`, `scripts/ezlibs-scripts/utils/eztiledutils`, `scripts/ezlibs-scripts/ezcutscenes/step_types` |
| [ezcutscenes/step_types.lua](../../ezlibs-scripts/ezcutscenes/step_types.lua) | `scripts/logger/logger`, `scripts/ezlibs-scripts/eznpcs/eznpcs`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/utils/eztiledutils` |
| [ezemail.lua](../../ezlibs-scripts/ezemail.lua) | `scripts/logger/logger`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/ezconfig`, `scripts/ezlibs-scripts/ezannounce/ezannounce` |
| [ezemitter.lua](../../ezlibs-scripts/ezemitter.lua) | — |
| [ezencounters/main.lua](../../ezlibs-scripts/ezencounters/main.lua) | `scripts/activityAPI/lobby`, `scripts/logger/logger`, `scripts/ezlibs-scripts/ezwarps/main`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/eztriggers/eztriggers`, `scripts/ezlibs-scripts/object_registry`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/ezconfig`, `scripts/ezlibs-scripts/ezencounters/rewards`, `scripts/ezlibs-scripts/ezencounters/scale_registry` |
| [ezencounters/rewards.lua](../../ezlibs-scripts/ezencounters/rewards.lua) | `scripts/ezlibs-scripts/ezmemory` |
| [ezencounters/scale_registry.lua](../../ezlibs-scripts/ezencounters/scale_registry.lua) | `scripts/ezlibs-scripts/ezencounters/zip_reader`, `lfs` |
| [ezencounters/zip_reader.lua](../../ezlibs-scripts/ezencounters/zip_reader.lua) | — |
| [ezexplosions.lua](../../ezlibs-scripts/ezexplosions.lua) | `scripts/ezlibs-scripts/ezbus`, `scripts/logger/logger` |
| [ezfarms.lua](../../ezlibs-scripts/ezfarms.lua) | `scripts/logger/logger`, `scripts/ezlibs-scripts/ezconfig`, `scripts/ezlibs-scripts/eznpcs/eznpcs`, `scripts/ezlibs-scripts/ezweather`, `scripts/ezlibs-scripts/ezmemory`, `table`, `scripts/ezlibs-scripts/helpers` |
| [ezlibs-tiled-schema.lua](../../ezlibs-scripts/ezlibs-tiled-schema.lua) | — |
| [ezlocks.lua](../../ezlibs-scripts/ezlocks.lua) | `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/ezbus` |
| [ezmemory.lua](../../ezlibs-scripts/ezmemory.lua) | `scripts/logger/logger`, `scripts/ezlibs-scripts/json`, `scripts/ezlibs-scripts/helpers`, `table`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/ezconfig`, `scripts/ezlibs-scripts/avatar_utils/main`, `scripts/ezlibs-scripts/eznpcs/eznpcs` |
| [ezmenus.lua](../../ezlibs-scripts/ezmenus.lua) | — |
| [ezmystery.lua](../../ezlibs-scripts/ezmystery.lua) | `scripts/logger/logger`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/ezcache`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/ezlocks`, `scripts/ezlibs-scripts/condition`, `scripts/ezlibs-scripts/ezencounters/main`, `math`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/avatar_utils/main`, `scripts/ezlibs-scripts/avatar_utils/avatar_utils` |
| [eznpcs/dialogue_types.lua](../../ezlibs-scripts/eznpcs/dialogue_types.lua) | `scripts/player-interface/main`, `scripts/logger/logger`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/ezquests`, `scripts/ezlibs-scripts/ezemail`, `scripts/ezlibs-scripts/condition`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/ezencounters/main`, `scripts/ezlibs-scripts/ezexplosions`, `scripts/ezlibs-scripts/utils/eztiledutils` |
| [eznpcs/eznpcs.lua](../../ezlibs-scripts/eznpcs/eznpcs.lua) | `scripts/player-interface/main`, `scripts/logger/logger`, `scripts/ezlibs-scripts/direction`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/ezcache`, `scripts/ezlibs-scripts/object_registry`, `math`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/ezquests`, `scripts/ezlibs-scripts/utils/eztiledutils`, `scripts/ezlibs-scripts/ezlibs-tiled-schema`, `scripts/ezlibs-scripts/eznpcs/dialogue_types`, `scripts/ezlibs-scripts/ezcutscenes/ezcutscenes` |
| [eznpcs/ezpushback.lua](../../ezlibs-scripts/eznpcs/ezpushback.lua) | `scripts/player-interface/main`, `scripts/logger/logger`, `scripts/ezlibs-scripts/eztriggers/eztriggers`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/ezemitter`, `scripts/ezlibs-scripts/object_registry`, `scripts/ezlibs-scripts/eznpcs/eznpcs`, `scripts/ezlibs-scripts/utils/eztiledutils` |
| [eznpcs/npc_behaviors.lua](../../ezlibs-scripts/eznpcs/npc_behaviors.lua) | `scripts/logger/logger`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/ezcache`, `scripts/ezlibs-scripts/object_registry`, `scripts/ezlibs-scripts/eznpcs/eznpcs`, `scripts/ezlibs-scripts/eznpcs/ezpushback`, `scripts/ezlibs-scripts/utils/eztiledutils` |
| [ezparty-interactions.lua](../../ezlibs-scripts/ezparty-interactions.lua) | `scripts/activityAPI/party`, `scripts/activityAPI/lobby`, `scripts/libs/emotes`, `scripts/ezlibs-scripts/ezparty-menu`, `scripts/ezlibs-scripts/eztriggers/eztriggers`, `scripts/ezlibs-scripts/object_registry` |
| [ezparty-menu.lua](../../ezlibs-scripts/ezparty-menu.lua) | `scripts/net-games/menuAPI/cells`, `scripts/activityAPI/party`, `scripts/activityAPI/lobby`, `scripts/net-games/menuAPI/main` |
| [ezpress.lua](../../ezlibs-scripts/ezpress.lua) | `scripts/logger/logger`, `scripts/ezlibs-scripts/eztriggers/eztriggers`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/ezemitter`, `scripts/ezlibs-scripts/eztriggers/ezbottriggers` |
| [ezquests.lua](../../ezlibs-scripts/ezquests.lua) | `scripts/logger/logger`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/helpers` |
| [ezrushroads.lua](../../ezlibs-scripts/ezrushroads.lua) | `scripts/player-interface/main`, `scripts/logger/logger`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/eztriggers/eztriggers`, `scripts/ezlibs-scripts/ezbus` |
| [eztriggers/ezbottriggers.lua](../../ezlibs-scripts/eztriggers/ezbottriggers.lua) | `scripts/logger/logger`, `scripts/ezlibs-scripts/ezbus` |
| [eztriggers/eztriggers.lua](../../ezlibs-scripts/eztriggers/eztriggers.lua) | `scripts/logger/logger`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/object_registry` |
| [ezusers.lua](../../ezlibs-scripts/ezusers.lua) | `scripts/logger/logger`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/sha256`, `scripts/ezlibs-scripts/ezconfig`, `scripts/ezlibs-scripts/object_registry`, `scripts/ezlibs-scripts/eztriggers/eztriggers` |
| [ezwarps/arrow_animation_factory.lua](../../ezlibs-scripts/ezwarps/arrow_animation_factory.lua) | `scripts/ezlibs-scripts/ezweather` |
| [ezwarps/default_spawn_guard.lua](../../ezlibs-scripts/ezwarps/default_spawn_guard.lua) | `scripts/logger/logger` |
| [ezwarps/fall_in_animation.lua](../../ezlibs-scripts/ezwarps/fall_in_animation.lua) | `scripts/player-interface/main` |
| [ezwarps/fall_off_2.lua](../../ezlibs-scripts/ezwarps/fall_off_2.lua) | `scripts/player-interface/main` |
| [ezwarps/lev_beast_in_animation.lua](../../ezlibs-scripts/ezwarps/lev_beast_in_animation.lua) | `scripts/player-interface/main` |
| [ezwarps/lev_beast_out_animation.lua](../../ezlibs-scripts/ezwarps/lev_beast_out_animation.lua) | — |
| [ezwarps/log_in_animation.lua](../../ezlibs-scripts/ezwarps/log_in_animation.lua) | `scripts/logger/logger` |
| [ezwarps/main.lua](../../ezlibs-scripts/ezwarps/main.lua) | `scripts/player-interface/main`, `scripts/logger/logger`, `scripts/ezlibs-scripts/json`, `scripts/ezlibs-scripts/ezwarps/arrow_animation_factory`, `scripts/ezlibs-scripts/ezwarps/log_in_animation`, `scripts/ezlibs-scripts/eztriggers/eztriggers`, `scripts/ezlibs-scripts/object_registry`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/ezcache`, `scripts/ezlibs-scripts/ezwarps/default_spawn_guard`, `scripts/ezlibs-scripts/ezwarps/fall_in_animation`, `scripts/ezlibs-scripts/ezwarps/lev_beast_in_animation`, `scripts/ezlibs-scripts/ezwarps/lev_beast_out_animation`, `scripts/ezlibs-scripts/ezwarps/fall_off_2`, `scripts/ezlibs-scripts/ezpress` |
| [ezweather.lua](../../ezlibs-scripts/ezweather.lua) | `scripts/logger/logger`, `scripts/ezlibs-scripts/ezbus` |
| [generate-ezlibs-tiled.lua](../../ezlibs-scripts/generate-ezlibs-tiled.lua) | `scripts/ezlibs-scripts/json` |
| [helpers.lua](../../ezlibs-scripts/helpers.lua) | `scripts/logger/logger`, `scripts/ezlibs-scripts/utils/ezutil`, `scripts/ezlibs-scripts/urlencode`, `scripts/ezlibs-scripts/ezcache`, `lfs` |
| [json.lua](../../ezlibs-scripts/json.lua) | — |
| [main.lua](../../ezlibs-scripts/main.lua) | `scripts/player-interface/main`, `scripts/logger/logger`, `scripts/ezlibs-scripts/helpers`, `scripts/activityAPI/authority`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/eztriggers/eztriggers`, `scripts/ezlibs-scripts/ezcache`, `scripts/ezlibs-scripts/ezencounters/main`, `scripts/ezlibs-scripts/ezbattle_results`, `scripts/ezlibs-scripts/eznpcs/eznpcs`, `scripts/ezlibs-scripts/ezparty-interactions`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/ezmystery`, `scripts/ezlibs-scripts/ezweather`, `scripts/ezlibs-scripts/ezwarps/main`, `scripts/ezlibs-scripts/ezfarms`, `scripts/events/eznpcs_onceitem`, `scripts/ezlibs-scripts/ezcheckpoints`, `scripts/ezlibs-scripts/ezannounce/ezannounce`, `scripts/ezlibs-scripts/ezemail`, `scripts/ezlibs-scripts/ezexplosions`, `scripts/ezlibs-scripts/ezrushroads`, `scripts/ezlibs-scripts/ezpress`, `scripts/ezlibs-scripts/ezusers`, `scripts/ezlibs-scripts/ezbbs`, `scripts/ezlibs-scripts/ezbuttons`, `scripts/ezlibs-scripts/eznpcs/ezpushback`, `scripts/ezlibs-scripts/eznpcs/npc_behaviors`, `scripts/ezlibs-scripts/eztriggers/ezbottriggers`, `scripts/ezlibs-scripts/ezcutscenes/ezcutscenes`, `scripts/ezlibs-scripts/object_registry`, `scripts/net-games/npcs/default-test-npcs`, `scripts/net-game-tourney/activity-entry`, `scripts/net-games/simon-activity-entry`, `scripts/net-games/pvp-activity-entry` |
| [object_registry.lua](../../ezlibs-scripts/object_registry.lua) | `scripts/logger/logger`, `scripts/ezlibs-scripts/ezcache` |
| [sha256.lua](../../ezlibs-scripts/sha256.lua) | `bit`, `ffi` |
| [urlencode.lua](../../ezlibs-scripts/urlencode.lua) | `string`, `table` |
| [utils/ezdebug.lua](../../ezlibs-scripts/utils/ezdebug.lua) | — |
| [utils/eztiledutils.lua](../../ezlibs-scripts/utils/eztiledutils.lua) | — |
| [utils/ezutil.lua](../../ezlibs-scripts/utils/ezutil.lua) | — |
| [utils/ezvalidate.lua](../../ezlibs-scripts/utils/ezvalidate.lua) | — |
