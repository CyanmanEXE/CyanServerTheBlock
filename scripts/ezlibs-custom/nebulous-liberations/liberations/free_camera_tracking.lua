-- Live survey roster, scoped to one camera. MenuAPI owns input and rendering;
-- the parent camera retains its exclusive camera lease and single tick.
local Numbered=require("scripts/ezlibs-custom/nebulous-liberations/liberations/numbered_properties")
local T={}
T.__index=T
local REFRESH=.30
local Players=require("scripts/player-interface/main")
local function valid_position(p)
    return type(p)=="table" and type(p.x)=="number" and type(p.y)=="number" and type(p.z)=="number"
end
local function safe(fn,...)
    if type(fn)~="function" then return nil end
    local ok,v=pcall(fn,...)
    if ok then return v end
end
local function player_live(m,id)
    return safe(Net.is_player,id)==true and safe(Net.get_player_area,id)==m.area_id
end
-- Boss actors identify their own player even if the mission later supports
-- more than one commander. Liberators are represented by player_sessions.
local function viewer_boss(m,pid)
    for _,e in ipairs(m.enemies or {}) do
        if e.is_boss and e.player_id==pid then return e end
    end
end
local function owned_minion(m,boss,e)
    local hole=e.source_dark_hole
    if not hole then
        for _,candidate in ipairs(m.dark_holes or {}) do
            if candidate.enemy==e then hole=candidate;break end
        end
    end
    if not hole then return false end
    local ids=Numbered.boss_ids(hole.custom_properties)
    local defs=m.boss_definitions or {}
    for _,def in ipairs(defs) do
        if def.enemy==boss or boss.boss_definition==def then
            -- Same legacy single-boss convention as commander_rules.
            if #ids==0 then return #defs==1 end
            for _,id in ipairs(ids) do
                if tostring(def.group_id)==id or tostring(def.object_id)==id then return true end
            end
        end
    end
    return false
end
local function eligible(m,pid,target)
    local boss=viewer_boss(m,pid)
    if not boss and not (m.player_sessions or {})[pid] then return false end
    if target.viewer then return target.actor_id==pid and player_live(m,pid) end
    if target.actor_id==pid then return false end
    if target.session then
        return not viewer_boss(m,target.actor_id)
            and (m.player_sessions or {})[target.actor_id]==target.session and target.session:is_active()
            and player_live(m,target.actor_id)
    end
    if not boss then return false end
    local e=target.enemy
    if not e or (tonumber(e.health) or 0)<=0 or not e.id then return false end
    local present=false
    for _,candidate in ipairs(m.enemies or {}) do
        if candidate==e then present=true;break end
    end
    if not present or not (e.is_boss or owned_minion(m,boss,e)) then return false end
    if e.player_id then return player_live(m,e.player_id) end
    return safe(Net.is_bot,e.id)==true
end
local function position(m,pid,target)
    if not target or not eligible(m,pid,target) then return nil end
    if target.viewer then
        local p=safe(Net.get_player_position,pid)
        return valid_position(p) and p or nil
    end
    if target.session or target.enemy.player_id then
        local p=safe(Net.get_player_position,target.actor_id)
        if valid_position(p) then return p end
    else
        local p=safe(Net.get_bot_position,target.actor_id)
        if valid_position(p) then return p end
    end
    -- Mission positions are the existing fallback for an unavailable actor
    -- position query; enemy coordinates represent the containing tile.
    local e=target.enemy
    if e and valid_position(e) then return {x=e.x+.5,y=e.y+.5,z=e.z} end
    local p=target.session and target.session.player
    if valid_position(p) then return {x=p.x,y=p.y,z=p.z} end
end
local function name(id)
    local value=safe(Net.get_player_name,id)
    return tostring(value or "Player"):gsub("[%c]"," ")
