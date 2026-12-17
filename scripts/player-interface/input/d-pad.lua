local Utility = require("scripts/utils/utility")
local DPad = {}

local Emitter = Utility.EventEmitter.new()
DPad.Emitter = Emitter

function DPad.EmitButtonPressed(button, player_id)
    Emitter:emit("button_pressed", {button = button, player_id = player_id})
end

-- Direction definitions
DPad.Directions = {
    Left   = { "Move Left", "UI Left" },
    Right  = { "Move Right", "UI Right" },
    Up     = { "Move Up", "UI Up" },
    Down   = { "Move Down", "UI Down" },
}

-- Combos defined as sets of direction names (simpler)
DPad.ComboDirections = {
    DownLeft  = { "Down", "Left" },
    UpLeft    = { "Up", "Left" },
    UpRight   = { "Up", "Right" },
    DownRight = { "Down", "Right" }
}

-- Reverse lookup: raw button name -> direction name
local buttonToDirection = {}
for dirName, buttons in pairs(DPad.Directions) do
    for _, btn in ipairs(buttons) do
        buttonToDirection[btn] = dirName
    end
end

-- State tracking per player
DPad.PlayerState = {}

-- Helper: get set of currently pressed direction names
local function getPressedDirectionSet(pressedButtons)
    local dirSet = {}
    for _, btnInfo in ipairs(pressedButtons) do
        local dir = buttonToDirection[btnInfo.name]
        if dir then
            dirSet[dir] = true
        end
    end
    return dirSet
end

-- Helper: get array of pressed direction names
local function getPressedDirections(pressedButtons)
    local dirs = {}
    local seen = {}
    for _, btnInfo in ipairs(pressedButtons) do
        local dir = buttonToDirection[btnInfo.name]
        if dir and not seen[dir] then
            seen[dir] = true
            table.insert(dirs, dir)
        end
    end
    return dirs
end

-- Resolve current axes only; opposite directions cancel.
function DPad.getActiveDirectionWithMemory(pressedButtons, player_id)
    player_id = player_id or 1

    local held = getPressedDirectionSet(pressedButtons)
    local x = (held.Right and 1 or 0) - (held.Left and 1 or 0)
    local y = (held.Down and 1 or 0) - (held.Up and 1 or 0)
    local vertical = y < 0 and "Up" or (y > 0 and "Down" or "")
    local horizontal = x < 0 and "Left" or (x > 0 and "Right" or "")
    local direction = vertical .. horizontal
    DPad.PlayerState[player_id] = nil
    return direction ~= "" and direction or nil
end

-- Public alias
DPad.getActiveDirection = DPad.getActiveDirectionWithMemory

-- Reset player state
function DPad.resetPlayerState(player_id)
    if player_id then
        DPad.PlayerState[player_id] = nil
    else
        DPad.PlayerState = {}
    end
end

-- Get all raw direction button names (for filtering in InputController)
function DPad.getAllDirectionRawNames()
    local names = {}
    for _, buttons in pairs(DPad.Directions) do
        for _, btn in ipairs(buttons) do
            names[btn] = true
        end
    end
    return names
end

return DPad