-- Pure per-match data. No global roster, network state or turn authority.
local API={Shapes=require("scripts/combatAPI/shapes"),Targeting=require("scripts/combatAPI/targeting")}
local Match={}
Match.__index=Match
function API.new()
    return setmetatable({teams={},actors={},by_entity={},serial=0},Match)
end
function Match:team(id,limit)
    if not self.teams[id] then
        self.teams[id]={id=id,points=0,limit=math.max(0,math.floor(limit or 0))}
    end
    return self.teams[id]
end
function Match:register(entity,spec)
    local old=self.by_entity[entity]
    if old then return old end
    self.serial=self.serial+1
    local a={id=self.serial,entity=entity,role=spec.role,profile=spec.profile,
        team=self:team(spec.team),owner_id=spec.owner_id,controller_id=spec.controller_id,
        controller_type=spec.controller_id and "player" or "ai"}
    self.by_entity[entity],self.actors[a.id]=a,a
    return a
end
function Match:remove(entity)
    local a=self.by_entity[entity]
    if a then self.actors[a.id]=nil;self.by_entity[entity]=nil end
end
function Match:relationship(actor,target)
    local a,b=self.by_entity[actor],self.by_entity[target]
    if not a or not b then return nil end
    if a==b then return "Self" end
    if a.team==b.team then return "Ally" end
    if a.team.id=="neutral" or b.team.id=="neutral" then return "Neutral" end
    return "Opponent"
end
function Match:allows(actor,target,filter)
    local r=self:relationship(actor,target)
    return r~=nil and (r==filter or filter=="Any" or (filter=="AllyOrSelf" and (r=="Ally" or r=="Self")))
end
function Match:assign(entity,controller)
    local a=assert(self.by_entity[entity])
    a.controller_id=controller
    a.controller_type=controller and "player" or "ai"
end
function API.change(team,delta)
    assert(type(delta)=="number" and delta==math.floor(delta) and math.abs(delta)<math.huge)
    if team.points+delta<0 then return false end
    team.points=math.min(team.limit,team.points+delta)
    return true
end
return API
