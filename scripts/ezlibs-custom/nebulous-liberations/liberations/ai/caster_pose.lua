-- A pose belongs to the attacker, even when it borrows another bot's attack.
local root="scripts/ezlibs-custom/nebulous-liberations/liberations/"
local Actor=require(root.."enemy_actor")
local Weather=require(root.."mission_weather")
local M={}
local function play(e,state,suffix,loop)
    if e.id and not e.player_id and suffix and state and state~="" then
        Actor.animate(e,state.."_"..suffix,loop)
    end
end
function M.begin(e,p,suffix)
    local wind=e.windup_state
    play(e,wind,suffix,false)
    local delay=p.windup_seconds or (wind and (e.windup_seconds or 0.25))
    if delay and delay>0 then Async.await(Async.sleep(delay)) end
    if e.instance.disposed or not e.id then return false end
    play(e,e.hold_state,suffix,true)
    Weather.trigger(e,"Attack")
    return true
end
function M.finish(e,suffix)
    if not (e.windup_state or e.hold_state) or e.instance.disposed then return end
    if e.hold_state and e.hold_seconds and e.hold_seconds>0 then
        Async.await(Async.sleep(e.hold_seconds))
    end
    if not e.instance.disposed then play(e,"IDLE",suffix,true) end
end
return M
