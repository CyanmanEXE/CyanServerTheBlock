-- Pure shared validation for lobby setup and native-versus health logic.
-- No engine, UI, memory or activity imports.
local H={MIN=1,MAX=9999}
function H.valid_hp(value)
    local n=tonumber(value)
    if n and n==n and n>=H.MIN and n<=H.MAX and n==math.floor(n) then return n end
end
return H
