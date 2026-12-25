-- Mission rules for the boss team's independent Liberation Points.
local Combat=require("scripts/combatAPI/main")
local D={}
local function integer(v,default,low,high)
    v=tonumber(v)
    if not v or v~=v or math.abs(v)==math.huge then return default end
    return math.max(low,math.min(high,math.floor(v)))
end
function D.init(m,p)
    p=p or {}
    m.combat=Combat.new()
    m.combat:team("liberators")
    local team=m.combat:team("bosses",integer(p["Max Darkloid Points"],9,1,99))
    if m.commander_id then
        m.darkloid={team=team,threshold=integer(p["Darkloid Damage Per Point"],100,0,999999),
            progress=0,spent={}}
    end
end
function D.enemy(m,e,controlled)
    if not m.combat then return end
    local owner=e.player_id or (controlled and m.commander_id)
    m.combat:register(e,{team="bosses",role=e.is_boss and "boss" or "virus",
        profile=e.template_name,owner_id=owner,controller_id=owner})
end
local function active(m)
    return m.darkloid and m.commander_id and not m.versus_result and not m.disposed
        and not m.needs_disposal and m.commander_player and not m.commander_player.disconnected
end
local function change(m,n)
    local t=m.darkloid.team
    if not Combat.change(t,n) then return false end
    local gauge=m.points_gauges and m.points_gauges[m.commander_id]
    if gauge then pcall(gauge.set_value,gauge,t.points) end
    return true
end
function D.earn(m,amount)
    if not active(m) or type(amount)~="number" or amount<=0 or amount>=math.huge or amount~=math.floor(amount) then return false end
    return change(m,amount)
end
function D.clear_munition(m)
    if not m.darkloid then return end
    m.darkloid.munition=nil
    m.darkloid.munition_pending=nil
end

function D.begin_phase(m)
    if not active(m) or m.darkloid.phase==m.phase then return end
    D.clear_munition(m)
    m.darkloid.phase=m.phase
    m.darkloid.spent={}
    D.earn(m,1)
end
function D.damage(m,e,s,n)
    if not active(m) or not e or not n or n<=0 or n~=n or n==math.huge then return end
    local d=m.darkloid
    local actor=m.combat.by_entity[e]
    if d.threshold==0 or d.team.points==d.team.limit or not actor or actor.team~=d.team
        or not m.combat:allows(e,s,"Opponent") or m.player_sessions[s.player.id]~=s then return end
    local total=d.progress+math.floor(n)
    d.progress=total%d.threshold
    local gain=math.floor(total/d.threshold)
    if gain>0 then D.earn(m,gain) end
end
function D.points_label(n)
    return tostring(n)..(n==1 and " Darkloid Point" or " Darkloid Points")
end

D.abilities={
    {id="repair",label="Dark Repair",cost=2,description="Heal 20% max HP"},
    {id="step",label="Dark Step",cost=1,description="Move again before attack"},
    {id="munition",label="Dark Munition",cost=3,description="Surround targets on hit"},
}
function D.available(m,e,status,a)
    local known=false
    for _,ability in ipairs(D.abilities) do if ability==a then known=true;break end end
    if not status or not known then return false end
    if m.darkloid and m.darkloid.equipped and m.darkloid.equipped~=a.id then return false end
    if not active(m) or not m.commander or not m.commander.active or m.commander.timed_out
        or m.darkloid.phase~=m.phase or m.darkloid.spent[a.id] or m.darkloid.team.points<a.cost
        or not e or not e.health or e.health<=0 then return false end
    local actor=m.combat.by_entity[e]
    if not actor or actor.controller_id~=m.commander_id or actor.team~=m.darkloid.team then return false end
    if a.id=="munition" then return not status.attacked and m.dark_panel_style~=nil end
    if a.id=="repair" then return e.max_health and e.health<e.max_health end
    return a.id=="step" and status.moved==true and not status.attacked
end
function D.use(m,e,status,a)
    if not D.available(m,e,status,a) then return false end
    if a.id=="repair" then
        local old=e.health
        e.health=math.min(e.max_health,old+math.ceil(e.max_health*.2))
        local ok,done=pcall(function()
            if e.player_id then
                return require("scripts/ezlibs-custom/nebulous-liberations/liberations/versus_battle").sync_boss(m)
            end
            require("scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_helpers").update_name(e)
            return true
        end)
        if not ok or not done then e.health=old;return false end
    elseif a.id=="munition" then
        m.darkloid.munition=e
    else
        status.moved=false
    end
    m.darkloid.spent[a.id]=true
    return change(m,-a.cost)
end
-- Only resolved contacts from this piece count. No damage threshold applies.
function D.contacts(m,e,records)
    if not m or not active(m) or m.darkloid.munition~=e or m.darkloid.phase~=m.phase
        or not m.commander or not m.commander.active or m.commander.timed_out then return end
    local actor=m.combat.by_entity[e]
    if not actor or actor.team~=m.darkloid.team or actor.controller_id~=m.commander_id then return end
    require("scripts/ezlibs-custom/nebulous-liberations/liberations/dark_munition").spread(m,e,records)
end

-- The command promise resolves after attack movement and recovery.
function D.finish_attack(m,e)
    local d=m.darkloid
    if not d or d.munition~=e then return end
    local pending=d.munition_pending
    D.clear_munition(m)
    if not pending or not active(m) or d.phase~=m.phase or not m.commander
        or not m.commander.active or m.commander.timed_out then return end
    local actor=m.combat.by_entity[e]
    if not actor or actor.team~=d.team or actor.controller_id~=m.commander_id then return end
    require("scripts/ezlibs-custom/nebulous-liberations/liberations/dark_munition").finish(m,pending)
end
return D
