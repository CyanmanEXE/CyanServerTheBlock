-- Shared series rules for host settings, bracket state and battle execution.
local M={}

function M.odd_best_of(value)
    local n=tonumber(value)
    if not n or n~=n or n==math.huge or n==-math.huge then return 1 end
    n=math.max(1,math.floor(n))
    if n%2==0 then n=n-1 end
    return n
end

-- The best-of label is the maximum number of battles, including a possible
-- deciding battle. First-to is a separate format that can end early.
function M.normalize(config)
    local best=M.odd_best_of(config.best_of)
    local format=config.match_format
    if format~="single" and format~="best_of" and format~="first_to" then
        format=best==1 and "single" or "best_of"
    end
    if format=="single" then best=1
    elseif format=="first_to" and config.first_to then
        best=M.odd_best_of(2*math.max(1,math.floor(tonumber(config.first_to) or 1))-1)
    end
    config.match_format=format
    config.best_of=best
    return config
end

function M.max_battles(match)
    return M.odd_best_of(match.best_of)
end

function M.initial_battles(match)
    return math.max(1,M.max_battles(match)-1)
end

-- Return the winning side only when the format's criteria have been met.
function M.winning_side(match)
    local a,b=match.wins.p1,match.wins.p2
    if match.match_format=="first_to" then
        local needed=math.floor(M.max_battles(match)/2)+1
        if a>=needed then return 1 elseif b>=needed then return 2 end
    elseif a+b>=M.initial_battles(match) then
        if a>b then return 1 elseif b>a then return 2 end
    end
end

-- Predict whether a native victory in the next battle would also win
-- the match. Best-of can require a tie-break; first-to can finish early.
-- Never mutate the actual bracket score to perform this check.
function M.can_clinch(match, side)
    if not match or match.completed or (side~=1 and side~=2) then return false end
    local wins=match.wins or {p1=0,p2=0}
    local preview={best_of=match.best_of,match_format=match.match_format,
        wins={p1=wins.p1,p2=wins.p2}}
    if M.winning_side(preview) then return false end
    local key=side==1 and "p1" or "p2"
    preview.wins[key]=preview.wins[key]+1
    return M.winning_side(preview)==side
end

-- Three sequential rounds; matches within a round run in parallel.
-- Keep the original 30-minute floor, plus headroom for board animations
-- and inter-battle delays. Per-battle timeout itself resets on each fight.
function M.cleanup_age(config)
    local timeout=tonumber(config.battle_timeout_seconds) or 600
    if timeout<=0 then timeout=600 end
    return math.max(1800,3*M.max_battles(config)*timeout+600)
end

return M
