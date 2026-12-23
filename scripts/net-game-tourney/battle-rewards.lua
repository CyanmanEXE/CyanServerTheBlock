-- Server-authored match-winning battle prizes. Champion prizes remain independent.
-- Keep ezencounters out of module startup; it already owns the native result
-- listener and may itself be loaded through ezlibs. Only opt-in fights use it.
local MatchRules = require("scripts/net-game-tourney/match-rules")
local M = {}

local function amount(value)
    local n = tonumber(value)
    if not n or n ~= n or n < 0 or n > 2147483647 or n % 1 ~= 0 then return 0 end
    return n
end

-- Always return a new table, so rescanning/editing a board during a tournament
-- cannot mutate the running tournament's reward policy.
function M.normalize(config)
    if type(config) ~= "table" or config.enabled ~= true then return false end
    local money, bugfrags = amount(config.money), amount(config.bugfrags)
    if money == 0 and bugfrags == 0 then return false end
    return {enabled=true, money=money, bugfrags=bugfrags}
end

-- Only register humans who could win the whole match by winning this
-- upcoming fight. The native result handler still requires a real victory.
function M.eligible_players(match)
    local players = {}
    for side=1,2 do
        local participant=side==1 and match.player1 or match.player2
        if participant and participant.type=="player" and MatchRules.can_clinch(match,side) then
            players[#players+1]=participant.id
        end
    end
    return players
end

-- One scope per actual fight (not per match/series). Register inside the
-- authority's prepare callback, after provisioning and ownership checks.
-- Native battle_results awards/consumes each individual player's token.
function M.scope(config, session)
    local rewards = M.normalize(config)
    local tokens = {}
    local encounters
    local scope = {}

    function scope.clear()
        if not encounters or type(encounters.clear_external_battle) ~= "function" then return end
        for pid, token in pairs(tokens) do
            encounters.clear_external_battle(pid, token)
        end
        tokens = {}
    end

    function scope.prepare(players)
        if not rewards or #players==0 then return false end
        local ok, err = pcall(function()
            encounters = require("scripts/ezlibs-scripts/ezencounters/main")
            assert(type(encounters.register_external_battle)=="function" and type(encounters.clear_external_battle)=="function",
                "ezencounters external battle API unavailable")
            for _, pid in ipairs(players) do
                -- Do not attach a map/area reward table: prizes belong only to
                -- this board. Do not send reward configuration to clients.
                tokens[pid] = assert(encounters.register_external_battle(pid,
                    {rewards = {money=rewards.money, bugfrags=rewards.bugfrags}},
                    {disable_health_rewards=true, activity_session=session,
                     clear_on_exit=true, require_native_victory=true}))
            end
        end)
        if not ok then
            scope.clear()
            print("[Tournament][battle rewards] Registration failed; playing without rewards: "..tostring(err))
        end
        return ok
    end

    return scope
end

return M
