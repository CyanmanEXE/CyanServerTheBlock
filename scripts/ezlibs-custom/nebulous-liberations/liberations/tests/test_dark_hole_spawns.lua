-- Run from the server root using Lua 5.2+ (no ONB runtime required).
local S = require("scripts/ezlibs-custom/nebulous-liberations/liberations/dark_hole_spawns")
local function hole(id,x,y,z,d)
    return {source_object_id=id,position={x=x,y=y,z=z},direction=d}
end
local function tiles(...)
    local keys = {}
    for _, v in ipairs({...}) do keys[S.tile_key(v[1],v[2],v[3])] = true end
    return function(x,y,z) return keys[S.tile_key(x,y,z)] == true end
end
local a = hole(1,1,1,0,"Down Right")
local b = hole(2,3,1,0,"Up Left")
-- A and B both want (2,1); A has another option, B has no other.
local valid = tiles({2,1,0},{0,1,0})
local plan = S.plan({a,b},valid)
assert(plan[a].x==0 and plan[b].x==2)
-- Object iteration order must not change the outcome.
local reverse = S.plan({b,a},valid)
assert(reverse[a].key==plan[a].key and reverse[b].key==plan[b].key)
-- When each can keep its preferred panel, do so.
b.direction="Down Right"
valid=tiles({2,1,0},{4,1,0})
plan=S.plan({a,b},valid)
assert(plan[a].preferred and plan[b].preferred)
-- No spawn outside the eight neighbors, even if a more distant or other-floor tile is legal.
local impossible=tiles({10,10,0},{1,1,0},{2,1,1})
assert(not S.plan({a},impossible)[a])
-- Invalid/default cardinal direction no longer points back at the hole itself.
local directions={
    ["Down Right"]={1,0},["Down"]={1,1},["Down Left"]={0,1},
    ["Left"]={-1,1},["Up Left"]={-1,0},["Up"]={-1,-1},
    ["Up Right"]={0,-1},["Right"]={1,-1},
}
for direction,offset in pairs(directions) do
    local c=S.candidates({x=5.25,y=5.75,z=2},direction,function() return true end)
    assert(#c==8 and c[1].preferred and c[1].x==5+offset[1] and c[1].y==5+offset[2] and c[1].z==2)
end
assert(S.direction(nil)=="Down" and S.direction("unknown")=="Down")
-- All candidates blocked except a diagonal: take the diagonal, not the hole.
local fallback=S.candidates(a.position,a.direction,tiles({0,0,0}))
assert(#fallback==1 and fallback[1].x==0 and not fallback[1].preferred)
print("PASS: unique placement, augmenting path, object-order independence, preferred directions, all eight offsets, floor/range restriction, blocked tile fallback")
