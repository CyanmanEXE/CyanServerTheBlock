-- Referee menus use the managed MenuAPI directly. No private input or renderer.
local MenuAPI = require("scripts/net-games/menuAPI/main")
local Config = require("scripts/ezlibs-custom/footbomb/constants")
local Powerups = require("scripts/ezlibs-custom/footbomb/powerups")
local RefereeMenu = {}
local MAX_WINNING_SCORE = 999

-- Do not stack a referee menu over an unrelated UI. MenuAPI owns the
-- transition guard, focus, rendering, and promise cleanup.
local function select_menu(player_id, title, rows, callbacks)
    if MenuAPI.is_open(player_id) then
        return Async.create_promise(function(resolve) resolve(nil) end)
    end
    local spec = callbacks or {}
    spec.type = "option_menu"
    spec.title = title
    spec.rows = rows
    spec.visible_rows = math.min(#rows, 4)
    spec.silent = true
    -- Only adjustable fields need physical-axis isolation. Plain lists may
    -- open while a movement input from approaching the referee is still held.
    for _,row in ipairs(rows) do
        if row.adjust then spec.input_policy = "settings"; break end
    end
    spec.vertical_navigation_priority = true
    spec.layout = spec.layout or {}
    spec.layout.balance_cursor_padding = true
    if #rows > spec.visible_rows then spec.layout.scrollbar = true end
    spec.auto_cancel = false -- explicit rows; B resolves nil without selecting an action
    return MenuAPI.select(player_id, spec)
end

function RefereeMenu.select_mode(player_id)
    return select_menu(player_id, "FootBomb", {
        {id=0,text="[VS] NPC"}, {id=1,text="[VS] Player"},
        {id=2,text="Explanation"}, {id=3,text="Cancel"},
    })
end

function RefereeMenu.select_join(player_id)
    return select_menu(player_id, "FootBomb Opponent", {
        {id=0,text="Join Match"}, {id=1,text="Cancel"},
    })
end

function RefereeMenu.select_waiting(player_id)
    return select_menu(player_id, "FootBomb Waiting", {
        {id=0,text="Cancel Match"}, {id=1,text="Keep Waiting"},
    })
end

function RefereeMenu.configure(player_id, initial_rules, is_current)
    initial_rules = initial_rules or {}
    is_current = is_current or function() return true end
    local points = math.floor(tonumber(initial_rules.points_to_win) or Config.DEFAULTS.POINTS_TO_WIN)
    points = math.min(MAX_WINNING_SCORE, math.max(1, points))
    local grace = initial_rules.grace_enabled ~= false
    local power = Powerups.normalize_rules(initial_rules)
    return Async.promisify(coroutine.create(function()
        local choice = Async.await(select_menu(player_id, "FootBomb Setup", {
            {id="score",text="Winning Score:",value=points,
                adjust={kind="number",min=1,max=MAX_WINNING_SCORE,wrap=true,reserve="999"},
                on_change=function(value) points=value end},
            {id="grace",text="Grace:",value=grace,adjust={kind="toggle",reserve="Off"},
                on_change=function(value) grace=value end},
            {id="powerups",text="Power-Ups:",value=power.powerups_enabled,
                adjust={kind="toggle",reserve="Off"},
                on_change=function(value) power.powerups_enabled=value end},
            {id="small_bomb",text="Small Bomb Pts:",value=power.small_bomb_points,
                adjust={kind="number",min=1,max=Config.GAMEPLAY.MAX_BOMB_POINTS,wrap=true,reserve="99"},
                on_change=function(value) power.small_bomb_points=value end},
            {id="big_bomb",text="Big Bomb Pts:",value=power.big_bomb_points,
                adjust={kind="number",min=1,max=Config.GAMEPLAY.MAX_BOMB_POINTS,wrap=true,reserve="99"},
                on_change=function(value) power.big_bomb_points=value end},
            {id="start",text="Start Match"}, {id="cancel",text="Cancel"},
        }, {
            on_confirm=function() return not is_current() end,
        }))
        if choice == "start" and is_current() then
            power.points_to_win = points
            power.grace_enabled = grace
            return power
        end
        return nil
    end))
end

return RefereeMenu
