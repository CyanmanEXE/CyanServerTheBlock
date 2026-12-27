-- All modes share the evidence. Only the activity decides what it advances.
local R={}
function R.outcome(s)
    if type(s)~="table" then return "missing" end
    if s.launch_failed then return "launch_failed" end
    if s.timeout or s.timed_out then return "timeout" end
    if s.cancelled then return "cancelled" end
    if s.missing_battle_results then return "missing" end
    local r=tonumber(s.reason)
    if r==4 then return "panic" end
    if r==3 or s.ran or s.fled or s.escape then return "escape" end
    if r==1 then return "win" end
    if r==2 then return "loss" end
    if r==0 then return "draw" end
    if s.reason==nil and s.won==true then return "win" end
    return "unknown"
end
function R.won(s) return R.outcome(s)=="win" end
function R.normalize(s,id)
    local out={}
    if type(s)=="table" then for k,v in pairs(s) do out[k]=v end end
    local kind=R.outcome(s)
    out.raw_results=s
    out.fight_id=id or out.fight_id
    out.outcome=kind
    out.won=kind=="win"
    out.lost=kind=="loss"
    out.escaped=kind=="escape" or kind=="panic"
    out.health=tonumber(out.health or out.player_hp or out.hp)
    if kind=="missing" then out.missing_battle_results=true end
    return out
end
function R.failure(err)
    return {cancelled=true,launch_failed=true,missing_battle_results=true,
        error=tostring(err or "launch rejected"),ran=false,enemies={},outcome="launch_failed"}
end
return R
