-- Mission-local owned actors. Preview and AI call the same side-effect-free planner.
local root="scripts/ezlibs-custom/nebulous-liberations/liberations/"
local Seq=require("scripts/combatAPI/sequence")
local Pos=require("scripts/combatAPI/positioning")
local H=require(root.."enemy_helpers")
local Actor=require(root.."enemy_actor")
local Pose=require(root.."ai/caster_pose")
local Runtime=require(root.."ai/attack_runtime")
local Profiles=require(root.."combat_profiles")
local D=require("scripts/libs/direction")
local M={}
local function point(o) return {x=math.floor(o.x),y=math.floor(o.y),z=math.floor(o.z)} end
local function dist(a,b) return math.max(math.abs(a.x-b.x),math.abs(a.y-b.y)) end
local function live(e)
    return e.id and Actor.live(e) and e.instance and not e.instance.disposed and not e.instance.versus_result and (e.health or 1)>0
end
local function valid(m,p)
    local ok,t=pcall(Net.get_tile,m.area_id,p.x,p.y,p.z)
    return ok and type(t)=="table" and (tonumber(t.gid) or 0)>0
end
local function aim(a,t)
    local x,y=t.x-a.x,t.y-a.y
    if math.abs(x)>math.abs(y) then
        if x>0 then return D.DOWN_RIGHT,1,0,"DR" end
        return D.UP_LEFT,-1,0,"UL"
    end
    if y>0 then return D.DOWN_LEFT,0,1,"DL" end
    return D.UP_RIGHT,0,-1,"UR"
