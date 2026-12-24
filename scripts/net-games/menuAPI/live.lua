local Scope=require("scripts/net-games/visual_scope")
-- One view per managed MenuAPI state. No engine listeners or input ownership.
local Cells=require("scripts/net-games/menuAPI/cells")
local View = {}
View.__index = View

local function snapshot(value)
    if type(value) ~= "table" then return value end
    local copy = {}
    for k,v in pairs(value) do copy[k] = snapshot(v) end
    return copy
end

local function equal(a,b)
    if a == b then return true end
    if type(a) ~= "table" or type(b) ~= "table" then return false end
    for k,v in pairs(a) do if not equal(v,b[k]) then return false end end
    for k in pairs(b) do if a[k] == nil then return false end end
    return true
end

function View.new(menu,st,spec)
    local view = setmetatable({
        menu=menu, state=st, elapsed=0,
        interval=math.max(0,tonumber(spec.refresh_interval) or .2),
        build=spec.build_rows, valid=spec.is_valid, revision=spec.revision,
        default_title=spec.title or st.title,
    },View)
    view.resources=Scope.new(function() return view:is_current() end)
    if view.build then view.previous=snapshot(spec.rows) end
    return view
end

function View:is_alive()
    return not self.state._disposed and self.state.control_session:is_alive()
end

function View:is_current()
    local st=self.state
    return self:is_alive() and self.menu.get_state(st.player_id)==st
        and st.control_session:is_current()
end

function View:close(reason)
    if not self:is_current() then return false end
    return self.menu.close(self.state.player_id,{reason=reason or "closed"})
end

-- Cleanup callbacks must release only resources owned by this generation.
function View:defer(fn)
    if not self:is_alive() then return false end
    return self.resources:defer(fn)
end

function View:own(handle,method)
    if not self:is_alive() then return nil end
    return self.resources:own(handle,method)
end

function View:guard(fn,key)
    return self.resources:guard(fn,key)
end

function View:dispose()
    return self.resources:dispose(self.state.close_reason)
end

function View:invalidate()
    if not self.build or not self:is_alive() then return false end
    self.pending=true
    return true
end

function View:update(rows,title,reset)
    if not self:is_current() then return false end
    local st=self.state
    local old=Cells.focus(st)
    local pid=st.player_id
    if title~=nil then self.menu.set_title(pid,title) end
    -- Dynamic list geometry is recomputed during the coalesced draw.
    if st.scroll_limit and rows.visible_rows then
        local limit=math.max(1,math.floor(tonumber(rows.visible_rows) or st.scroll_limit))
        if limit~=st.scroll_limit then st.scroll_limit=limit; st.dirty=true end
    end
    for _,key in ipairs({"width_samples","right_width_samples","title_width_samples"}) do
        if rows[key] and not equal(st.layout[key],rows[key]) then
            st.layout[key]=snapshot(rows[key])
            st.dirty=true
        end
    end
    if reset or not equal(self.previous,rows) then
        self.previous=snapshot(rows)
        self.menu.set_rows(pid,rows,not reset)
        local new=Cells.focus(st)
        if reset or (old and (not new or new.id~=old.id)) then
            self.menu.guard_inputs(pid,st)
        end
    end
    return true
end

local function rebuild(self,reset,force)
    local st=self.state
    if self.valid and not self.valid(st) then return self:close("scope_changed") end
    if not self:is_current() then return false end
    if self.revision then
        local rev=self.revision(st)
        if not force and rev~=nil and self.last_revision==rev then return true end
        self.last_revision=rev
    end
    local rows,title=self.build(st)
    if rows==nil then return self:close("scope_changed") end
    return self:update(rows,title or rows.title or self.default_title,reset)
end

function View:refresh(reset)
    if not self:invalidate() then return false end
    self.reset=self.reset or reset
    return self:tick(0)
end

function View:tick(dt)
    if not self.build then return self:is_current() end
    if self.busy or not self:is_current() then return false end
    self.elapsed=self.elapsed+(tonumber(dt) or 0)
    if not self.pending and (self.interval==0 or self.elapsed<self.interval) then return true end
    local reset,force=self.reset,self.pending
    self.pending,self.reset,self.elapsed,self.busy=false,false,0,true
    local ok,err=pcall(rebuild,self,reset,force)
    self.busy=false
    if not ok then
        print("[MenuAPI] live refresh failed: "..tostring(err))
        self:close("error")
    end
    return self:is_current()
end

return View
