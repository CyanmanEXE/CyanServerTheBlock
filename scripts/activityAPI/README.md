# ActivityAPI

Public modules: `scripts/activityAPI/party`, `scripts/activityAPI/lobby`, `scripts/activityAPI/map`, and `scripts/activityAPI/authority`. Existing function signatures are retained. The authority constructs all three services with injected references; internal constructors do not require each other. The existing EZLibs dispatcher installs lifecycle handlers and loads tournament, Simon and standalone PvP entry modules in its own environment. The game entry modules remain outside the library in net-games and net-game-tourney. Do not configure those modules as independent entrypoints.

This removes the known independent activity entrypoints, but requires the ONB loader to execute only the dispatcher for these consumers. Lua module caches are not shared across independent Lua states. No cross-state RPC is implemented. Verify the actual loader configuration before deployment.
