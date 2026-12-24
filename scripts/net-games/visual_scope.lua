-- One lifetime per screen, preview or world effect. No engine listeners.
local Scope={}
Scope.__index=Scope

function Scope.new(current)
    return setmetatable({current=current,cleanups={},jobs={}},Scope)
end

-- Bind to an existing PlayerInterface session. Never close the owner here.
function Scope.for_session(session)
    assert(session:is_alive(),"expected a live session")
    local scope=Scope.new(function() return session:is_current() end)
    session:on_close(function() scope:dispose(session.close_reason) end)
    return scope
end

function Scope:is_current()
    return not self.closed and (not self.current or self.current())
end

function Scope:defer(fn)
    assert(type(fn)=="function","expected cleanup function")
    if self.closed then return false end
    self.cleanups[#self.cleanups+1]=fn
    return true
end

-- Use only with a handle owned by this scope. Capture the method now.
function Scope:own(handle,method)
    local release=handle[method or "close"]
    assert(type(release)=="function","expected a releasable visual handle")
    if not self:defer(function() release(handle) end) then return nil end
    return handle
end

-- A one-shot completion. Reusing a key supersedes the previous job.
-- Consume even a suspended delivery: a late duplicate must never replay it.
function Scope:guard(fn,key)
    assert(type(fn)=="function","expected callback")
    if self.closed then return function() return false end end
    local token={}
    if key~=nil then self.jobs[key]=token end
    local done=false
    return function(...)
        if done or self.closed or (key~=nil and self.jobs[key]~=token) then return false end
        done=true
        if key~=nil then self.jobs[key]=nil end
        if not self:is_current() then return false end
        fn(...)
        return true
    end
end

function Scope:dispose(reason)
    if self.closed then return false end
    self.closed=true
    self.jobs={}
    self.current=nil
    for i=#self.cleanups,1,-1 do
        local fn=self.cleanups[i]
        self.cleanups[i]=nil
        local ok,err=pcall(fn,reason)
        if not ok then print("[VisualScope] cleanup failed: "..tostring(err)) end
    end
    return true
end
return Scope
