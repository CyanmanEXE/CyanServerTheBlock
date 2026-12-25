-- One native animation per panel, one timer per group. No per-frame Net calls.
local F={}
local SOUND=require("scripts/ezlibs-custom/nebulous-liberations/liberations/constants").PanelFlickerSound

-- Play once per visible wave, including the human commander.
local function play_sound(m)
    if not Net.play_sound_for_player then return end
    for _,player in ipairs(m:get_players()) do
        local id=player.id
        if not player.disconnected and Net.is_player(id) and Net.get_player_area(id)==m.area_id then
            pcall(Net.play_sound_for_player,id,SOUND)
        end
    end
end
local ROOT="/server/assets/ezlibs-custom/nebulous-liberations/bots/effects/"
local DURATION=.5 -- both Flicker states total 30 frames at 60 Hz
local log=require("scripts/logger/logger").register("nebulous-liberations"):register_subsystem("panel-flicker")

F.duration=DURATION
local function ensure(m,name)
    local base=ROOT..name
    local pre=require("scripts/ezlibs-custom/nebulous-liberations/liberations/preloader")
    if not pre.ensure_paths(m.area_id,{[base..".png"]="panel.texture",
        [base..".animation"]="panel.animation"},name) then return false end
    if pre.validate_animation_state then
        for _,state in ipairs({"IDLE_D","Flicker"}) do
            if not pre.validate_animation_state(m.area_id,base..".animation",state,name) then return false end
        end
    end
    return true
end

-- Area preload happens before transfers. Deliver to actual players once present.
function F.preload(m)
    for _,name in ipairs({"indestructible-panel","dark-panel"}) do
        local ok,ready=pcall(ensure,m,name)
        if not ok or not ready then
            log:warn_data("Panel preload failed",{effect=name,area_id=m.area_id,error=tostring(ready)})
        end
    end
end

local function remove(w)
    for _,id in ipairs(w.bots) do pcall(Net.remove_bot,id,false) end
end

local function finish(m,w,cancel)
    if not m.panel_waves[w] then return end
    m.panel_waves[w]=nil
    remove(w)
    if w.done then
        local commit=not (cancel or m.disposed or m.needs_disposal or m.versus_result)
        local ok,err=pcall(w.done,commit)
        if not ok then log:warn_data("Panel completion failed",{error=tostring(err)}) end
    end
    for _,resolve in ipairs(w.waiters or {}) do resolve() end
end

function F.play(m,name,cells,done)
    if #cells==0 then return end
    if m.disposed or m.needs_disposal or m.versus_result then
        if done then done(false) end
        return
    end
    local w={bots={},done=done}
    m.panel_waves=m.panel_waves or {}
    m.panel_waves[w]=true
    if Net.create_bot and Net.animate_bot and Async and Async.sleep then
        local png,anim=ROOT..name..".png",ROOT..name..".animation"
        local ok,ready=pcall(ensure,m,name)
        if ok and ready then
            for _,p in ipairs(cells) do
                -- Top-aligned 50x30 art with Tiled offset +1, centered on a 64x32 tile.
                local made,id=pcall(Net.create_bot,{area_id=m.area_id,texture_path=png,
                    animation_path=anim,animation="IDLE_D",solid=false,warp_in=false,
                    x=p.x+.5,y=p.y+.5,z=p.z})
                if made and id then
                    local played,result=pcall(Net.animate_bot,id,"Flicker",false)
                    if played and result~=false then
                        w.bots[#w.bots+1]=id
                    else
                        pcall(Net.remove_bot,id,false)
                    end
                end
            end
        end
        if #w.bots<#cells then
            log:warn_data("Panel flicker partially or fully unavailable",{effect=name,bots=#w.bots,tiles=#cells})
        end
    end
    if #w.bots==0 then finish(m,w,false);return end
    Async.sleep(DURATION).and_then(function() finish(m,w,false) end)
    play_sound(m)
    return w
end

function F.await_wave(m,w)
    if not w or not m.panel_waves[w] then return end
    Async.await(Async.create_promise(function(resolve)
        w.waiters=w.waiters or {}
        table.insert(w.waiters,resolve)
    end))
end

-- Let damage and Guard resolve normally. Only hold the next commander action
-- if a Dark Munition group is still in flight when the attack returns.
function F.await_placement(m)
    while true do
        local pending
        for w in pairs(m.panel_waves or {}) do
            if w.done then pending=w;break end
        end
        if not pending then return end
        F.await_wave(m,pending)
    end
end

function F.clear(m)
    for w in pairs(m.panel_waves or {}) do finish(m,w,true) end
end
return F
