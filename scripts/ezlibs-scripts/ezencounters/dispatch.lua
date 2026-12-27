-- Native activities retain their own timers, cleanup, and reward scopes.
-- Record identity before dispatch, including synchronous engine callbacks.
local Lobby=require("scripts/activityAPI/lobby")
local Cache=require("scripts/ezlibs-scripts/ezbattle_results")
local D={}
local function launch(ids,path,data,opts)
    opts=opts or {}
    local ticket
    local options={session=opts.session,native=opts.native,prepare=function()
        if opts.prepare then
            local ok,why=opts.prepare()
            if ok==false then return false,why end
        end
        ticket=Cache.begin(ids,path,opts.mode or (opts.session and opts.session.activity),opts.fight_id)
        return true
    end}
    local ok,result,blocked
    if #ids==2 then
        ok,result,blocked=Lobby.initiate_pvp(ids[1],ids[2],options)
    else
        ok,result,blocked=Lobby.initiate_encounter(ids[1],path,data,options)
    end
    if not ok and ticket then Cache.rollback(ticket) end
    return ok,result,blocked,ticket
end
function D.initiate_encounter(pid,path,data,opts)
    if not pid or type(path)~="string" or not path:match("%S") then return false,"Invalid encounter path or player" end
    return launch({pid},path,data,opts)
end
function D.initiate_pvp(a,b,opts)
    if not a or not b or a==b then return false,"Two distinct players required" end
    return launch({a,b},nil,nil,opts)
end

-- Only public requests use this drain. Existing activities already own their
-- exit or timeout policy. Never issue a second engine launch to recover.
function D.drain(ticket,limit)
    if not (ticket and Async and Async.sleep and Net.is_player_battling) then return end
    local elapsed=0
    local idle={}
    while true do
        local pending=false
        for _,pid in ipairs(ticket.players) do
            if not ticket.closed[pid] and Cache.ticket(pid)==ticket then
                local ok,busy=pcall(Net.is_player_battling,pid)
                if ok and not busy then idle[pid]=(idle[pid] or 0)+1 else idle[pid]=0 end
                if idle[pid]>=10 and (ticket.results[pid] or elapsed>=5) then
                    Cache.clear(pid,"idle")
                elseif elapsed>=limit then
                    Cache.clear(pid,"timeout")
                else pending=true end
            end
        end
        if not pending then return end
        await(Async.sleep(0.1))
        elapsed=elapsed+0.1
    end
end
return D
