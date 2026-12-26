-- ONB tile coordinates. Preserve x-y and x+y-z when changing draw depth.
local Iso = {}
function Iso.at_depth(point, z)
    local shift = (z - point.z) / 2
    return {x=point.x + shift, y=point.y + shift, z=z}
end
return Iso
