-- Rank numbers are EZEncounters authored indices, not native enum values.
-- One token per distinct Navi. Bare IDs preserve the old authored defaults.
local V={
    order={1,2,3,4,5,6,8},
    labels={[1]="V1",[2]="V2",[3]="V3",[4]="SP",[5]="EX",[6]="DS",[8]="NM"},
    supported={
        blizzardman="12346",airman="1234",blastman="145",burnerman="1234",colonel="12348",
        circusman="1458",cutman="1458",elementman="1458",fireman="12348",
        ["gbeast-megaman"]="14",gutsman="12348",hatman="1234",iceman="1234",
        jammingman="1234",protoman="1234",quickman="12348",roll="1",
        shadowman="1234",starman="1234",woodman="1234"
    }
}
function V.available(id)
    return V.supported[id:match("^npc:(.+)$")]
end
function V.default(id) return id=="npc:quickman" and "3" or "1" end
function V.has(mask,r)
    return V.labels[r]~=nil and mask:find(tostring(r),1,true)~=nil
end
function V.decode(token)
    if type(token)~="string" then return end
    token=token:gsub("^/server/assets/tourney/npc%-navis/([^/]+)/[^/]+%.zip$", "npc:%1")
    local id,mask=token:match("^([^@]+)@(%d+)$")
    if not id then id=token;mask=V.default(id) end
    local allowed=V.available(id)
    if not allowed or #mask>#allowed then return end
    local canonical=""
    for r in allowed:gmatch(".") do
        if mask:find(r,1,true) then canonical=canonical..r end
    end
    if #canonical==#mask then return id,canonical end
end
function V.encode(id,mask)
    if mask==V.default(id) then return id end
    return id.."@"..mask
end
function V.selection(tokens)
    local selected={}
    for _,token in ipairs(tokens) do
        local id,mask=V.decode(token)
        assert(id and not selected[id],"Invalid tournament selection")
        selected[id]=mask
    end
    return selected
end
-- A bulk edit touches only its addressed row or column.
function V.edit(list,tokens,navi,rank,on)
    local selected,out=V.selection(tokens),{}
    for _,npc in ipairs(list) do
        local id=npc.id
        local old,mask=selected[id] or "",""
        for digit in V.available(id):gmatch(".") do
            local r=tonumber(digit)
            local enabled=V.has(old,r)
            if (not navi or navi==id) and (not rank or rank==r) then enabled=on end
            if enabled then mask=mask..digit end
        end
        if mask~="" then out[#out+1]=V.encode(id,mask) end
    end
    return out
end
return V
