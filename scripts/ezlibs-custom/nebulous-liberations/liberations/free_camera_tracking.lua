-- Live survey roster, scoped to one camera. MenuAPI owns input and rendering;
-- the parent camera retains its exclusive camera lease and single tick.
local Numbered=require("scripts/ezlibs-custom/nebulous-liberations/liberations/numbered_properties")
local T={}
T.__index=T
local REFRESH=.30
local FOLLOW_SLIDE=.06
local POSITION_EPSILON_SQUARED=0.000001
local WARP_DISTANCE_SQUARED=4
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
    local rows,targets,signature={}, {}, {}
    local added={}
    local function add(target,label)
        if added[target.actor_id] or not position(m,pid,target) then return end
        added[target.actor_id]=true
        local id=target.id
        label=tostring(label):gsub("[%c]"," ")
        targets[id]=target
        rows[#rows+1]={id=id,text=label}
        signature[#signature+1]=id..":"..#label..":"..label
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
            table.insert(signature,1,own.id..":"..#label..":"..label)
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
    return rows,targets,table.concat(signature,"|")
end
function T.new(mission,pid,camera,scope,overlay)
    local self=setmetatable({mission=mission,pid=pid,camera=camera,scope=scope,overlay=overlay,elapsed=0},T)
    local _,targets=roster(mission,pid)
    overlay:set_can_track(next(targets)~=nil)
    return self
end
function T:_current()
    return not self.closed and self.camera.is_active and self.camera.input_session==self.scope
        and self.scope:is_alive() and not self.scope.closing
end
-- Follow by coordinates under the same camera lease used by manual pan.
-- Do not request native actor tracking here: ONB clients can retain the
-- selected external actor even after an unlock and override manual moves.
-- A short, non-overlapping slide interpolates movement between samples.
function T:_follow(snap)
    if not self:_current() then return end
    local p=position(self.mission,self.pid,self.target)
    if not p then
        self.target=nil
        self.snap_pending=nil
        -- The only possible outstanding movement is a bounded slide to
        -- the actor's last valid position. It finishes without following.
        return
    end
    self.last_position={x=p.x,y=p.y,z=p.z}
    if snap then self.snap_pending=true end
    local last=self.camera:getPendingPosition() or self.camera:getPosition()
    local dx,dy=p.x-last.x,p.y-last.y
    local distance=dx*dx+dy*dy
    if p.z~=last.z or distance>WARP_DISTANCE_SQUARED then
        self.snap_pending=true
    end
    -- Never stack slides or resubmit an outdated target. If a selection
    -- changes mid-slide, its newest position is snapped on the next
    -- available frame (the old segment lasts at most FOLLOW_SLIDE).
    if self.camera:hasPendingMove() then return end
    if self.snap_pending then
        local ok,err=self.camera:moveTo(p.x,p.y,p.z,0)
        assert(ok,err or "survey target preview unavailable")
        self.snap_pending=nil
    elseif distance>POSITION_EPSILON_SQUARED then
        local ok,err=self.camera:slideTo(p.x,p.y,p.z,FOLLOW_SLIDE)
        assert(ok,err or "survey target preview unavailable")
    end
end
function T:_choose(row)
    if not row then return end
    local target=self.targets[row.id]
    if not target then return end
    local previous=self.target
    self.target=target
    -- The nickname and Cancel refer to the same actor. Do not retransmit
    -- a recenter command if scrolling directly between those two rows.
    if previous and previous.viewer and target.viewer then
        self:_follow(false)
    else
        self:_follow(true)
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
    self.last_position=nil
    self.snap_pending=nil
    self.target=nil;self.targets=nil
    self.overlay:set_tracking(false)
    return true
end
function T:_return(st)
    if self.menu~=st then return end
    self.menu=nil
    local p=position(self.mission,self.pid,self.target) or self.last_position
        or self.camera:getPendingPosition() or self.camera:getPosition()
    self.return_position={x=p.x,y=p.y,z=p.z}
    self.target=nil;self.targets=nil
    self.snap_pending=nil
    self.return_pending=true
    -- MenuAPI normally restores parent focus before invoking on_close.
    -- If closure is deferred, update() completes the handoff on resume.
    self:_resume_manual()
end
function T:open()
    if not self:_current() or not self.scope:is_current() or self.menu or self.return_pending then return end
    local Menu=require("scripts/net-games/menuAPI/main")
    self.Menu=Menu
    local rows,targets,signature=roster(self.mission,self.pid)
    local available=next(targets)~=nil
    self.overlay:set_can_track(available)
    self.elapsed=0
    if not available then return end
    self.targets,self.signature=targets,signature
    self.last_position=nil
    self.snap_pending=nil
    local st=Menu.open(self.pid,{parent_session=self.scope,type="option_menu",
        title="Track target",rows=rows,visible_rows=4,close_on_select=false,
        auto_cancel=false,vertical_navigation_priority=true,
        layout={anchor="bottom_right",fixed_width=116,balance_cursor_padding=true},
        on_move=function(_,row) self:_choose(row) end,
        on_select=function(row,_,menu)
            if self.menu==menu and row.id=="cancel" then
                self:_choose(row)
                Menu.close(self.pid,{reason="cancel"})
            end
            return true
        end,
        on_close=function(_,menu) self:_return(menu) end,
    })
    if not st then self.targets=nil;return end
    self.menu=st
    self.overlay:set_tracking(true)
    self:_choose(st.rows[st.cursor])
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
        if not st.control_session:is_alive() then self:_return(st);return end
        if not st.control_session:is_current() or self.Menu.get_state(self.pid)~=st then return end
    elseif not self.scope:is_current() then return end
    self.elapsed=self.elapsed+dt
    if self.elapsed>=REFRESH then
        self.elapsed=self.elapsed%REFRESH
        local rows,targets,signature=roster(self.mission,self.pid)
        local available=next(targets)~=nil
        self.overlay:set_can_track(available)
        if not st then return end
        if not available then
            -- Do not leave a useless Cancel-only menu or follow a departed actor.
            self.Menu.close(self.pid,{reason="no_targets"})
            return
        end
        local old=st.rows[st.cursor] and st.rows[st.cursor].id
        local old_target=self.target
        self.targets=targets
        if self.signature~=signature then
            self.signature=signature
            self.Menu.set_rows(self.pid,rows,true)
        end
        -- Even identical visible names/IDs can refer to newly spawned actors.
        local row=st.rows[st.cursor]
        if row then
            local target=targets[row.id]
            if target and (old~=row.id or not old_target or target.id~=old_target.id or
                target.actor_id~=old_target.actor_id or target.viewer~=old_target.viewer or
                target.session~=old_target.session or target.enemy~=old_target.enemy) then
                self:_choose(row)
            else
                self.target=target
            end
        end
    end
    if st then self:_follow(false) end
end
function T:close()
    -- Parent teardown already closes the exact MenuAPI child before this
    -- callback; do not close a possibly newer unrelated menu or restore view.
    self.closed=true
    self.last_position=nil
    self.return_pending=nil
    self.return_position=nil
    self.snap_pending=nil
    self.menu=nil;self.target=nil;self.targets=nil
end
return T
