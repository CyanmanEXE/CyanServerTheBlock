local handlers={}
Net={on=function(_,event,fn) handlers[event]=(handlers[event] or 0)+1 end}
local A=require("scripts/activityAPI/authority")
assert(A==require("scripts/activityAPI/init"))
assert(A.party==require("scripts/activityAPI/party"))
assert(A.lobby==require("scripts/activityAPI/lobby"))
assert(A.map==require("scripts/activityAPI/map"))
assert(next(handlers)==nil, "imports must not register handlers")
A.install(); local n=0; for _,v in pairs(handlers) do n=n+v end
assert(n>0); A.install(); local m=0; for _,v in pairs(handlers) do m=m+v end
assert(n==m, "install must be idempotent")
print("PASS: canonical service identities and idempotent lifecycle installation")
