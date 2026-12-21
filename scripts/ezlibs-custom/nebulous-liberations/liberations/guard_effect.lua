-- Shared, non-solid barrier bot for one Guard user in one mission.
-- Position keyframes mirror the player's interception, not movement polling.
local GuardEffect = {}
local ROOT = "/server/assets/ezlibs-custom/nebulous-liberations/bots/effects/barrier"
local TEXTURE, ANIMATION = ROOT..".png", ROOT..".animation"
local DEPTH_BIAS = 1/32 -- same world Z, one pixel behind the player in projection
local DISAPPEAR_SECONDS = 0.15 -- six authored frames at .025 seconds
local SharedLogger = require("scripts/logger/logger")
local log = SharedLogger.register("nebulous-liberations"):register_subsystem("guard-effect")

local function finite(value)
    local n=tonumber(value)
    if n and n==n and n~=math.huge and n~=-math.huge then return n end
end

function GuardEffect.player_position(player)
    if not player then return nil end
    local ok, p=pcall(Net.get_player_position,player.id)
    if not ok or type(p)~="table" then p=player end
    local x,y,z=finite(p.x),finite(p.y),finite(p.z)
    if x and y and z then return {x=x,y=y,z=z} end
end

local function world_position(position)
    return position.x-DEPTH_BIAS,position.y-DEPTH_BIAS,position.z
end

local function current(entry)
    local state=entry.instance.guard_effects
    return state and state[entry.player_id]==entry
end

local function remove(entry)
    if not current(entry) then return end
    entry.instance.guard_effects[entry.player_id]=nil
    pcall(Net.remove_bot,entry.bot,false)
end

local function hold(entry, seconds)
    -- Overlapping hits reuse this bot; the later expiry cannot be shortened
    -- by an earlier attack's callback. No callbacks touch replacement bots.
    entry.holds=entry.holds+1
    Async.sleep(math.max(.15,finite(seconds) or .35)).and_then(function()
        if not current(entry) then return end
        entry.holds=entry.holds-1
        if entry.holds>0 then return end
        entry.fading=true
        local ok,result=pcall(Net.animate_bot,entry.bot,"Disappear",false)
        if not ok or result==false then remove(entry);return end
        Async.sleep(DISAPPEAR_SECONDS).and_then(function() remove(entry) end)
    end)
end

function GuardEffect.start(instance, player_id, position, seconds)
    if not instance or instance.disposed or instance.versus_result or not position then return nil end
    if type(Net.is_player)=="function" and not Net.is_player(player_id) then return nil end
    if type(Net.get_player_area)=="function" and Net.get_player_area(player_id)~=instance.area_id then return nil end
    local x,y,z=finite(position.x),finite(position.y),finite(position.z)
    if not x or not y or not z then return nil end
    instance.guard_effects=instance.guard_effects or {}
    local previous=instance.guard_effects[player_id]
    if previous then
        if not previous.fading then hold(previous,seconds);return previous end
        remove(previous)
    end
    -- Assets are in the normal mission preload list as well. The late-path
    -- ensure delivers dependencies to every current player before bot creation.
    local ok,ready=pcall(function()
        local Preloader=require("scripts/ezlibs-custom/nebulous-liberations/liberations/preloader")
        return Preloader.ensure_paths(instance.area_id,{[TEXTURE]="guard.texture",[ANIMATION]="guard.animation"},"Guard")
    end)
    if not ok or not ready then
        log:warn_data("Guard barrier assets unavailable",{area_id=instance.area_id,error=tostring(ready)})
        return nil
    end
    x,y,z=world_position({x=x,y=y,z=z})
    local created,bot=pcall(Net.create_bot,{
        area_id=instance.area_id,texture_path=TEXTURE,animation_path=ANIMATION,
        animation="Active",warp_in=false,solid=false,x=x,y=y,z=z,
    })
    if not created or not bot then
        log:warn_data("Guard barrier creation failed",{area_id=instance.area_id,player_id=player_id,error=tostring(bot)})
        return nil
    end
    local animated,result=pcall(Net.animate_bot,bot,"Active",true)
    if not animated or result==false then
        pcall(Net.remove_bot,bot,false)
        return nil
    end
    local entry={instance=instance,player_id=player_id,bot=bot,holds=0}
    instance.guard_effects[player_id]=entry
    hold(entry,seconds)
    return entry
end

function GuardEffect.follow(entry, frames)
    if not entry or not current(entry) then return false end
    local shifted={}
    for i,frame in ipairs(frames) do
        local props={}
        for j,p in ipairs(frame.properties or {}) do
            local value=p.value
            if p.property=="X" or p.property=="Y" then value=value-DEPTH_BIAS end
            props[j]={property=p.property,value=value,ease=p.ease}
        end
        shifted[i]={duration=frame.duration,properties=props}
    end
    local ok,result=pcall(Net.animate_bot_properties,entry.bot,shifted)
    if not ok or result==false then
        log:warn_data("Guard barrier movement failed",{player_id=entry.player_id,error=tostring(result)})
        remove(entry) -- don't leave a misplaced effect behind
        return false
    end
    return true
end

-- Direct damage paths may bypass prepare_attack. Never create a second bot
-- over an already prepared Guard. Mechanical protection is independent of
-- any failure to render this effect.
function GuardEffect.ensure(instance,player,seconds)
    local entry=instance.guard_effects and instance.guard_effects[player.id]
    if entry and not entry.fading then return entry end
    return GuardEffect.start(instance,player.id,GuardEffect.player_position(player),seconds)
end

function GuardEffect.remove_player(instance,player_id)
    local entry=instance.guard_effects and instance.guard_effects[player_id]
    if entry then remove(entry) end
end

function GuardEffect.destroy(instance)
    if not instance or not instance.guard_effects then return end
    for _,entry in pairs(instance.guard_effects) do remove(entry) end
    instance.guard_effects=nil
end
return GuardEffect
