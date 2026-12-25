-- Shared by Tiled generation, runtime validation, preflight and live entities.
local Combat=require("scripts/combatAPI/main")
local P={base={},effects={},enums={
    LiberationAIType={"Auto","simple_charge","ranged","shockwave_line","patterned_attack","roll_heart_whip","shademan_ambush","bladia_strike"},
    LiberationAttackShape=Combat.Shapes.names,
    LiberationTargeting=Combat.Targeting.names,
    LiberationMovementMode={"Auto","stationary","approach","reposition"},
    LiberationAttackProfile={}, LiberationAttackEffect={"Auto"},
    LiberationAttackCycle={"First Valid","Cycle"},
    LiberationAttackMotion={"Auto","Instant","Travel"},
}}
local E=P.enums
P.fields={["AI Type"]=E.LiberationAIType,["OW Attack Shape"]=E.LiberationAttackShape,
    ["OW Targeting"]=E.LiberationTargeting,["OW Movement Mode"]=E.LiberationMovementMode,
    ["Base Attack"]=E.LiberationAttackProfile,["OW Effect"]=E.LiberationAttackEffect,
    ["OW Motion"]=E.LiberationAttackMotion,["Attack Selection"]=E.LiberationAttackCycle}
local function copy(t)
    if type(t)~="table" then return t end
    local o={};for k,v in pairs(t) do o[k]=copy(v) end;return o
end
P.copy=copy
function P.register(name,profile)
    assert(not P.base[name] and #profile.stages>0)
    P.base[name]=copy(profile)
    table.insert(E.LiberationAttackProfile,name)
    for _,s in ipairs(profile.stages) do
        if s.effect and not P.effects[s.effect] then
            P.effects[s.effect]=s.state or s.effect:upper()
            table.insert(E.LiberationAttackEffect,s.effect)
        end
    end
end
-- Load the data-only definitions without registering enemies or requiring Net.
require("scripts/ezlibs-custom/nebulous-liberations/liberations/enemies/template_directional_attacks")({
    register=function(name,t) P.register(name,t.attack_profile) end})
table.sort(E.LiberationAttackProfile)
table.sort(E.LiberationAttackEffect)

local function positive(v)
    local n=tonumber(v)
    if n and n>0 and n<math.huge then return n end
end
function P.valid(field,value)
    if value==nil or value=="" then return true end
    for _,v in ipairs(P.fields[field] or {}) do if v==value then return true end end
    return false
end
function P.build(props)
    local name=props["Base Attack"] or "Quaker"
    if not P.base[name] then return nil,"Base Attack" end
    for field in pairs(P.fields) do
        if not P.valid(field,props[field]) then return nil,field end
    end
    local p=copy(P.base[name])
    p.name=props["Attack Name"]~="" and props["Attack Name"] or name
    p.targeting=props["OW Targeting"]
    p.attack_damage=positive(props["OW Attack Damage"]) or p.attack_damage
    p.telegraph_seconds=positive(props["OW Telegraph Seconds"]) or p.telegraph_seconds
    p.windup_seconds=positive(props["OW Windup Seconds"]) or p.windup_seconds
    local range=positive(props["OW Attack Range"])
    if range then range=math.min(8,math.max(1,math.floor(range))) end
    local radius=positive(props["OW Radius"])
    local shape=props["OW Attack Shape"]
    local motion=props["OW Motion"]
    local effect=props["OW Effect"]
    local function geometry(s)
        if shape and shape~="" and shape~="Auto" then s.shape=nil;s.shape_type=shape end
        if range then s.range=range end
        if radius then s.radius=radius end
    end
    geometry(p.telegraph)
    for i,s in ipairs(p.stages) do
        if i==1 and motion=="Travel" then s.motion="travel";s.range=s.range or range or 1 end
        if motion=="Instant" then s.motion=nil end
        if P.effects[effect] then s.effect=effect;s.state=P.effects[effect] end
        if i>1 and name=="Piranha" then
            s.offset_y=(range or 4)-1
        else
            geometry(s)
        end
        s.duration=positive(props["OW Step Seconds"]) or s.duration
    end
    return p
end
return P