end
local function roster(m,pid)
    local rows,targets={}, {}
    local added={}
    local function add(target,label)
        if added[target.actor_id] or not position(m,pid,target) then return end
        added[target.actor_id]=true
        local id=target.id
        label=tostring(label):gsub("[%c]"," ")
        targets[id]=target
        rows[#rows+1]={id=id,text=label}
    end
    for _,p in ipairs(m.players or {}) do
        local s=m.player_sessions and m.player_sessions[p.id]
        if s then add({id="player:"..p.id,actor_id=p.id,session=s},name(p.id)) end
    end
    -- Include active sessions not yet in the ordered roster, deterministically.
    local ids={}
    for id in pairs(m.player_sessions or {}) do ids[#ids+1]=id end
    table.sort(ids)
    for _,id in ipairs(ids) do
        if not added[id] then add({id="player:"..id,actor_id=id,session=m.player_sessions[id]},name(id)) end
    end
    if viewer_boss(m,pid) then
        for _,e in ipairs(m.enemies or {}) do
            if e.id then
                local id=e.player_id or e.id
                local label=e.player_id and name(id) or (e.display_name or e.battle_name or e.template_name or "Enemy")
                add({id="enemy:"..id,actor_id=id,enemy=e},(e.is_boss and "Boss: " or "")..label)
            end
        end
    end
    -- A self target is a useful recenter shortcut when a tracking roster
    -- exists. Preserve the previous no-other-targets rule for solo surveys.
    if #rows>0 then
        local own={id="player:"..pid,actor_id=pid,viewer=true}
        if position(m,pid,own) then
            local label=name(pid)
            targets[own.id]=own
            targets.cancel=own -- hover Cancel previews the viewer, too
            table.insert(rows,1,{id=own.id,text=label})
        end
    end
    -- Distinguish locally tested identical nicknames and identical viruses.
    local totals,seen={},{}
    for _,row in ipairs(rows) do totals[row.text]=(totals[row.text] or 0)+1 end
    for _,row in ipairs(rows) do
        local label=row.text
        if totals[label]>1 then
            seen[label]=(seen[label] or 0)+1
            row.text=label.." "..seen[label]
        end
    end
    rows[#rows+1]={id="cancel",text="Cancel"}
    return rows,targets
end
function T.new(mission,pid,camera,scope,overlay)
    local self=setmetatable({mission=mission,pid=pid,camera=camera,scope=scope,overlay=overlay,elapsed=0},T)
    local _,targets=roster(mission,pid)
    overlay:set_can_track(next(targets)~=nil)
    return self
end
function T:_current()
    return not self.closed and self.camera:ownsView(self.scope)
end
local function same_target(a,b)
    return a.actor_id==b.actor_id and a.session==b.session and a.enemy==b.enemy and a.viewer==b.viewer
end
function T:_follow(snap)
    if self.preview and self.target and self:_current() then
        self.preview:update(position(self.mission,self.pid,self.target),snap)
    end
end
-- The child menu owns input until it closes. Restore only after the
-- original survey has regained focus, never on top of another owner.
function T:_resume_manual()
    if not self.return_pending or not self:_current() or not self.scope:is_current() then return end
    if not player_live(self.mission,self.pid) then return false,"viewer left the mission" end
    -- Use the frozen position captured when the menu closed, even if
    -- focus restoration is deferred and the actor moves in the meantime.
    local ok,err=self.camera:resumeManualAt(self.return_position)
    if not ok then return false,err end
    self.return_pending=nil
    self.return_position=nil
    self.target=nil
    self.overlay:set_tracking(false)
    return true
end
function T:_return(st)
    if self.menu~=st then return end
    self.menu=nil
    if self.closed or not self.preview then return end
    self.return_position=self.preview:freeze(position(self.mission,self.pid,self.target))
    self.preview=nil
    self.target=nil
    self.return_pending=true
    -- MenuAPI normally restores parent focus before invoking on_close.
    -- If closure is deferred, update() completes the handoff on resume.
    self:_resume_manual()
end
function T:open()
    if not self:_current() or not self.scope:is_current() or self.menu or self.return_pending then return end
    local Menu=require("scripts/net-games/menuAPI/main")
    self.elapsed=0
    self.preview=Players.CameraPreview.new(self.camera,self.scope)
    local anchor=require("scripts/ezlibs-custom/nebulous-liberations/liberations/menu_anchor")
    local st=Menu.open_targets(self.pid,{
        parent_session=self.scope,title="Track target",visible_rows=4,refresh_interval=REFRESH,
        layout={anchor=anchor(self.pid,self.mission.commander_id==self.pid and self.mission.boss or nil),fixed_width=116,balance_cursor_padding=true},
        is_valid=function() return self:_current() and player_live(self.mission,self.pid) end,
        candidates=function()
            local rows,targets=roster(self.mission,self.pid)
            self.overlay:set_can_track(next(targets)~=nil)
            return rows,targets
        end,
        same_target=same_target,
        on_preview=function(target)
            self.target=target
            self:_follow(true)
        end,
        on_close=function(_,menu) self:_return(menu) end,
    })
    if not st then self.preview=nil;self.target=nil;return end
    self.menu=st
    self.overlay:set_tracking(true)
end
function T:update(dt)
    if not self:_current() then return end
    if self.return_pending then
        if self.scope:is_current() then
            local ok,err=self:_resume_manual()
            -- The immediate close callback may encounter a one-frame
            -- failure. If its retry also fails, let the existing survey
            -- error handler restore HUD/capture rather than get stuck.
            assert(ok,err or "manual camera handoff failed")
        end
        return
    end
    local st=self.menu
    if st then
        if not st.view:is_alive() then self:_return(st)
        elseif st.view:is_current() then self:_follow(false) end
        return
    end
    if not self.scope:is_current() then return end
    self.elapsed=self.elapsed+dt
    if self.elapsed>=REFRESH then
        self.elapsed=self.elapsed%REFRESH
        local _,targets=roster(self.mission,self.pid)
        self.overlay:set_can_track(next(targets)~=nil)
    end
end
function T:close()
    -- Parent teardown already closes the exact MenuAPI child before this
    -- callback; do not close a possibly newer unrelated menu or restore view.
    self.closed=true
    self.preview=nil
    self.return_pending=nil
    self.return_position=nil
    self.menu=nil;self.target=nil
end
return T
