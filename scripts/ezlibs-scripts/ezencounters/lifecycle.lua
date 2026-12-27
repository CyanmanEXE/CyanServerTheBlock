-- Native result events have a player ID, not a server token. Never use a
-- deferred callback to detach another generation of that player's fight.
local M={}
local active,serial={},0
function M.current(pid) return active[pid] end
function M.claim(pid,record)
    if active[pid] then return nil,"encounter already active" end
    serial=serial+1
    record.token,record.pid=serial,pid
    active[pid]=record
    return record
end
function M.detach(pid,token)
    local c=active[pid]
    if not c or (token and c.token~=token) then return end
    active[pid]=nil
    return c
end
function M.cancel(pid,reason,token)
    local c=M.detach(pid,token)
    if not c then return false end
    c.interrupted={cancelled=true,missing_battle_results=true,ran=false,enemies={},
        fight_id=c.token,error=reason,outcome="cancelled"}
    if reason=="exit without results" or reason=="missing results" then
        c.interrupted.cancelled=false
        c.interrupted.outcome="missing"
    elseif reason=="timeout" then
        c.interrupted.timed_out=true
        c.interrupted.outcome="timeout"
    end
    if c.finish then c.finish(c.interrupted) end
    return true
end
function M.wait(c,promise)
    if c.interrupted then return c.interrupted end
    if c.result then return c.result end
    if not (type(promise)=="table" and type(promise.and_then)=="function"
        and Async and Async.create_promise) then return await(promise) end
    local gate=Async.create_promise(function(resolve)
        local done=false
        c.finish=function(value)
            if done then return end
            done=true
            c.finish=nil
            resolve(value)
        end
    end)
    local finish=c.finish
    local function failed(reason)
        if not M.cancel(c.pid,tostring(reason),c.token) then finish(c.result) end
    end
    -- The server native promise uses dot calls. The bundled Lua async
    -- implementation also supports method-style promises.
    local ok,err=pcall(promise.and_then,finish,failed)
    if not ok then ok,err=pcall(promise.and_then,promise,finish,failed) end
    if not ok then failed(err) end
    return await(gate)
end
return M
