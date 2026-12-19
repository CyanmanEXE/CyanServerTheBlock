-- Assign a distinct authored tile to every liberator. The human boss always
-- uses its boss definition and never consumes a normal Spawn Point.
local Constants = require("scripts/ezlibs-custom/nebulous-liberations/liberations/constants")
local S={}
local function finite(n)
    n=tonumber(n)
    if n and n==n and n~=math.huge and n~=-math.huge then return n end
end
local function tile_key(p)
    if not p then return nil end
    local x,y,z=finite(p.x),finite(p.y),finite(p.z)
    if not x or not y or not z then return nil end
    return ("%d:%d:%d"):format(math.floor(x),math.floor(y),math.floor(z))
end
local function ordered_id(a,b)
    local na,nb=tonumber(a),tonumber(b)
    if na and nb then return na<nb end
    if na then return true end
    if nb then return false end
    return tostring(a)<tostring(b)
end
function S.plan(instance,players,commander_id)
    local needed=#players-(commander_id and 1 or 0)
    local limit=Constants.TeamLimits.Liberators
    if needed<1 or needed>limit then return nil,"Invalid liberator count." end
    local seen_tiles,visited,normal={},{},{}
    local boss_spawn
    if commander_id then
        local boss=instance.boss
        if not boss then return nil,"Missing human boss spawn." end
        local x,y,z=finite(boss.x),finite(boss.y),finite(boss.z)
        if not x or not y or not z then return nil,"Invalid human boss spawn." end
        boss_spawn={id="human-boss",x=x+.5,y=y+.5,z=z,
            custom_properties={[Constants.CustomProperties.FacingDirection]=boss.direction}}
        local key=tile_key(boss_spawn)
        if not key then return nil,"Invalid human boss spawn." end
        seen_tiles[key]=true
    end
    local function add(p)
        local key=tile_key(p)
        if not key or seen_tiles[key] or (p.id==nil) then return end
        seen_tiles[key]=true
        normal[#normal+1]={id=p.id,x=finite(p.x),y=finite(p.y),z=finite(p.z),custom_properties=p.custom_properties or {}}
    end
    local start=instance:get_spawn_position()
    if not start or start.id==nil or not tile_key(start) then
        return nil,"Map needs a valid Spawn Point named Spawn."
    end
    local p=start
    -- Follow the authored chain, stopping at cycles or invalid references.
    -- Two markers at the same tile do not count as separate player starts.
    while p and p.id~=nil and not visited[tostring(p.id)] and #normal<needed do
        visited[tostring(p.id)]=true
        add(p)
        if #normal>=needed then break end
        local ok,next_spawn=pcall(instance.get_next_spawn_from_object,instance,p.id)
        p=ok and next_spawn or nil
    end
    if #normal<needed then
        -- Older maps occasionally omit Next Spawn links. Only use other
        -- explicitly authored Spawn Points; never guess collision geometry.
        local object_ids=Net.list_objects(instance.area_id) or {}
        table.sort(object_ids,ordered_id)
        for _,id in ipairs(object_ids) do
            local obj=Net.get_object_by_id(instance.area_id,id)
            if obj and (obj.type=="Spawn Point" or obj.class=="Spawn Point") then add(obj) end
            if #normal>=needed then break end
        end
    end
    if #normal<needed then
        return nil,("Map needs %d distinct liberator Spawn Points (found %d)."):format(needed,#normal)
    end
    local assigned,index={},1
    for i,player in ipairs(players) do
        if player.id==commander_id then assigned[i]=boss_spawn
        else assigned[i]=normal[index];index=index+1 end
    end
    return assigned
end
return S
