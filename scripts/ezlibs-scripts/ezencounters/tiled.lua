-- Tiled references describe overworld encounters only. Never accept activity
-- sessions, PvP opponents, arbitrary rewards or executable callbacks here.
local M={}
local function clean(v)
    return tostring(v or ""):match("^%s*(.-)%s*$")
end
local function enabled(v) return tostring(v)=="true" end
local function link(area,id,kind)
    if clean(id)=="" or tonumber(id)==0 then return end
    local obj=require("scripts/ezlibs-scripts/ezcache").get_object_by_id_cached(area,assert(tonumber(id),"bad reference for "..kind))
    assert(obj and (obj.type==kind or obj.class==kind or (kind=="Encounter Pool" and (obj.type=="Encounter Config" or obj.class=="Encounter Config"))),"expected "..kind.." #"..tostring(id))
    return obj.custom_properties or {}
end
local function words(s)
    local out={}
    for item in clean(s):gmatch("[^,]+") do
        if clean(item)~="" then out[#out+1]=clean(item) end
    end
    return out
end
local function build(api,pid,area,obj,tables)
    local props=obj.custom_properties or {}
    local chain=link(area,props.Chain,"Encounter Chain")
    local ids=chain and words(chain.Configs) or {props["Encounter Config"]}
    assert(#ids>0 and #ids<=32,"expected 1-32 encounter configs")
    if chain then assert((tonumber(props["Encounter Config"]) or 0)==0,"choose a config or chain") end
    local requests={}
    for i,id in ipairs(ids) do
        local c=assert(link(area,id,"Encounter Config"),"missing encounter config")
        local base=clean(c["Base Area"])
        if base=="" then base=area end
        local name=clean(c["Encounter Name"])
        local mode=c["Encounter Mode"] or "Auto"
        local category=c["Encounter Category"] or "Auto"
        local pool=link(area,c["Encounter Pool"],"Encounter Pool")
        if mode=="Pool" and not pool then pool=c end
        if mode=="Fixed" then assert(name~="","missing fixed encounter") end
        if pool or mode=="Category" or name=="" then
            local allowed=words(pool and pool.Names)
            local weights={}
            for k,v in pairs(pool or {}) do
                local index=k:match("^Name (%d+)$")
                if index and clean(v)~="" then
                    allowed[#allowed+1]=clean(v)
                    weights[clean(v)]=tonumber(pool["Weight "..index])
                end
            end
            local candidates={}
            local section=category=="Auto" and "encounters" or category
            assert(section=="encounters" or section=="bosses" or section=="special_encounters","invalid section")
            for _,d in ipairs((tables[base] or {})[section] or {}) do
                local use=#allowed==0
                for _,v in ipairs(allowed) do if d.name==v then use=true end end
                if use then candidates[#candidates+1]={name=d.name,weight=weights[d.name] or d.weight} end
            end
            name=assert(api.pick_encounter_from_table({encounters=candidates}),"empty encounter pool").name
        elseif category~="Auto" then
            local matched=false
            for _,d in ipairs((tables[base] or {})[category] or {}) do
                if d.name==name then matched=true end
            end
            assert(matched,"encounter not found in "..category)
        end
        local m=link(area,c.Modifier,"Encounter Modifier") or {}
        local fx=link(area,c.Effects,"Encounter Effects") or {}
        local rewards=link(area,c.Rewards,"Encounter Rewards") or {}
        local mods={}
        if tonumber(m.Scale) and tonumber(m.Scale)~=0 then mods.scale=tonumber(m.Scale) end
        if tonumber(m["HP Multiplier"]) and tonumber(m["HP Multiplier"])~=1 then
            mods.enemy_hp_multiplier=tonumber(m["HP Multiplier"])
        end
        requests[i]={player_id=pid,source={area_id=base,name=name},trigger=obj,
            modifiers=mods,effects=words(fx.Names),rewards=not enabled(rewards.Disable)}
        local preview,why=api.inspect(requests[i])
        assert(preview,why)
    end
    return requests,chain and enabled(chain["Final Only"])
end
function M.resolve(...)
    local ok,r,flag=pcall(build,...)
    if not ok then return nil,tostring(r) end
    return r,flag
end
return M
