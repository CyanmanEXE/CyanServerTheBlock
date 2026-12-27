local S={}
local private={results_callback=true,_base_area_id=true,rewards=true,persistent_health=true,
    enemy_rewards=true,weight=true}
local function clone(v,seen,wire)
    if type(v)~="table" then return v end
    if seen[v] then
        if wire then error("cyclic encounter payload") end
        return seen[v]
    end
    local out={}
    seen[v]=out
    for k,x in pairs(v) do
        local typ=type(x)
        if not wire or (not private[k] and (type(k)=="string" or type(k)=="number")
            and (typ=="table" or typ=="number" or typ=="string" or typ=="boolean")) then
            out[k]=clone(x,seen,wire)
        end
    end
    if wire then seen[v]=nil end
    return out
end
function S.copy(v) return clone(v,{},false) end
function S.merge(base,overrides)
    local result=S.copy(base or {})
    for k,v in pairs(overrides or {}) do result[k]=S.copy(v) end
    return result
end
function S.payload(draft)
    return clone(draft,{},true)
end
return S
