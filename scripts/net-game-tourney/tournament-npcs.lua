local V = require("scripts/net-game-tourney/npc-versions")
-- tournament-npcs.lua
local tournament_npcs = {}

local npc_path = "/server/assets/tourney/npc-navis/"

tournament_npcs.NPC_LIST = {
    {id = "npc:airman", name = "AirMan", mugshot = npc_path .. "airman/mug.png", weight = 50},
    {id = "npc:blastman", name = "BlastMan", mugshot = npc_path .. "blastman/mug.png", weight = 60},
    {id = "npc:blizzardman", name = "BlizzardMan", mugshot = npc_path .. "blizzardman/mug.png", weight = 60},
    {id = "npc:burnerman", name = "BurnerMan", mugshot = npc_path .. "burnerman/mug.png", weight = 55},
    {id = "npc:colonel", name = "Colonel", mugshot = npc_path .. "colonel/mug.png", weight = 70},
    {id = "npc:circusman", name = "CircusMan", mugshot = npc_path .. "circusman/mug.png", weight = 45},
    {id = "npc:cutman", name = "CutMan", mugshot = npc_path .. "cutman/mug.png", weight = 40},
    {id = "npc:elementman", name = "ElementMan", mugshot = npc_path .. "elementman/mug.png", weight = 65},
    {id = "npc:fireman", name = "FireMan", mugshot = npc_path .. "fireman/mug.png", weight = 58},
    {id = "npc:gbeast-megaman", name = "Giga Beast", mugshot = npc_path .. "gbeast-megaman/mug.png", weight = 80},
    {id = "npc:gutsman", name = "GutsMan", mugshot = npc_path .. "gutsman/mug.png", weight = 62},
    {id = "npc:hatman", name = "HatMan", mugshot = npc_path .. "hatman/mug.png", weight = 48},
    {id = "npc:iceman", name = "IceMan", mugshot = npc_path .. "iceman/mug.png", weight = 52},
    {id = "npc:jammingman", name = "JammingMan", mugshot = npc_path .. "jammingman/mug.png", weight = 47},
    {id = "npc:protoman", name = "ProtoMan", mugshot = npc_path .. "protoman/mug.png", weight = 75},
    {id = "npc:quickman", name = "QuickMan", mugshot = npc_path .. "quickman/mug.png", weight = 68},
    {id = "npc:roll", name = "Roll", mugshot = npc_path .. "roll/mug.png", weight = 42},
    {id = "npc:shadowman", name = "ShadowMan", mugshot = npc_path .. "shadowman/mug.png", weight = 72},
    {id = "npc:starman", name = "StarMan", mugshot = npc_path .. "starman/mug.png", weight = 54},
    {id = "npc:woodman", name = "WoodMan", mugshot = npc_path .. "woodman/mug.png", weight = 56},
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
        local id,mask=V.decode(id)
        if type(k)~="number" or k%1~=0 or k<1 or k>#ids or type(id)~="string"
            or not catalog[id] or seen[id] then return nil,"Invalid or duplicate NPC selection." end
        seen[id]=mask; count=count+1
    end
    if count~=#ids then return nil,"NPC selection must be a dense array." end
    for _,npc in ipairs(tournament_npcs.NPC_LIST) do
        if seen[npc.id] then
            local copy={}
            for k,v in pairs(npc) do copy[k]=v end
            copy.versions=seen[npc.id]
            pool[#pool+1]=copy
        end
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
        local i=#npc.versions==1 and 1 or math.random(#npc.versions)
        local rank=tonumber(npc.versions:sub(i,i))
        npcs[#npcs+1]={id=npc.id,rank=rank,name=npc.name.." "..V.labels[rank],mugshot=npc.mugshot,weight=npc.weight,type="npc"}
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
            id = "npc:airman",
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


local definitions = {
    ["npc:airman"] = {enemies={{name="AirMan",rank=1}},positions={{0,0,0,0,0,0},{0,0,0,0,1,0},{0,0,0,0,0,0}},tiles={{1,1,1,1,1,1},{1,1,1,1,1,1},{1,1,1,1,1,1}}},
    ["npc:blizzardman"] = {enemies={{name="BlizzardMan",rank=1}},positions={{0,0,0,0,0,0},{0,0,0,0,1,0},{0,0,0,0,0,0}},tiles={{1,1,1,1,1,1},{1,1,1,1,1,1},{1,1,1,1,1,1}}},
    ["npc:blastman"] = {enemies={{name="BlastMan",rank=1}},positions={{0,0,0,0,0,0},{0,0,0,0,1,0},{0,0,0,0,0,0}},tiles={{1,1,1,1,1,1},{1,1,1,1,1,1},{1,1,1,1,1,1}}},
    ["npc:burnerman"] = {enemies={{name="BurnerMan",rank=1}},positions={{0,0,0,0,0,0},{0,0,0,0,0,1},{0,0,0,0,0,0}},tiles={{1,1,1,1,1,1},{1,1,1,1,1,1},{1,1,1,1,1,1}}},
    ["npc:colonel"] = {enemies={{name="Colonel",rank=1}},positions={{0,0,0,0,0,0},{0,0,0,0,1,0},{0,0,0,0,0,0}},tiles={{1,1,1,1,1,1},{1,1,1,1,1,1},{1,1,1,1,1,1}}},
    ["npc:circusman"] = {enemies={{name="CircusMan",rank=1}},positions={{0,0,0,0,0,0},{0,0,0,0,1,0},{0,0,0,0,0,0}},tiles={{1,1,1,1,1,1},{1,1,1,1,1,1},{1,1,1,1,1,1}}},
    ["npc:cutman"] = {enemies={{name="CutMan",rank=1}},positions={{0,0,0,0,0,0},{0,0,0,0,0,1},{0,0,0,0,0,0}},tiles={{1,1,1,1,1,1},{1,1,1,1,1,1},{1,1,1,1,1,1}}},
    ["npc:elementman"] = {enemies={{name="ElementMan",rank=1}},positions={{0,0,0,0,0,0},{0,0,0,0,1,0},{0,0,0,0,0,0}},tiles={{1,1,1,1,1,1},{1,1,1,1,1,1},{1,1,1,1,1,1}}},
    ["npc:fireman"] = {enemies={{name="FireManPoN",rank=1}},positions={{0,0,0,0,0,0},{0,0,0,0,1,0},{0,0,0,0,0,0}},tiles={{13,1,1,1,1,13},{1,1,13,13,1,1},{13,1,1,1,1,13}}},
    ["npc:gbeast-megaman"] = {enemies={{name="GregarBeast",rank=1}},positions={{0,0,0,0,0,0},{0,0,0,0,1,0},{0,0,0,0,0,0}},tiles={{1,1,1,1,1,1},{1,1,1,1,1,1},{1,1,1,1,1,1}}},
    ["npc:gutsman"] = {enemies={{name="GutsManPoN",rank=1}},positions={{0,0,0,0,0,0},{0,0,0,0,1,0},{0,0,0,0,0,0}},tiles={{1,1,1,1,1,1},{1,1,1,1,1,1},{1,1,1,1,1,1}}},
    ["npc:hatman"] = {enemies={{name="HatMan",rank=1}},positions={{0,0,0,0,0,0},{0,0,0,0,1,0},{0,0,0,0,0,0}},tiles={{1,1,1,1,1,1},{1,1,1,1,1,1},{1,1,1,1,1,1}}},
    ["npc:iceman"] = {enemies={{name="IceManPoN",rank=1}},positions={{0,0,0,0,0,0},{0,0,0,0,1,0},{0,0,0,0,0,0}},tiles={{1,12,12,1,1,1},{12,1,12,1,1,1},{1,12,12,1,1,1}}},
    ["npc:jammingman"] = {enemies={{name="JammingMan",rank=1}},positions={{0,0,0,0,0,0},{0,0,0,0,1,0},{0,0,0,0,0,0}},tiles={{1,1,2,2,1,1},{1,1,1,1,1,1},{1,1,2,2,1,1}}},
    ["npc:protoman"] = {enemies={{name="ProtomanPoN",rank=1}},positions={{0,0,0,0,0,0},{0,0,0,0,1,0},{0,0,0,0,0,0}},tiles={{1,1,1,1,1,1},{1,1,1,1,1,1},{1,1,1,1,1,1}}},
    ["npc:quickman"] = {enemies={{name="QuickMan",rank=3}},positions={{0,0,0,0,0,0},{0,0,0,0,1,0},{0,0,0,0,0,0}},tiles={{1,1,1,1,1,1},{1,1,1,1,1,1},{1,1,1,1,1,1}}},
    ["npc:roll"] = {enemies={{name="Roll",rank=1}},positions={{0,0,0,0,0,0},{0,0,0,0,1,0},{0,0,0,0,0,0}},tiles={{1,1,1,1,1,1},{1,1,1,1,1,1},{1,1,1,1,1,1}}},
    ["npc:shadowman"] = {enemies={{name="ShadowManPoN",rank=1}},positions={{0,0,0,0,0,0},{0,0,0,0,1,0},{0,0,0,0,0,0}},tiles={{1,9,1,1,9,1},{9,9,9,9,9,9},{1,9,1,1,9,1}}},
    ["npc:starman"] = {enemies={{name="StarMan",rank=1}},positions={{0,0,0,0,0,0},{0,0,0,0,1,0},{0,0,0,0,0,0}},tiles={{1,1,1,1,1,1},{1,1,1,1,1,1},{1,1,1,1,1,1}}},
    ["npc:woodman"] = {enemies={{name="WoodmanPoN",rank=1}},positions={{0,0,0,0,0,0},{0,0,0,0,1,0},{0,0,0,0,0,0}},tiles={{1,1,1,1,1,9},{1,1,1,1,9,9},{1,1,1,1,1,9}}},
}
local function copy(v) if type(v)~="table" then return v end local t={} for k,x in pairs(v) do t[k]=copy(x) end return t end
function tournament_npcs.encounter(npc, hp)
    local d=definitions[npc.id]
    if not d then return nil end
    d=copy(d)
    if npc.rank~=nil then
        if not V.has(V.available(npc.id),npc.rank) then return nil end
        d.enemies[1].rank=npc.rank
    end
    d.parser="standard"
    d.no_results=true; d.no_battle_rewards=true
    if hp then d.enemies[1].max_hp=hp; d.enemies[1].starting_hp=hp end
    return d
end
return tournament_npcs
