-- Stores the most recent battle_results payload per player so later lifecycle
-- events (such as battle_exit) can inspect or consume it.
local ezbattle_results = {}
local results_by_player = {}

local tickets,serial={},0
function ezbattle_results.begin(ids,path,mode,id)
    serial=serial+1
    local t={players=ids,package=path,mode=mode or (path and "custom" or "pvp"),
        fight_id=id or ("native-"..serial),results={},closed={}}
    for _,pid in ipairs(ids) do
        if tickets[pid] then tickets[pid].closed[pid]="replaced" end
        tickets[pid]=t
        results_by_player[pid]=nil
    end
    return t
end
function ezbattle_results.rollback(t)
    for _,pid in ipairs(t.players) do
        if tickets[pid]==t then ezbattle_results.clear(pid) end
    end
end
function ezbattle_results.ticket(pid) return tickets[pid] end

function ezbattle_results.store(player_id, event)
    if player_id == nil or type(event) ~= "table" then
        return nil
    end

    -- Keep the original event payload intact; consumers may need fields that
    -- are not part of the normalized stats table used by existing plugins.
    local t=tickets[player_id]
    if t then
        if t.results[player_id] then return t.results[player_id] end
        t.results[player_id]=event
    end
    results_by_player[player_id] = event
    return event
end

function ezbattle_results.peek(player_id)
    return results_by_player[player_id]
end

function ezbattle_results.consume(player_id)
    local event = results_by_player[player_id]
    if tickets[player_id] then tickets[player_id].closed[player_id]="exit" end
    tickets[player_id]=nil
    results_by_player[player_id] = nil
    return event
end

function ezbattle_results.clear(player_id,reason)
    if tickets[player_id] then tickets[player_id].closed[player_id]=reason or "cancelled" end
    tickets[player_id]=nil
    results_by_player[player_id] = nil
end

return ezbattle_results
