-- FootBomb round rules and promise barrier: no Net, UI, activity, or state dependencies.
local Config = require("scripts/ezlibs-custom/footbomb/constants")
local M = {}

M.catalog = {
    Kicker = {
        {id="big_bomb", name="Big Bomb", hint="Large bomb"},
        {id="power_kick", name="Power Kick", hint="Breaks normal guard"},
        {id="trick_shot", name="Trick Shot", hint="Redirects if read"},
        {id="bonus_point", name="Bonus Point", hint="+1 on goal"},
        {id="standard_kick", name="Standard Kick", hint="Normal kick"},
    },
    Defender = {
        {id="bomb_guard", name="Bomb Guard", hint="Big bomb worth small"},
        {id="power_guard", name="Power Guard", hint="Stops Power Kick"},
        {id="wide_guard", name="Wide Guard", hint="Covers adjacent lanes"},
        {id="bonus_catch", name="Bonus Catch", hint="+1 on catch"},
        {id="standard_guard", name="Standard Guard", hint="Normal guard"},
    },
}
local lanes = {Left=1, Up=2, Right=3}
local redirects = {Left="Up", Up="Left", Right="Up"}

function M.normalize_rules(rules)
    rules = rules or {}
    local defaults = Config.DEFAULTS
    local function points(value, fallback)
        value = tonumber(value)
        if not value or value ~= value or value == math.huge or value == -math.huge then
            value = fallback
        end
        return math.max(1, math.min(Config.GAMEPLAY.MAX_BOMB_POINTS, math.floor(value)))
    end
    local small = points(rules.small_bomb_points, defaults.SMALL_BOMB_POINTS)
    local big = points(rules.big_bomb_points, defaults.BIG_BOMB_POINTS)
    local enabled = rules.powerups_enabled
    if enabled == nil then enabled = defaults.POWERUPS_ENABLED end
    return {
        powerups_enabled = enabled ~= false,
        small_bomb_points = small,
        big_bomb_points = big,
    }
end

function M.standard(role)
    return role == "Kicker" and "standard_kick" or "standard_guard"
end

function M.get(role, id)
    for _, item in ipairs(M.catalog[role] or {}) do
        if item.id == id then return item end
    end
end

-- Sample without replacement. Optional RNG makes offers deterministic in tests.
function M.offer(role, rng)
    rng = rng or math.random
    local pool, offers = {}, {}
    for i, item in ipairs(assert(M.catalog[role], "invalid FootBomb role")) do
        pool[i] = item
    end
    for i = 1, 3 do
        offers[i] = table.remove(pool, rng(1, #pool))
    end
    return offers
end

-- NPCs draw from the same role-specific offers as humans. Selection is
-- independent of the human player's choice, with no UI/promise required.
function M.choose_npc(role, rng)
    rng = rng or math.random
    local offers = M.offer(role, rng)
    return offers[rng(1, #offers)].id, offers
end

function M.is_offered(offers, id)
    for _, item in ipairs(offers or {}) do
        if item.id == id then return true end
    end
    return false
end

function M.is_big(rules, kicker_power)
    return rules.powerups_enabled and kicker_power == "big_bomb"
end

-- Select effective lanes before animation. The defender always moves to the
-- actual ball lane on a successful catch, including a Wide Guard catch.
function M.resolve(rules, kicker_power, defender_power, kick, guard)
    assert(lanes[kick] and lanes[guard], "invalid FootBomb direction")
    rules = M.normalize_rules(rules)
    if not rules.powerups_enabled then
        kicker_power, defender_power = M.standard("Kicker"), M.standard("Defender")
    end
    kicker_power = M.get("Kicker", kicker_power) and kicker_power or M.standard("Kicker")
    defender_power = M.get("Defender", defender_power) and defender_power or M.standard("Defender")
    local actual = kick
    if kicker_power == "trick_shot" and kick == guard and defender_power ~= "wide_guard" then
        actual = redirects[kick]
    end
    local caught = actual == guard or
        (defender_power == "wide_guard" and math.abs(lanes[actual] - lanes[guard]) <= 1)
    if kicker_power == "power_kick" and defender_power ~= "power_guard" then
        caught = false
    end
    local big = M.is_big(rules, kicker_power)
    local points = big and defender_power ~= "bomb_guard"
        and rules.big_bomb_points or rules.small_bomb_points
    local winner = caught and "Defender" or "Kicker"
    if (caught and defender_power == "bonus_catch") or
        (not caught and kicker_power == "bonus_point") then
        points = points + 1
    end
    return {
        winner=winner, points=points, big_bomb=big,
        kicker_power=kicker_power, defender_power=defender_power,
        chosen_kick=kick, chosen_guard=guard,
        kick_direction=actual, defender_direction=caught and actual or guard,
    }
end

-- All promises are opened before this barrier is entered. Fail immediately if
-- any menu closes without a valid offer, even if another player hasn't picked.
-- Async is injected via the server global (also used by the rest of FootBomb).
function M.collect_choices(pending, selected, current)
    return Async.create_promise(function(resolve)
        local remaining, done = #pending, false
        local function finish(ok)
            if done then return end
            done = true
            resolve(ok)
        end
        if not current() then finish(false); return end
        if remaining == 0 then finish(true); return end
        for _, entry in ipairs(pending) do
            if done then break end
            local role, offers, on_choice = entry.role, entry.offers, entry.on_choice
            -- ONB native promises expose a closure, not a colon method:
            -- promise.and_then(listener). Using ':' passes a table as listener.
            -- A forced menu close resolves nil; native Async has no reject
            -- callback argument. Catch synchronous subscription failures too.
            local ok = pcall(function()
                entry.promise.and_then(function(choice)
                    if done then return end
                    if not current() or not M.is_offered(offers, choice) then
                        finish(false)
                        return
                    end
                    selected[role] = choice
                    if on_choice then pcall(on_choice, choice) end
                    remaining = remaining - 1
                    if remaining == 0 then finish(true) end
                end)
            end)
            if not ok then finish(false) end
        end
    end)
end

function M.menu_rows(offers, rules)
    local rows = {}
    for _, item in ipairs(offers) do
        local hint = item.hint
        if item.id == "big_bomb" then hint = tostring(rules.big_bomb_points) .. " pts"
        elseif item.id == "bomb_guard" then hint = "Big to " .. rules.small_bomb_points .. " pts" end
        rows[#rows+1] = {id=item.id, text=item.name .. ": " .. hint}
    end
    return rows
end

return M
