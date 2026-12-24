-- Offline selector contract using production MenuAPI input and a fake session.
local Selector=require("scripts/net-games/menuAPI/selector")
local function make_session()
    local s={focused=true,alive=true,guards=0,subscribers=0}
    function s:is_alive() return self.alive end
    function s:is_current() return self.alive and self.focused end
    function s:on_suspend(fn) self.suspend=fn;self.subscribers=self.subscribers+1 end
    function s:on_resume(fn) self.resume=fn;self.subscribers=self.subscribers+1 end
    function s:poll() if not self.callbacks then return {events={}} end end
    function s:guard_input() self.guards=self.guards+1;return self:is_current() end
    function s:input() if self:is_current() then return self,"owner" end end
    function s:get_active_direction() return self.dir end
    function s:is_action_pressed(a) return a==self.button or (a==self.dir and not self.held) end
    function s:is_action_repeated(a) return self.held and a==self.dir end
    function s:is_action_down() return false end
    function s:require_release(actions,owner) assert(owner=="owner") end
    return s
end
local s=make_session()
local other=make_session()
local function start(session,spec)
    session.dir,session.button,session.held=nil,nil,false
    local h=assert(Selector.open(session,spec))
    h:poll(.25);h:poll(.1);h:poll(.1)
    return h
end
local a=start(s,{axis="grid",repeat_enabled=true,cancel_first=true})
local b=start(other,{axis="horizontal"})
s.dir,s.held="DownLeft",true
local action,value,raw=a:poll(.1)
assert(action=="navigate" and value=="DownLeft" and raw=="DownLeft")
other.dir,other.held="DownLeft",true
assert(not b:poll(.1))
other.held=false
assert(select(2,b:poll(.1))==-1)
s.dir,s.held=nil,false
a:poll(.1);a:poll(.1)
s.dir,s.button="Up","Cancel"
assert(a:poll(.1)=="cancel")
local stale=a
for i=1,100 do a=start(s,{axis="cardinal"}) end
assert(s.subscribers==2 and not stale:is_alive() and not stale:close())
s.dir="UpLeft";assert(not a:poll(.1))
s.dir="Right";assert(select(2,a:poll(.1))=="Right")
s.focused=false;s.suspend()
assert(not a:poll(.1) and a:is_alive() and not a:is_current())
assert(not Selector.open(s,{}))
local guards=s.guards
s.focused=true;s.resume()
assert(s.guards==guards+1 and not a:poll(.01))
s.alive=false
assert(not a:poll(.5) and not a:is_alive() and b:is_current())
local callbacks=make_session();callbacks.callbacks=true
assert(not Selector.open(callbacks,{}) and callbacks.subscribers==0)
assert(b:close() and other:is_current())
print("PASS: selectors, axis mapping, repeat, cancellation, session isolation, stale handles, single focus binding")
