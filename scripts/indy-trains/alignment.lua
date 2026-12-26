local Iso = require("scripts/libs/isometric")
local M = {}

-- Vehicle offsets use tile centers. Passenger offsets use the track origin
-- and the original artwork's three-layer platform as their reference.
M.profiles = {
    DR={direction="Down Right", Car={-1.4,-.9}, Engine={-.5,-.9}, Driver={0,-.4},
        Pedestal={.209,-.409}, Lightpath={-.7,.3}, Passenger={1,1.35}, Exit={1.15,2.85},
        board="UR", leave="DL"},
    DL={direction="Down Left", Car={-.9534,-1.385}, Engine={-.92,-.449}, Driver={-.45,0},
        Pedestal={-.5,.2}, Lightpath={.28,-.6}, Passenger={1.3,1.05}, Exit={2.5,1.05},
        board="UL", leave="DR"},
    UL={direction="Up Left", Car={-.15,-.95}, Engine={-1.4,-1.25}, Driver={-.5,-.4},
        Lightpath={.65,.3}, Passenger={2.15,1.4}, Exit={2.4,2.7}, board="UR", leave="DL"},
    UR={direction="Up Right", Car={-.9,.1}, Engine={-1.2,-1.2}, Driver={-.4,-.4},
        Lightpath={.28,.8}, Passenger={1.4,2.4}, Exit={2.6,2.55}, board="UL", leave="DR"}
}

-- Positive distance is behind the first car, in authored tile units.
local behind={DR={-1,0},UL={1,0},DL={0,-1},UR={0,1}}
function M.behind(t,point,distance)
    local v=behind[t.dir]
    return {x=point.x+v[1]*distance,y=point.y+v[2]*distance,z=point.z}
end

function M.position(t, role, point)
    local slot=type(role)=="number" and role or (role=="Passenger" and t.seat)
    if slot and slot>1 then point=M.behind(t,point,(slot-1)*t.spacing) end
    if type(role)=="number" then role="Car" end
    local offset = t.profile[role]
    local delta = t.adjust[role]
    local rider = role == "Passenger" or role == "Exit"
    local center = rider and .1 or .5
    local anchor = {
        x=point.x + offset[1] + center + delta.x,
        y=point.y + offset[2] + center + delta.y,
        z=point.z + (rider and 3 or 0)
    }
    local depth = rider and (t.platform + (point.z - t.stop.z)) or point.z
    return Iso.at_depth(anchor, depth + delta.z)
end
return M
