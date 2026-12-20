-- Pure Lua placement planner. The caller supplies the existing mission
-- walkability/occupancy rule; this module never creates or moves a bot.
local Direction = require("scripts/libs/direction")
local Spawns = {}

-- Compass directions are screen-relative in the isometric overworld.
-- The four original tile-axis offsets stay exactly as they were.
local offsets = {
    {Direction.DOWN_RIGHT,  1,  0},
    {Direction.DOWN,        1,  1},
    {Direction.DOWN_LEFT,   0,  1},
    {Direction.LEFT,       -1,  1},
    {Direction.UP_LEFT,    -1,  0},
    {Direction.UP,         -1, -1},
    {Direction.UP_RIGHT,    0, -1},
    {Direction.RIGHT,       1, -1},
}
local indices = {}
for i, v in ipairs(offsets) do indices[v[1]] = i end

function Spawns.direction(value)
    return indices[value] and value or Direction.DOWN
end

function Spawns.tile_key(x, y, z)
    return ("%d:%d:%d"):format(math.floor(x), math.floor(y), math.floor(z))
end

function Spawns.candidates(position, direction, can_spawn)
    local index = indices[Spawns.direction(direction)]
    local x, y, z = math.floor(position.x), math.floor(position.y), math.floor(position.z)
    local candidates = {}
    -- Start with authored direction; then alternate sides at increasing
    -- angular distances. Never leave the 3x3 neighborhood or floor.
    for _, delta in ipairs({0, 1, -1, 2, -2, 3, -3, 4}) do
        local offset = offsets[(index + delta - 1) % #offsets + 1]
        local px, py = x + offset[2], y + offset[3]
        if can_spawn(px, py, z) then
            candidates[#candidates + 1] = {
                x = px, y = py, z = z,
                key = Spawns.tile_key(px, py, z),
                preferred = delta == 0,
                direction = offset[1],
            }
        end
    end
    return candidates
end

-- Return a destination keyed by the original queue entry. Assign preferred
-- tiles first, then find augmenting paths for remaining holes. This avoids
-- a hole with multiple choices monopolizing the only tile another can use.
-- Iterative search deliberately avoids recursion on the large DEBUGLIB map.
function Spawns.plan(entries, can_spawn)
    local ordered, candidates, assigned, owners = {}, {}, {}, {}
    for _, entry in ipairs(entries) do ordered[#ordered + 1] = entry end
    table.sort(ordered, function(a, b)
        local ai, bi = tonumber(a.source_object_id), tonumber(b.source_object_id)
        if ai and bi and ai ~= bi then return ai < bi end
        if (ai ~= nil) ~= (bi ~= nil) then return ai ~= nil end
        return tostring(a.source_object_id) < tostring(b.source_object_id)
    end)
    local function assign(entry, dest)
        local old = assigned[entry]
        if old then owners[old.key] = nil end
        assigned[entry] = dest
        owners[dest.key] = entry
    end

    for _, entry in ipairs(ordered) do
        local choices = Spawns.candidates(entry.position, entry.direction, can_spawn)
        candidates[entry] = choices
        local first = choices[1]
        if first and first.preferred and not owners[first.key] then assign(entry, first) end
    end

    for _, entry in ipairs(ordered) do
        if not assigned[entry] then
            local queue, visited, parent = {entry}, {[entry] = true}, {}
            local head, found, target = 1, nil, nil
            while head <= #queue and not found do
                local current = queue[head]
                head = head + 1
                for _, dest in ipairs(candidates[current]) do
                    local owner = owners[dest.key]
                    if not owner then
                        found, target = current, dest
                        break
                    end
                    if not visited[owner] then
                        visited[owner] = true
                        parent[owner] = {entry = current, dest = dest}
                        queue[#queue + 1] = owner
                    end
                end
            end
            while found do
                assign(found, target)
                local link = parent[found]
                if not link then break end
                found, target = link.entry, link.dest
            end
        end
    end
    return assigned, ordered
end

return Spawns
