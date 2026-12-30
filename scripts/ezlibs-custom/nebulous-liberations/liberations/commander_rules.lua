local Actor = require("scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_actor")
-- Pure mission-side command eligibility, pathfinding and target previews.
local Numbered = require("scripts/ezlibs-custom/nebulous-liberations/liberations/numbered_properties")
local Helpers = require("scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_helpers")
local Selection = require("scripts/ezlibs-custom/nebulous-liberations/liberations/selection")
local Pattern = require("scripts/ezlibs-custom/nebulous-liberations/liberations/ai/patterned_attack")
local Templates = require("scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_templates")
local Direction = require("scripts/libs/direction")
local R = {}
local directions = {Direction.UP_LEFT,Direction.UP_RIGHT,Direction.DOWN_LEFT,Direction.DOWN_RIGHT}
local offsets = {{-1,0},{0,-1},{0,1},{1,0}}

local function key(x,y,z) return ("%d:%d:%d"):format(math.floor(x),math.floor(y),math.floor(z)) end
R.key=key
local function terrain(m,x,y,z)
    local ok,t=pcall(Net.get_tile,m.area_id,x,y,z)
    return ok and type(t)=="table" and (tonumber(t.gid) or 0)>0
end

function R.live(m,e)
    if not e or not e.id or (tonumber(e.health) or 0)<=0 then return false end
    for _,v in ipairs(m.enemies or {}) do
        if v==e then return Actor.live(e) end
    end
    return false
end

function R.controlled(m,e)
    if not R.live(m,e) then return false end
    local actor=m.combat and m.combat.by_entity[e]
    if actor and actor.controller_id and actor.controller_id~=m.commander_id then return false end
    if e.is_boss then return true end
    local defs=m.boss_definitions or {}
    local hole=e.source_dark_hole
    if not hole then
        for _,candidate in ipairs(m.dark_holes or {}) do
            if candidate.enemy==e then hole=candidate;break end
        end
    end
    if hole then
        local ids=Numbered.boss_ids(hole.custom_properties)
        -- Legacy single-boss maps have no explicit links.
        if #ids==0 then return #defs==1 end
        for _,id in ipairs(ids) do
            for _,def in ipairs(defs) do
                if tostring(def.group_id)==id or tostring(def.object_id)==id then return true end
            end
        end
    end
    return false
end

function R.target_live(m,s)
    return s and s.player and m.player_sessions[s.player.id]==s
        and (tonumber(s.health) or 0)>0
        and (not s.is_active or s:is_active())
end

local function vacant(m,e,x,y,z)
    if not terrain(m,x,y,z) or not Helpers.can_move_to(m,x,y,z,e) then return false end
    for _,s in pairs(m.player_sessions or {}) do
        local p=s.player
        if p and math.floor(p.x)==x and math.floor(p.y)==y and math.floor(p.z)==z then return false end
    end
    return true
end
R.vacant=vacant

function R.move_limit(e)
    local movement=e.attack_profile and e.attack_profile.movement
    if movement then
        if movement.mode=="stationary" then return 0 end
        return math.max(0,math.min(3,math.floor(tonumber(movement.tiles) or 0)))
    end
    return 2
end

