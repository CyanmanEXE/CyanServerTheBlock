# 🔗 ezlibs-scripts — Module Dependencies

[🏠 Documentation home](../index.md) · [📚 ezlibs-scripts index](index.md)

Literal imports only; not execution order or transitive dependencies.

| Lua module | Literal `require` module paths |
|---|---|
| [announcements_feed.lua](announcements_feed/index.md) | — |
| [avatar_utils/avatar_utils.lua](avatar_utils/avatar_utils/index.md) | `scripts/logger/logger`, `scripts/ezlibs-scripts/avatar_utils/lua_yes_parser/lib`, `scripts/ezlibs-scripts/avatar_utils/base64` |
| [avatar_utils/base64.lua](avatar_utils/base64/index.md) | — |
| avatar_utils/lua_yes_parser/example/main.lua | `lib` |
| [avatar_utils/lua_yes_parser/lib.lua](avatar_utils/lua_yes_parser/lib/index.md) | `scripts/ezlibs-scripts/avatar_utils/lua_yes_parser/src/enums`, `scripts/ezlibs-scripts/avatar_utils/lua_yes_parser/src/element` |
| [avatar_utils/lua_yes_parser/src/element.lua](avatar_utils/lua_yes_parser/src/element/index.md) | `scripts/ezlibs-scripts/avatar_utils/lua_yes_parser/src/enums`, `scripts/ezlibs-scripts/avatar_utils/lua_yes_parser/src/keyval`, `scripts/ezlibs-scripts/avatar_utils/lua_yes_parser/src/utils/trim` |
| [avatar_utils/lua_yes_parser/src/enums.lua](avatar_utils/lua_yes_parser/src/enums/index.md) | — |
| [avatar_utils/lua_yes_parser/src/keyval.lua](avatar_utils/lua_yes_parser/src/keyval/index.md) | — |
| [avatar_utils/lua_yes_parser/src/utils/trim.lua](avatar_utils/lua_yes_parser/src/utils/trim/index.md) | — |
| [avatar_utils/main.lua](avatar_utils/main/index.md) | `scripts/logger/logger`, `scripts/ezlibs-scripts/avatar_utils/avatar_utils` |
| [condition.lua](condition/index.md) | `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/ezquests`, `scripts/ezlibs-scripts/helpers` |
| [direction.lua](direction/index.md) | — |
| [ezannounce/announcements_feed.lua](ezannounce/announcements_feed/index.md) | — |
| [ezannounce/ezannounce.lua](ezannounce/ezannounce/index.md) | `scripts/logger/logger`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/ezemail`, `scripts/ezlibs-scripts/ezbus` |
| [ezannounce.lua](ezannounce/index.md) | `scripts/logger/logger`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/ezemail`, `scripts/ezlibs-scripts/ezbus` |
| [ezbattle_results.lua](ezbattle_results/index.md) | — |
| [ezbbs.lua](ezbbs/index.md) | `scripts/logger/logger`, `scripts/libs/json`, `scripts/ezlibs-scripts/ezusers`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/ezconfig` |
| [ezbottriggers.lua](ezbottriggers/index.md) | `scripts/logger/logger`, `scripts/ezlibs-scripts/ezbus` |
| [ezbus.lua](ezbus/index.md) | `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/ezemitter` |
| [ezbuttons.lua](ezbuttons/index.md) | `scripts/player-interface/main`, `scripts/logger/logger`, `scripts/ezlibs-scripts/object_registry`, `scripts/ezlibs-scripts/eznpcs/eznpcs`, `scripts/ezlibs-scripts/eztriggers/eztriggers`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/ezcheckpoints`, `scripts/ezlibs-scripts/utils/eztiledutils` |
| [ezcache.lua](ezcache/index.md) | — |
| [ezcheckpoints.lua](ezcheckpoints/index.md) | `scripts/player-interface/main`, `scripts/logger/logger`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/condition`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/utils/eztiledutils` |
| [ezchristmas.lua](ezchristmas/index.md) | `scripts/logger/logger`, `scripts/ezlibs-scripts/ezweather` |
| [ezconfig.lua](ezconfig/index.md) | `scripts/logger/logger`, `ezlibs-config` |
| [ezcutscenes/ezcutscenes.lua](ezcutscenes/ezcutscenes/index.md) | `scripts/player-interface/main`, `scripts/logger/logger`, `scripts/ezlibs-scripts/object_registry`, `scripts/ezlibs-scripts/ezcache`, `scripts/ezlibs-scripts/eznpcs/eznpcs`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/eztriggers/eztriggers`, `scripts/ezlibs-scripts/utils/eztiledutils`, `scripts/ezlibs-scripts/ezcutscenes/step_types` |
| [ezcutscenes/step_types.lua](ezcutscenes/step_types/index.md) | `scripts/logger/logger`, `scripts/ezlibs-scripts/eznpcs/eznpcs`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/utils/eztiledutils` |
| [ezemail.lua](ezemail/index.md) | `scripts/logger/logger`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/ezconfig`, `scripts/ezlibs-scripts/ezannounce/ezannounce` |
| [ezemitter.lua](ezemitter/index.md) | — |
| [ezencounters/main.lua](ezencounters/main/index.md) | `scripts/logger/logger`, `scripts/ezlibs-scripts/ezwarps/main`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/eztriggers/eztriggers`, `scripts/ezlibs-scripts/object_registry`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/ezconfig`, `scripts/ezlibs-scripts/ezencounters/rewards`, `scripts/ezlibs-scripts/ezencounters/scale_registry` |
| [ezencounters/rewards.lua](ezencounters/rewards/index.md) | `scripts/ezlibs-scripts/ezmemory` |
| [ezencounters/scale_registry.lua](ezencounters/scale_registry/index.md) | `scripts/ezlibs-scripts/ezencounters/zip_reader` |
| [ezencounters/zip_reader.lua](ezencounters/zip_reader/index.md) | — |
| [ezexplosions.lua](ezexplosions/index.md) | `scripts/ezlibs-scripts/ezbus`, `scripts/logger/logger` |
| [ezfarms.lua](ezfarms/index.md) | `scripts/logger/logger`, `scripts/ezlibs-scripts/ezconfig`, `scripts/ezlibs-scripts/eznpcs/eznpcs`, `scripts/ezlibs-scripts/ezweather`, `scripts/ezlibs-scripts/ezmemory`, `table`, `scripts/ezlibs-scripts/helpers` |
| [ezlibs-tiled-schema.lua](ezlibs-tiled-schema/index.md) | — |
| [ezlobby.lua](ezlobby/index.md) | `scripts/ezlibs-scripts/ezemitter`, `scripts/ezlibs-scripts/ezparty`, `scripts/ezlibs-scripts/ezmapinstance` |
| [ezlocks.lua](ezlocks/index.md) | `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/ezbus` |
| [ezlogger.lua](ezlogger/index.md) | `scripts/logger/logger` |
| [ezmail.lua](ezmail/index.md) | `scripts/logger/logger`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/ezconfig`, `scripts/ezlibs-scripts/ezannounce/ezannounce` |
| [ezmapinstance.lua](ezmapinstance/index.md) | `scripts/ezlibs-scripts/ezlobby` |
| [ezmemory.lua](ezmemory/index.md) | `scripts/logger/logger`, `scripts/ezlibs-scripts/json`, `scripts/ezlibs-scripts/helpers`, `table`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/ezconfig`, `scripts/ezlibs-scripts/avatar_utils/main`, `scripts/ezlibs-scripts/eznpcs/eznpcs` |
| [ezmenus.lua](ezmenus/index.md) | — |
| [ezmystery.lua](ezmystery/index.md) | `scripts/logger/logger`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/ezcache`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/ezlocks`, `scripts/ezlibs-scripts/condition`, `scripts/ezlibs-scripts/ezencounters/main`, `math`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/avatar_utils/main`, `scripts/ezlibs-scripts/avatar_utils/avatar_utils` |
| [eznpcs/dialogue_types.lua](eznpcs/dialogue_types/index.md) | `scripts/player-interface/main`, `scripts/logger/logger`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/ezquests`, `scripts/ezlibs-scripts/ezemail`, `scripts/ezlibs-scripts/condition`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/ezencounters/main`, `scripts/ezlibs-scripts/ezexplosions`, `scripts/ezlibs-scripts/utils/eztiledutils` |
| [eznpcs/eznpcs.lua](eznpcs/eznpcs/index.md) | `scripts/player-interface/main`, `scripts/logger/logger`, `scripts/ezlibs-scripts/direction`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/ezcache`, `scripts/ezlibs-scripts/object_registry`, `math`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/ezquests`, `scripts/ezlibs-scripts/utils/eztiledutils`, `scripts/ezlibs-scripts/eznpcs/dialogue_types`, `scripts/ezlibs-scripts/ezcutscenes/ezcutscenes` |
| [eznpcs/ezpushback.lua](eznpcs/ezpushback/index.md) | `scripts/player-interface/main`, `scripts/logger/logger`, `scripts/ezlibs-scripts/eztriggers/eztriggers`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/ezemitter`, `scripts/ezlibs-scripts/object_registry`, `scripts/ezlibs-scripts/eznpcs/eznpcs`, `scripts/ezlibs-scripts/utils/eztiledutils` |
| [eznpcs/npc_behaviors.lua](eznpcs/npc_behaviors/index.md) | `scripts/logger/logger`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/ezcache`, `scripts/ezlibs-scripts/object_registry`, `scripts/ezlibs-scripts/eznpcs/eznpcs`, `scripts/ezlibs-scripts/eznpcs/ezpushback`, `scripts/ezlibs-scripts/utils/eztiledutils` |
| [ezparty-interactions.lua](ezparty-interactions/index.md) | `scripts/ezlibs-scripts/ezparty`, `scripts/ezlibs-scripts/ezlobby`, `scripts/libs/emotes`, `scripts/ezlibs-scripts/ezparty-menu`, `scripts/ezlibs-scripts/eztriggers/eztriggers`, `scripts/ezlibs-scripts/object_registry` |
| [ezparty-menu.lua](ezparty-menu/index.md) | `scripts/net-games/menuAPI/main` |
| [ezparty.lua](ezparty/index.md) | `scripts/ezlibs-scripts/ezemitter` |
| [ezpress.lua](ezpress/index.md) | `scripts/logger/logger`, `scripts/ezlibs-scripts/eztriggers/eztriggers`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/ezemitter` |
| [ezpushback.lua](ezpushback/index.md) | `scripts/player-interface/main`, `scripts/logger/logger`, `scripts/ezlibs-scripts/eztriggers`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/ezemitter`, `scripts/ezlibs-scripts/object_registry`, `scripts/ezlibs-scripts/eznpcs/eznpcs` |
| [ezquests.lua](ezquests/index.md) | `scripts/logger/logger`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/helpers` |
| [ezrushroads.lua](ezrushroads/index.md) | `scripts/player-interface/main`, `scripts/logger/logger`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/eztriggers/eztriggers`, `scripts/ezlibs-scripts/ezbus` |
| [eztriggers/ezbottriggers.lua](eztriggers/ezbottriggers/index.md) | `scripts/logger/logger`, `scripts/ezlibs-scripts/ezbus` |
| [eztriggers/eztriggers.lua](eztriggers/eztriggers/index.md) | `scripts/logger/logger`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/object_registry` |
| [eztriggers.lua](eztriggers/index.md) | `scripts/logger/logger`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/object_registry` |
| [ezusers.lua](ezusers/index.md) | `scripts/logger/logger`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/sha256`, `scripts/ezlibs-scripts/ezconfig`, `scripts/ezlibs-scripts/object_registry`, `scripts/ezlibs-scripts/eztriggers/eztriggers` |
| [ezwarps/arrow_animation_factory.lua](ezwarps/arrow_animation_factory/index.md) | `scripts/ezlibs-scripts/ezweather` |
| [ezwarps/default_spawn_guard.lua](ezwarps/default_spawn_guard/index.md) | `scripts/logger/logger` |
| [ezwarps/fall_in_animation.lua](ezwarps/fall_in_animation/index.md) | `scripts/player-interface/main` |
| [ezwarps/fall_off_2.lua](ezwarps/fall_off_2/index.md) | `scripts/player-interface/main` |
| [ezwarps/lev_beast_in_animation.lua](ezwarps/lev_beast_in_animation/index.md) | `scripts/player-interface/main` |
| [ezwarps/lev_beast_out_animation.lua](ezwarps/lev_beast_out_animation/index.md) | — |
| [ezwarps/log_in_animation.lua](ezwarps/log_in_animation/index.md) | `scripts/logger/logger` |
| [ezwarps/main.lua](ezwarps/main/index.md) | `scripts/player-interface/main`, `scripts/logger/logger`, `scripts/ezlibs-scripts/json`, `scripts/ezlibs-scripts/ezwarps/arrow_animation_factory`, `scripts/ezlibs-scripts/ezwarps/log_in_animation`, `scripts/ezlibs-scripts/eztriggers/eztriggers`, `scripts/ezlibs-scripts/object_registry`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/ezcache`, `scripts/ezlibs-scripts/ezwarps/default_spawn_guard`, `scripts/ezlibs-scripts/ezwarps/fall_in_animation`, `scripts/ezlibs-scripts/ezwarps/lev_beast_in_animation`, `scripts/ezlibs-scripts/ezwarps/lev_beast_out_animation`, `scripts/ezlibs-scripts/ezwarps/fall_off_2`, `scripts/ezlibs-scripts/ezpress` |
| [ezweather.lua](ezweather/index.md) | `scripts/logger/logger`, `scripts/ezlibs-scripts/ezbus` |
| [generate-ezlibs-tiled.lua](generate-ezlibs-tiled/index.md) | `scripts/ezlibs-scripts/json` |
| [helpers.lua](helpers/index.md) | `scripts/logger/logger`, `scripts/ezlibs-scripts/utils/ezutil`, `scripts/ezlibs-scripts/urlencode`, `scripts/ezlibs-scripts/ezcache` |
| [json.lua](json/index.md) | — |
| [main.lua](main/index.md) | `scripts/player-interface/main`, `scripts/logger/logger`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/ezlobby`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/eztriggers/eztriggers`, `scripts/ezlibs-scripts/ezcache`, `scripts/ezlibs-scripts/ezencounters/main`, `scripts/ezlibs-scripts/ezbattle_results`, `scripts/ezlibs-scripts/eznpcs/eznpcs`, `scripts/ezlibs-scripts/ezparty-interactions`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/ezmystery`, `scripts/ezlibs-scripts/ezweather`, `scripts/ezlibs-scripts/ezwarps/main`, `scripts/ezlibs-scripts/ezfarms`, `scripts/ezlibs-scripts/ezcheckpoints`, `scripts/ezlibs-scripts/ezannounce/ezannounce`, `scripts/ezlibs-scripts/ezemail`, `scripts/ezlibs-scripts/ezexplosions`, `scripts/ezlibs-scripts/ezrushroads`, `scripts/ezlibs-scripts/ezpress`, `scripts/ezlibs-scripts/ezusers`, `scripts/ezlibs-scripts/ezbbs`, `scripts/ezlibs-scripts/ezbuttons`, `scripts/ezlibs-scripts/eznpcs/ezpushback`, `scripts/ezlibs-scripts/eznpcs/npc_behaviors`, `scripts/ezlibs-scripts/eztriggers/ezbottriggers`, `scripts/ezlibs-scripts/ezcutscenes/ezcutscenes`, `scripts/ezlibs-scripts/object_registry`, `scripts/net-games/npcs/default-test-npcs` |
| [object_registry.lua](object_registry/index.md) | `scripts/logger/logger`, `scripts/ezlibs-scripts/ezcache` |
| [sha256.lua](sha256/index.md) | `sha2`, `bit` |
| tests/test_npc_map_compat.lua | — |
| tests/test_party_footbomb_migration.lua | `scripts/ezlibs-scripts/ezlobby`, `scripts/ezlibs-scripts/ezmapinstance`, `scripts/ezlibs-custom/footbomb/main`, `scripts/ezlibs-custom/footbomb/state` |
| tests/test_party_interactions.lua | `scripts/ezlibs-scripts/ezparty`, `scripts/ezlibs-scripts/ezlobby`, `scripts/ezlibs-scripts/ezparty-interactions`, `scripts/ezlibs-scripts/eztriggers/eztriggers`, `scripts/ezlibs-custom/nebulous-liberations/liberations/gate_party`, `scripts/ezlibs-scripts/ezcache` |
| tests/test_party_lobby.lua | `scripts/ezlibs-scripts/ezparty`, `scripts/ezlibs-scripts/ezlobby`, `scripts/ezlibs-scripts/ezmapinstance` |
| tests/test_party_runner_migration.lua | `scripts/ezlibs-scripts/ezlobby`, `scripts/ezlibs-custom/endless-runner/endless-runner` |
| tests/test_party_tournament_migration.lua | `scripts/ezlibs-scripts/ezlobby`, `scripts/net-game-tourney/tournament-manager`, `scripts/net-game-tourney/tournament-state` |
| tests/test_utilities.lua | `ezutil`, `ezvalidate`, `ezdebug` |
| [urlencode.lua](urlencode/index.md) | `string`, `table` |
| [utils/ezdebug.lua](utils/ezdebug/index.md) | — |
| [utils/eztiledutils.lua](utils/eztiledutils/index.md) | — |
| [utils/ezutil.lua](utils/ezutil/index.md) | — |
| [utils/ezvalidate.lua](utils/ezvalidate/index.md) | — |
