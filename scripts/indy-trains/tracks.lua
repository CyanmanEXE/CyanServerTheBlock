local Align=require("scripts/indy-trains/alignment")
-- Conflict detection uses authored rail coordinates, before sprite offsets.
-- Test both legs independently so a platform can sit on a grade change.
local M={}
local eps=1e-5
local function segment(a,b)
    local axis=math.abs(b.x-a.x)>math.abs(b.y-a.y) and "x" or "y"
    local function height(x,y)
        local u=axis=="x" and x or y
        return a.z+(b.z-a.z)*(u-a[axis])/(b[axis]-a[axis])
    end
    return {x1=math.min(a.x,b.x),x2=math.max(a.x,b.x),
            y1=math.min(a.y,b.y),y2=math.max(a.y,b.y),height=height}
end

local function intersects(a,b)
    local x1,x2=math.max(a.x1,b.x1),math.min(a.x2,b.x2)
    local y1,y2=math.max(a.y1,b.y1),math.min(a.y2,b.y2)
    if x1>x2+eps or y1>y2+eps then return false end
    -- The common part is a point or line. A change in the sign of
    -- the height difference means the two rails meet between its ends.
    local d1=a.height(x1,y1)-b.height(x1,y1)
    local d2=a.height(x2,y2)-b.height(x2,y2)
    return math.min(d1,d2)<=eps and math.max(d1,d2)>=-eps
end

local function overlaps(a,b)
    for _,s in ipairs(a) do
        for _,t in ipairs(b) do
            if intersects(s,t) then return true end
        end
    end
    return false
end

function M.index(areas)
    for _,area in pairs(areas) do
        local seen={}
        for _,t in pairs(area) do
            local legs=t.stop and {segment(t.start,t.stop),segment(t.stop,t.finish)}
                or {segment(t.start,t.finish)}
            -- Reserve each translated rail path, including a rear car on
            -- a slope, plus the trailing space behind the spawn point.
            if (t.cars or 1)>1 then
                for i=2,t.cars do
                    local d=(i-1)*t.spacing
                    local a,b=Align.behind(t,t.start,d),Align.behind(t,t.finish,d)
                    if t.stop then
                        local c=Align.behind(t,t.stop,d)
                        legs[#legs+1]=segment(a,c)
                        legs[#legs+1]=segment(c,b)
                    else
                        legs[#legs+1]=segment(a,b)
                    end
                end
                legs[#legs+1]=segment(Align.behind(t,t.start,(t.cars-1)*t.spacing),t.start)
            end
            t.crossings={}
            for other,segments in pairs(seen) do
                if overlaps(legs,segments) then
                    table.insert(other.crossings,t)
                    table.insert(t.crossings,other)
                end
            end
            seen[t]=legs
        end
    end
end

function M.busy(t)
    if not t then return false end
    if t.owner then return true end
    for _,other in ipairs(t.crossings) do
        if other.owner then return true end
    end
    return false
end

-- No yields between checking both ends and acquiring them. Never acquire
-- half a route. An already moving freight train finishes its current pass.
function M.reserve(q)
    if M.busy(q.source) or M.busy(q.dest) then return false end
    if q.source then q.source.owner=q end
    if q.dest then q.dest.owner=q end
    return true
end

function M.freight(t)
    local remaining=0
    if t then
        for _,other in ipairs(t.crossings) do
            if other.cargo and other.remaining then
                remaining=math.max(remaining,other.remaining)
            end
        end
    end
    return remaining
end
return M
