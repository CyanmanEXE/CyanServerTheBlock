-- Applied to a per-battle Liberation payload, never to a cached definition.
local function cell(grid,x,y)
    return tonumber(grid and grid[y] and grid[y][x]) or 0
end

local function owner(data,x,y)
    if data.teams then return cell(data.teams,x,y) end
    return (x==3 or x==4) and 2 or 1
end

return function(data)
    local slots={left={},right={}}
    local active,old,valid={}, {}, {}
    local counts={left=0,right=0}
    local out={}
    for y=1,3 do
        out[y]={0,0,0,0,0,0}
        local first,last
        for x=1,6 do
            if owner(data,x,y)==2 then first=first or x;last=x end
        end
        for x=1,6 do
            local id=cell(data.positions,x,y)
            if id>0 and data.enemies[id] then old[id]={x=x,y=y} end
            local tile=cell(data.tiles,x,y)
            -- EZEncounters indexes 3 and 8 are broken and empty.
            if owner(data,x,y)==1 and tile~=3 and tile~=8
                and cell(data.obstacle_positions,x,y)==0 and cell(data.player_positions,x,y)==0 then
                local side
                if first and x<first then side="left"
                elseif last and x>last then side="right"
                else side=x<=3 and "left" or "right" end
                local slot={x=x,y=y,side=side}
                table.insert(slots[side],slot)
                if id>0 and data.enemies[id] then
                    valid[id]=slot
                    counts[side]=counts[side]+1
                end
            end
        end
    end
    for i=1,#data.enemies do
        if not data.positions or old[i] then active[#active+1]=i end
    end
    local n=#active
    -- Do not silently drop spawns from an impossible field.
    if n>#slots.left+#slots.right then return false end
    local left=math.floor(n/2)
    if n%2==1 and counts.left>=counts.right then left=left+1 end
    left=math.max(n-#slots.right,math.min(left,#slots.left))
    local quota={left=left,right=n-left}
    local function assign(i,s)
        out[s.y][s.x]=i
        quota[s.side]=quota[s.side]-1
        data.enemies[i].facing=s.side=="left" and "Right" or "Left"
    end
    local pending={}
    for _,i in ipairs(active) do
        local s=valid[i]
        if s and quota[s.side]>0 then assign(i,s)
        else pending[#pending+1]=i end
    end
    for _,i in ipairs(pending) do
        local best,score
        for _,side in ipairs({"left","right"}) do
            if quota[side]>0 then
                for _,s in ipairs(slots[side]) do
                    if out[s.y][s.x]==0 then
                        local from=old[i]
                        local x=side=="left" and 2 or 5
                        if from then
                            x=from.x
                            if (x<=2 and side=="right") or (x>=5 and side=="left") then x=7-x end
                        end
                        local cost=math.abs(s.y-(from and from.y or 2))*8+math.abs(s.x-x)
                        if not score or cost<score then best,score=s,cost end
                    end
                end
            end
        end
        assign(i,best)
    end
    data.positions=out
    return true
end
