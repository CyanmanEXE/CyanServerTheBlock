local balance=require("scripts/ezlibs-custom/nebulous-liberations/liberations/surrounded_formation")
local function empty()
    return {{0,0,0,0,0,0},{0,0,0,0,0,0},{0,0,0,0,0,0}}
end
local function check(data)
    local seen,left,right={},0,0
    assert(balance(data))
    for y,row in ipairs(data.positions) do
        for x,id in ipairs(row) do
            if id>0 then
                assert(not seen[id] and data.enemies[id])
                seen[id]=true
                local side=x<=2
                assert(side or x>=5)
                assert(data.enemies[id].facing==(side and "Right" or "Left"))
                if side then left=left+1 else right=right+1 end
            end
        end
    end
    return left,right
end
for n=1,12 do
    local d={enemies={}}
    for i=1,n do d.enemies[i]={} end
    local l,r=check(d)
    assert(l+r==n and math.abs(l-r)<=1)
end
local old={{0,0,0,0,0,3},{0,0,0,1,0,0},{0,0,0,0,2,0}}
local d={positions=old,enemies={{name="Cragger"},{name="Bark"},{name="Tark"}}}
local l,r=check(d)
assert(l==1 and r==2 and d.enemies[1].facing=="Right" and old[2][4]==1)
d.positions=empty()
d.positions[1][1]=1; d.positions[2][2]=3
l,r=check(d)
assert(l==1 and r==1 and d.positions[1][1]==1)
d.positions=nil
d.obstacle_positions=empty()
d.tiles=empty()
for y=1,3 do d.obstacle_positions[y][1]=1; d.tiles[y][2]=y==1 and 3 or 8 end
l,r=check(d)
assert(l==0 and r==3)
for y=1,3 do d.obstacle_positions[y][5]=1;d.obstacle_positions[y][6]=1 end
local previous=d.positions
assert(not balance(d) and d.positions==previous)
print("PASS: surrounded balance, authored slots, sparse spawns, obstacles and unavailable tiles")
