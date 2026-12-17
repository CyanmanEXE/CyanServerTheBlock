-- tournament-npcs.lua
local tournament_npcs = {}

local npc_path = "/server/assets/tourney/npc-navis-testing/"

tournament_npcs.NPC_LIST = {
    {id = npc_path .. "airman/airman1.zip", name = "AirMan", mugshot = npc_path .. "airman/mug.png", weight = 50},
    {id = npc_path .. "blastman/blastman1.zip", name = "BlastMan", mugshot = npc_path .. "blastman/mug.png", weight = 60},
    {id = npc_path .. "burnerman/burnerman1.zip", name = "BurnerMan", mugshot = npc_path .. "burnerman/mug.png", weight = 55},
    {id = npc_path .. "colonel/colonel1.zip", name = "Colonel", mugshot = npc_path .. "colonel/mug.png", weight = 70},
    {id = npc_path .. "circusman/circusman1.zip", name = "CircusMan", mugshot = npc_path .. "circusman/mug.png", weight = 45},
    {id = npc_path .. "cutman/cutman1.zip", name = "CutMan", mugshot = npc_path .. "cutman/mug.png", weight = 40},
    {id = npc_path .. "elementman/elementman1.zip", name = "ElementMan", mugshot = npc_path .. "elementman/mug.png", weight = 65},
    {id = npc_path .. "fireman/fireman1.zip", name = "FireMan", mugshot = npc_path .. "fireman/mug.png", weight = 58},
    {id = npc_path .. "gbeast-megaman/gbeast-megaman1.zip", name = "Giga Beast", mugshot = npc_path .. "gbeast-megaman/mug.png", weight = 80},
    {id = npc_path .. "gutsman/gutsman1.zip", name = "GutsMan", mugshot = npc_path .. "gutsman/mug.png", weight = 62},
    {id = npc_path .. "hatman/hatman1.zip", name = "HatMan", mugshot = npc_path .. "hatman/mug.png", weight = 48},
    {id = npc_path .. "iceman/iceman1.zip", name = "IceMan", mugshot = npc_path .. "iceman/mug.png", weight = 52},
    {id = npc_path .. "jammingman/jammingman1.zip", name = "JammingMan", mugshot = npc_path .. "jammingman/mug.png", weight = 47},
    {id = npc_path .. "protoman/protoman1.zip", name = "ProtoMan", mugshot = npc_path .. "protoman/mug.png", weight = 75},
    {id = npc_path .. "quickman/quickman1.zip", name = "QuickMan", mugshot = npc_path .. "quickman/mug.png", weight = 68},
    {id = npc_path .. "roll/roll1.zip", name = "Roll", mugshot = npc_path .. "roll/mug.png", weight = 42},
    {id = npc_path .. "shadowman/shadowman1.zip", name = "ShadowMan", mugshot = npc_path .. "shadowman/mug.png", weight = 72},
    {id = npc_path .. "starman/starman1.zip", name = "StarMan", mugshot = npc_path .. "starman/mug.png", weight = 54},
    {id = npc_path .. "woodman/woodman1.zip", name = "WoodMan", mugshot = npc_path .. "woodman/mug.png", weight = 56},
}

local used_npcs_by_tournament = {}

function tournament_npcs.cleanup_tournament_npcs(tournament_id)
    used_npcs_by_tournament[tournament_id] = nil
end

-- Returns the canonical catalog subset. nil means every registered NPC.
-- Reject malformed lists, duplicate IDs and unknown IDs; never silently expand a filter.
function tournament_npcs.get_allowed_pool(ids)
    if ids==nil then ids=tournament_npcs.get_all_ids() end
    if type(ids)~="table" then return nil,"NPC selection must be an array." end
    local catalog,seen,pool={}, {}, {}
    for _,npc in ipairs(tournament_npcs.NPC_LIST) do catalog[npc.id]=npc end
    local count=0
    for k,id in pairs(ids) do
        if type(k)~="number" or k%1~=0 or k<1 or k>#ids or type(id)~="string"
            or not catalog[id] or seen[id] then return nil,"Invalid or duplicate NPC selection." end
        seen[id]=true; count=count+1
    end
    if count~=#ids then return nil,"NPC selection must be a dense array." end
    for _,npc in ipairs(tournament_npcs.NPC_LIST) do
        if seen[npc.id] then pool[#pool+1]=npc end
    end
    return pool
end

function tournament_npcs.get_all_ids()
    local ids={}
    for _,npc in ipairs(tournament_npcs.NPC_LIST) do ids[#ids+1]=npc.id end
    return ids
end

-- Atomic selection without replacement. Never falls back to excluded NPCs.
function tournament_npcs.get_unique_random_npcs(tournament_id,count,allowed_ids)
    if type(count)~="number" or count%1~=0 or count<0 then return nil,"Invalid NPC count." end
    local pool,err=tournament_npcs.get_allowed_pool(allowed_ids)
    if not pool then return nil,err end
    local used=tournament_id and used_npcs_by_tournament[tournament_id] or {}
    used=used or {}
    local available={}
    for _,npc in ipairs(pool) do
        if not used[npc.id] then available[#available+1]=npc end
    end
    if #available<count then return nil,"Not enough eligible NPCs to fill the bracket." end
    local npcs={}
    for _=1,count do
        local npc=table.remove(available,math.random(1,#available))
        used[npc.id]=true
        npcs[#npcs+1]={id=npc.id,name=npc.name,mugshot=npc.mugshot,weight=npc.weight,type="npc"}
    end
    if tournament_id then used_npcs_by_tournament[tournament_id]=used end
    return npcs
end

function tournament_npcs.get_unique_random_npc(tournament_id,allowed_ids)
    local selected,err=tournament_npcs.get_unique_random_npcs(tournament_id,1,allowed_ids)
    return selected and selected[1],err
end

function tournament_npcs.get_random_npc()
    if #tournament_npcs.NPC_LIST == 0 then
        return {
            id = npc_path .. "airman/airman1.zip",
            name = "AirMan",
            mugshot = npc_path .. "airman/mug.png",
            weight = 50,
            type = "npc",
        }
    end

    local npc = tournament_npcs.NPC_LIST[math.random(1, #tournament_npcs.NPC_LIST)]
    return {
        id = npc.id,
        name = npc.name,
        mugshot = npc.mugshot,
        weight = npc.weight,
        type = "npc",
    }
end

function tournament_npcs.get_random_npcs(count)
    local npcs = {}
    for _ = 1, count do
        npcs[#npcs + 1] = tournament_npcs.get_random_npc()
    end
    return npcs
end

return tournament_npcs