end
local function players(e)
    local m=e.instance
    local a={}
    for _,s in pairs(m.player_sessions or {}) do
        if s.player and (s.health or 0)>0 and (not s.is_active or s:is_active()) and math.floor(s.player.z)==e.z
            and (not m.combat or m.combat:allows(e,s,"Opponent")) then a[#a+1]=s end
    end
    table.sort(a,function(x,y)return tostring(x.player.id)<tostring(y.player.id) end)
    return a
end
local function hits(sessions,cells)
    local a={}
    for _,s in ipairs(sessions) do
        local t=point(s.player)
        for _,c in ipairs(cells) do
            if c.x==t.x and c.y==t.y and c.z==t.z then a[#a+1]=s;break end
        end
    end
    return a
end
local function origins(e,q,t,manual)
    if q.move=="adjacent" or q.move=="ambush" then
        local choices=Pos.destinations(e,{special=true,positioning=q.move=="ambush" and "Ambush" or "Adjacent"},t,H.clear_destination,D)
        for _,a in ipairs(choices) do a.z=e.z;a.special=true end
        return choices
    end
    local out={point(e)}
    local r=(q.move=="stay" or (manual and q.kind~="move")) and 0 or q.steps
    for i=-r,r do for j=-r,r do
        local steps=math.abs(i)+math.abs(j)
        if steps>0 and steps<=r and H.can_move_to(e.instance,e.x+i,e.y+j,e.z,e) then
            out[#out+1]={x=e.x+i,y=e.y+j,z=e.z}
        end
    end end
    return out
end
local function slot(e,key)
    local units=e.instance.owUnits
    return units and units[e] and units[e][key]
end
local function healTarget(e,r)
    local best,d
    for _,ally in ipairs(e.instance.enemies or {}) do
        if ally~=e and ally.z==e.z and live(ally) and ally.health<ally.max_health and dist(e,ally)<=r then
            if not d or dist(e,ally)<d then best,d=ally,dist(e,ally) end
        end
    end
    return best or (e.health<e.max_health and e or nil)
end
function M.plans(e,profile,manual,unit)
    local q=profile.sequence
    local m=e.instance
    local turn=m.owTurn or 0
    if not live(e) or (not unit and e.owReady and (e.owReady[profile] or 0)>turn) then return {} end
    local owned=unit or slot(e,q.slot)
    local kind=unit and "cast" or q.kind
    if manual and kind=="move" then return {} end -- use the commander Move budget
    if kind=="spawn" and (owned or (m.owCount or 0)>=24) then return {} end
    if kind=="command" and (not owned or owned.control~="manual" or owned.used==turn or owned.born==turn) then return {} end
    local source=(kind=="command" or unit) and owned or e
    local range=unit and q.reach or q.range
    local sessions=players(e)
    local near={}
    for _,s in ipairs(sessions) do if dist(source,point(s.player))<=range then near[#near+1]=s end end
    if not unit and ((q.condition=="low" and e.health*100>e.max_health*q.hp)
       or (q.condition=="crowd" and #near<q.minimum) or (q.condition=="alone" and #near~=1)) then return {} end
    if kind=="heal" then
        local a=healTarget(e,range)
        if a then return {{ally=a,direction="Heal",cells={point(a)},hits={}}} end
        return {}
    end
    local plans={}
    for _,s in ipairs(near) do
        local t=point(s.player)
        local choices=source==e and origins(e,q,t,manual) or {point(source)}
        local best
        for _,o in ipairs(choices) do
            local direction,dx,dy,suffix=aim(o,t)
            local plan={origin=o,direction=direction,suffix=suffix,session=s,unit=source~=e and source or nil}
            local ok=source~=e or q.move~="align" or o.x==t.x or o.y==t.y
            if kind=="spawn" then
                local spawn=q.place=="target" and t or q.place=="front" and Seq.project(o,dx,dy,{0,1}) or point(o)
                plan.spawn=spawn;plan.cells={spawn};plan.hits={}
                ok=ok and valid(m,spawn)
            elseif kind=="move" then
                plan.cells={o};plan.hits={}
                ok=ok and dist(o,t)<dist(e,t) and dist(o,e)>0
            else
                plan.phases,plan.cells=Seq.expand(q,o,t,dx,dy,function(c)return valid(m,c) end)
                plan.hits=hits(sessions,plan.cells)
                ok=ok and #hits({s},plan.cells)>0
            end
            local steps=math.abs(o.x-source.x)+math.abs(o.y-source.y)
            plan.cost=(o.special and 0 or steps)+(kind=="move" and dist(o,t)*10 or 0)
            if q.target=="most" then plan.cost=plan.cost-100*#plan.hits end
            if ok and (not best or plan.cost<best.cost) then best=plan end
        end
        if best then
            local d=dist(source,t)
            best.rank=q.target=="weakest" and s.health or q.target=="farthest" and -d or q.target=="most" and -#best.hits or d
            plans[#plans+1]=best
        end
    end
    table.sort(plans,function(a,b)
        if a.rank~=b.rank then return a.rank<b.rank end
        if a.cost~=b.cost then return a.cost<b.cost end
        return tostring(a.session.player.id)<tostring(b.session.player.id)
    end)
    return plans
end
local function pause(ms) if ms>0 then Async.await(Async.sleep(ms/1000)) end end
local function draw(e,c,s,suffix,dir)
    local state=s.effect=="snowball" and "FALL" or Profiles.effects[s.effect].."_"..suffix
    local id=Runtime.spawn_named(e,s.effect,state,dir,c.x,c.y,c.z+(s.travel=="fall" and 5 or 0))
    if id and s.travel=="fall" then Runtime.animate_falling_effect(id,c.z+1,s.ms/1000) end
    return id,state
end
local function remove(id) if id then pcall(Runtime.remove_effect,id) end end
local function strike(e,profile,plan)
    local used={}
    for _,phase in ipairs(plan.phases) do
        if not live(e) then return end
        local s=phase.spec
        if s.repeatHit then used={} end
        local sel=e.selection
        local original=rawget(sel.selection,"cells")
        sel.selection.cells=function()return phase.cells end
        Runtime.begin_telegraph(sel)
        sel.selection.cells=original
        pause(s.warning)
        local projectile,state
        for i=1,phase.path and #phase.cells or 1 do
            if not live(e) then break end
            local targets=phase.path and {phase.cells[i]} or phase.cells
            local ms=phase.path and math.max(340,s.ms) or s.ms
            local fx,visible={},{}
            for _,c in ipairs(targets) do
                if phase.path then
                    if projectile then
                        local _,_,_,suffix=aim(phase.cells[i-1],c)
                        -- A slash keeps its cast direction even around path corners.
                        if s.effect~="snowball" and s.effect~="sword_arc" then
                            state=Profiles.effects[s.effect].."_"..suffix
                        end
                        if not Runtime.move_effect(e,projectile,c.x+0.5,c.y+0.5,c.z,state,ms/1000) then break end
                    else projectile,state=draw(e,c,s,plan.suffix,plan.direction) end
                    if projectile then visible[#visible+1]=c end
                else
                    local id=draw(e,c,s,plan.suffix,plan.direction)
                    if id then fx[#fx+1]=id;visible[#visible+1]=c end
                end
            end
            if phase.path and #visible==0 then break end
            local pending={}
            for _,victim in ipairs(hits(players(e),visible)) do
                if not used[victim] then pending[#pending+1]=victim end
            end
            local records=#pending>0 and Runtime.prepare(e,pending,ms/1000)
            pause(ms)
            if records then
                local eligible,ready={},{}
                if live(e) then for _,victim in ipairs(hits(players(e),visible)) do eligible[victim]=true end end
                for _,r in ipairs(records) do
                    if eligible[r.original_session] then ready[#ready+1]=r;used[r.original_session]=true end
                end
                if #ready>0 then Runtime.impact(e,ready,s.damage>0 and s.damage or profile.attack_damage or e.attack_damage)
                else Runtime.finish_empty(e) end
            end
            for _,id in ipairs(fx) do remove(id) end
        end
        remove(projectile)
        if not e.instance.disposed then Runtime.end_telegraph(sel) end
    end
end
local skins={cloud={"thunder_cloud","IDLE_PALE"},sentry={"mettaur_ow","IDLE_DR"},prog={"prog","IDLE_DR"}}
local function spawn(e,profile,plan)
    local m,q,c=e.instance,profile.sequence,plan.spawn
    local skin=skins[q.skin]
    local path="/server/assets/ezlibs-custom/nebulous-liberations/bots/npcs/"..skin[1]
    local id=Runtime.spawn_effect(e,{area_id=m.area_id,texture_path=path..".png",animation_path=path..".animation",
        animation=skin[2],x=c.x+.5,y=c.y+.5,z=c.z,solid=false,warp_in=false,direction=plan.direction})
    if not id then return false end
    m.owUnits=m.owUnits or {};m.owUnits[e]=m.owUnits[e] or {}
    m.owUnits[e][q.slot]={id=id,x=c.x,y=c.y,z=c.z,profile=profile,control=q.control,born=m.owTurn or 0,left=q.turns,state=skin[2]}
    m.owCount=(m.owCount or 0)+1
    return true
end
local function fire(e,p,plan)
    local u=plan.unit
    if u then
        u.used=e.instance.owTurn or 0
        local skin=u.profile.sequence.skin
        pcall(Net.animate_bot,u.id,skin=="cloud" and "STRIKE_PALE" or (skin=="sentry" and "ATTACK_" or "IDLE_")..plan.suffix,false)
    end
    strike(e,p,plan)
    if u and live(e) then pcall(Net.animate_bot,u.id,u.state,true) end
end
function M.run(e,p,plan)
    local q,m=p.sequence,e.instance
    local home=point(e)
    local facing=Actor.direction(e) or e.direction
    local o=plan.origin
    if plan.ally then Async.await(H.heal(plan.ally,math.ceil(plan.ally.max_health*q.heal/100)))
    else
        if not plan.unit then
            if dist(o,e)>0 then
                Async.await(H.reposition(m,e,o.x,o.y,o.z,plan.direction,{special=o.special}))
                if not live(e) or dist(e,o)>0 then return end
            end
            e.direction=plan.direction;Actor.face(e,plan.direction)
        end
        if q.kind=="spawn" then
            if not spawn(e,p,plan) then return end
        elseif q.kind~="move" then
            if not Pose.begin(e,p,plan.suffix) then return end
            fire(e,p,plan)
            Pose.finish(e,plan.suffix)
        end
        if q.back and q.kind~="move" and live(e) and dist(e,home)>0 then
            Async.await(H.reposition(m,e,home.x,home.y,home.z,facing,{special=true}))
            if dist(e,home)==0 then e.direction=facing;Actor.face(e,facing) end
        end
    end
    e.owReady=e.owReady or {};e.owReady[p]=(m.owTurn or 0)+q.cooldown+1
end
local function drop(m,slots,k)
    remove(slots[k].id);slots[k]=nil;m.owCount=math.max(0,m.owCount-1)
end
function M.clear(m,e)
    if not m.owUnits then return end
    for owner,slots in pairs(m.owUnits) do
        if not e or e==owner then
            for k in pairs(slots) do drop(m,slots,k) end
            m.owUnits[owner]=nil
        end
    end
end
function M.finish(m)
    for _,e in ipairs(m.enemies) do
        local slots=m.owUnits and m.owUnits[e]
        if slots and live(e) then
            for _,key in ipairs({"A","B","C"}) do
                local u=slots[key]
                if u and u.born<m.owTurn then
                    local q=u.profile.sequence
                    if q.drift~="stay" then
                        local dest=e
                        if q.drift=="hunt" then
                            local best=math.huge
                            for _,s in ipairs(players(e))do
                                local t=point(s.player)
                                if dist(u,t)<best then best,dest=dist(u,t),t end
                            end
                        end
                        if dist(u,dest)>0 then
                            local dir,dx,dy=aim(u,dest)
                            local c=Seq.project(u,dx,dy,{0,1})
                            if valid(m,c) and Runtime.move_effect(e,u.id,c.x+.5,c.y+.5,c.z,u.state,.34) then
                                pause(340);u.x,u.y=c.x,c.y
                            end
                        end
                    end
                    if u.control=="auto" and live(e) then
                        local plan=M.plans(e,u.profile,false,u)[1]
                        if plan then fire(e,u.profile,plan) end
                    end
                    if slots[key]==u then
                        u.left=u.left-1
                        if u.left<=0 then drop(m,slots,key) end
                    end
                end
            end
        end
    end
    for e in pairs(m.owUnits or {}) do
        local found=false
        for _,a in ipairs(m.enemies) do if a==e then found=true;break end end
        if not found or not live(e) then M.clear(m,e) end
    end
end
return M