-- BFS: move through legal adjacent panels; no teleport through occupied
-- tiles or liberated territory, even for a multi-tile move.
function R.moves(m,e)
    local root={x=e.x,y=e.y,z=e.z,path={}}
    local queue,seen,result={root},{[key(e.x,e.y,e.z)]=true},{}
    local at=1
    while queue[at] do
        local p=queue[at];at=at+1
        if #p.path<R.move_limit(e) then
            for _,d in ipairs(offsets) do
                local x,y,z=p.x+d[1],p.y+d[2],p.z
                local k=key(x,y,z)
                if not seen[k] and vacant(m,e,x,y,z) then
                    seen[k]=true
                    local path={}
                    for i,step in ipairs(p.path) do path[i]=step end
                    path[#path+1]={x=x,y=y,z=z,direction=Direction.diagonal_from_offset(d[1],d[2])}
                    local dest={x=x,y=y,z=z,path=path}
                    queue[#queue+1]=dest;result[#result+1]=dest
                end
            end
        end
    end
    return result
end

-- D-pad directions are screen-space, while ONB tiles are isometric.
-- A diagonal screen press corresponds to one grid-axis step; a cardinal
-- screen press can select a diagonal grid destination. Search only actual
-- BFS destinations, so no cursor can land on the current/blocked tile.
local screen_directions={Up={0,-1},Down={0,1},Left={-1,0},Right={1,0},
    UpLeft={-1,-1},UpRight={1,-1},DownLeft={-1,1},DownRight={1,1}}
function R.find_move(moves,position)
    if not position then return nil end
    for _,move in ipairs(moves) do
        if move.x==position.x and move.y==position.y and move.z==position.z then return move end
    end
end
function R.navigate(moves,current,direction)
    local d=screen_directions[direction]
    if not current or not d then return nil end
    local best,best_aligned,best_dist,best_lateral
    for _,move in ipairs(moves) do
        local dx,dy=move.x-current.x,move.y-current.y
        local sx,sy=dx-dy,dx+dy
        local forward=sx*d[1]+sy*d[2]
        local lateral=math.abs(sx*d[2]-sy*d[1])
        if forward>0 and lateral<=forward then
            local aligned=lateral==0 and 0 or 1
            local dist=sx*sx+sy*sy
            if not best or aligned<best_aligned
                or (aligned==best_aligned and (dist<best_dist or (dist==best_dist and lateral<best_lateral))) then
                best,best_aligned,best_dist,best_lateral=move,aligned,dist,lateral
            end
        end
    end
    return best
end

local function selection_for(m,shape,ox,oy,pos,dir)
    local s=Selection:new(m)
    s:set_filter(function(x,y,z) return terrain(m,x,y,z) end)
    s:set_shape(shape,ox,oy);s:move(pos,dir)
    return s
end

-- Return union of all actual impact stages (not just the telegraph frame).
-- Hits use the same Selection:is_within rule as the live attack runners.
function R.preview(m,e,plan)
    local kind=Templates.command_attack_kind(e)
    local sels={}
    local profile=(e.attacks and e.attacks[plan.attack_index or 1]) or e.attack_profile
    if profile and plan.direction and not require("scripts/combatAPI/positioning").direction_allowed(profile,plan.direction,Direction) then return {},{} end
    if profile and profile.sequence then
        for _,a in ipairs(require("scripts/ezlibs-custom/nebulous-liberations/liberations/ai/sequence").plans(e,profile,true)) do
            if a.session==plan.session and a.direction==plan.direction then return a.cells,a.hits end
        end
        return {},{}
    end
    if kind=="patterned_attack" and profile and profile.aim_target then
        if not plan.session or not R.target_live(m,plan.session) then return {},{} end
        local c=Pattern.target_plan(e,profile,plan.session)
        if not c then return {},{} end
        c.z=e.z
        for _,stage in ipairs(Pattern.expanded_stages(profile)) do
            local shape,ox,oy=Pattern.make_shape(stage)
            sels[#sels+1]=selection_for(m,shape,ox,oy-(c.anchor and 1 or 0),c.anchor or c,c.direction)
        end
    elseif plan.session then
        if not R.target_live(m,plan.session) then return {},{} end
        sels[1]=selection_for(m,{{1}},0,-1,plan.session.player,nil)
    elseif kind=="patterned_attack" then
        for _,stage in ipairs(Pattern.expanded_stages((e.attacks and e.attacks[plan.attack_index or 1]) or e.attack_profile or {})) do
            local shape,ox,oy=Pattern.make_shape(stage)
            sels[#sels+1]=selection_for(m,shape,ox,oy,e,plan.direction)
        end
    else
        local s=e.selection and e.selection.selection
        if s then sels[1]=selection_for(m,s.shape,s.shape_offset_x,s.shape_offset_y,e,plan.direction) end
    end
    local cells,hits,marked={}, {}, {}
    for _,s in ipairs(sels) do
        for _,p in ipairs(s:cells()) do
            local k=key(p.x,p.y,p.z)
            if not marked[k] then marked[k]=true;cells[#cells+1]=p end
        end
    end
    for _,session in pairs(m.player_sessions or {}) do
        if R.target_live(m,session) and (not m.combat or m.combat:allows(e,session,"Opponent")) then
            local p=session.player
            for _,s in ipairs(sels) do
                if s:is_within(p.x,p.y,p.z) then
                    hits[#hits+1]=session;break
                end
            end
        end
    end
    if profile and profile.detection and kind=="patterned_attack" then
        local position=require("scripts/combatAPI/positioning")
        for _,s in ipairs(hits) do
            if (not plan.session or plan.session==s) and position.in_range(e,profile,s.player) then return cells,hits end
        end
        return cells,{}
    end
    return cells,hits
end

function R.attacks(m,e)
    local kind=Templates.command_attack_kind(e)
    if not kind then return {} end
    local result={}
    local can_target=Templates.ai[kind.."_can_target"]
    if can_target then
        for _,s in pairs(m.player_sessions or {}) do
            if R.target_live(m,s) and can_target(e,s) then
                result[#result+1]={session=s}
            end
        end
        table.sort(result,function(a,b) return tostring(a.session.player.id)<tostring(b.session.player.id) end)
    else
        for index=1,(e.attacks and #e.attacks or 1) do
            local profile=e.attacks and e.attacks[index] or e.attack_profile
            if profile and profile.sequence then
                for _,a in ipairs(require("scripts/ezlibs-custom/nebulous-liberations/liberations/ai/sequence").plans(e,profile,true)) do
                    a.attack_index=index
                    result[#result+1]=a
                end
            elseif kind=="patterned_attack" and profile and profile.aim_target then
                for _,s in pairs(m.player_sessions or {}) do
                    local plan={session=s,attack_index=index}
                    local _,hits=R.preview(m,e,plan)
                    if #hits>0 then result[#result+1]=plan end
                end
            else
            for _,dir in ipairs(directions) do
                local plan={direction=dir,attack_index=e.attacks and index or nil}
                local _,hits=R.preview(m,e,plan)
                if #hits>0 then result[#result+1]=plan end
            end
            end
        end
    end
    return result
end

function R.valid_attack(m,e,plan)
    if not R.controlled(m,e) then return false end
    for _,candidate in ipairs(R.attacks(m,e)) do
        if candidate.attack_index==plan.attack_index and candidate.session==plan.session and candidate.direction==plan.direction then return true end
    end
    return false
end

return R
