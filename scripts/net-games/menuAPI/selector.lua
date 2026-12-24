-- Panel-free navigation over a caller-owned, polling PlayerControl session.
-- No engine listeners, camera changes, session creation or native locks.
local Input = require("scripts/net-games/menuAPI/input")
local Selector = {}
Selector.__index = Selector
local slots = setmetatable({}, {__mode="k"})
local axes = {
    horizontal={Left=-1,Right=1,UpLeft=-1,DownLeft=-1,UpRight=1,DownRight=1},
    vertical={Up=-1,Down=1,UpLeft=-1,UpRight=-1,DownLeft=1,DownRight=1},
    cardinal={Left="Left",Right="Right",Up="Up",Down="Down"},
    grid={Left="Left",Right="Right",Up="Up",Down="Down",
        UpLeft="UpLeft",UpRight="UpRight",DownLeft="DownLeft",DownRight="DownRight"},
}

-- Keep a single pair of focus hooks for the entire session, even across
-- hundreds of phase changes. Only the latest handle can sample input.
local function bind(session)
    if slots[session] then return slots[session] end
    local slot={}
    slots[session]=slot
    session:on_suspend(function()
        if slot.active then slot.active.paused=true end
    end)
    session:on_resume(function()
        local current=slot.active
        if current and current.paused then current.paused=not Input.guard(current,current.config) end
    end)
    return slot
end

function Selector:is_alive()
    return self.slot.active==self and self.control_session:is_alive()
end

function Selector:is_current()
    return self:is_alive() and self.control_session:is_current()
end

function Selector:close()
    if self.slot.active~=self then return false end
    self.slot.active=nil
    if self.control_session:is_current() then
        self.control_session:guard_input(0,Input.actions)
    end
    return true
end

function Selector.open(session,spec)
    spec=spec or {}
    local axis=spec.axis or "horizontal"
    local map=spec.directions or axes[axis]
    if type(map)~="table" then return nil,"unknown selector axis" end
    if not session or not session:is_current() or not session:poll({}) then
        return nil,"a focused polling session is required"
    end
    local config=spec.input or {}
    local st=setmetatable({
        control_session=session, slot=bind(session), phase=spec.phase,
        config={input_settle_seconds=config.input_settle_seconds or .20,
            allow_released_tap=config.allow_released_tap~=false,
            release_ticks_to_arm=config.release_ticks_to_arm or 2},
        directions={}, allowed={}, repeat_enabled=spec.repeat_enabled==true,
        cancel_first=spec.cancel_first==true,
    },Selector)
    for name,value in pairs(map) do
        st.allowed[name]=true
        st.directions[name]=value
    end
    local ok,err=Input.guard(st,st.config)
    if not ok then return nil,err end
    st.slot.active=st
    return st
end

function Selector:poll(dt)
    if not self:is_alive() then return end
    local ctrl,owner=self.control_session:input()
    if not ctrl then self.paused=true;return end
    if self.paused then
        self.paused=not Input.guard(self,self.config)
        if self.paused then return end
    end
    local cancel,confirm,direction,pressed,repeated=Input.step(self,ctrl,owner,self.config,dt)
    if cancel and self.cancel_first then return "cancel" end
    if (pressed or (self.repeat_enabled and repeated)) and self.allowed[direction] then
        Input.navigation_guard(self,ctrl,owner,self.allowed)
        return "navigate",self.directions[direction],direction
    end
    if cancel then return "cancel" end
    if confirm then return "confirm" end
end

return Selector
