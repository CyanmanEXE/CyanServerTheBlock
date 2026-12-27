local Darkloid=require("scripts/ezlibs-custom/nebulous-liberations/liberations/darkloid")
-- Player-backed boss HP and native two-sided PvP. No new engine listeners:
-- both players use the Liberation wrapper's existing results/exit resolvers.
local Memory=require("scripts/ezlibs-scripts/ezmemory")
local Lobby=require("scripts/activityAPI/lobby")
local Control=require("scripts/player-interface/main")
local Indicators=require("scripts/ezlibs-custom/nebulous-liberations/liberations/hp_indicators")
local V={}
V.valid_hp=require("scripts/ezlibs-custom/nebulous-liberations/liberations/versus_health").valid_hp
local function here(m,p)
    return p and not p.disconnected and Net.is_player(p.id) and Net.get_player_area(p.id)==m.area_id
end
function V.snapshot(m,p)
    local max,current=Memory.get_effective_player_health(p.id)
    if not max then return false end
    m.versus_original_hp=m.versus_original_hp or {}
    m.versus_original_hp[p.id]={max=max,health=current}
    return true
end
function V.restore(m,id,allow_outside)
    local saved=m.versus_original_hp and m.versus_original_hp[id]
    if saved and Net.is_player(id) and (allow_outside or Net.get_player_area(id)==m.area_id) then
        local max,current=saved.max,saved.health
        if Net.get_player_area(id)~=m.area_id then
            -- External transfer has already applied destination area policy.
            -- Do not replace its cap or interfere with another activity.
            if not Lobby.owns(id,m.lobby_id,"nebulous-liberations","player","active") then return end
            local destination_max=Memory.get_effective_player_health(id)
            if not destination_max then return end
            max,current=destination_max,math.min(destination_max,current)
        end
        if Memory.set_player_health_state(id,max,current,false) then m.versus_original_hp[id]=nil end
    end
end
function V.sync_boss(m)
    local e=m.boss
    if m.versus_result or not e or not here(m,m.commander_player) then return false end
    if not Memory.set_player_health_state(e.id,e.max_health,e.health,false) then return false end
    Indicators.update_enemy_hp(m,e)
    return true
end
local function finite_health(v,maximum)
    local n=tonumber(v)
    if n and n==n and n~=math.huge and n~=-math.huge then return math.max(0,math.min(maximum,math.floor(n))) end
end
function V.outcome(a,b)
    local ar=type(a)=="table" and tonumber(a.reason)
    local br=type(b)=="table" and tonumber(b.reason)
    if not ar or not br or a.cancelled or b.cancelled or a.missing_battle_results or b.missing_battle_results then return nil end
    local function loss(r) return r==2 or r==3 or r==4 end
    if (ar==1 and loss(br)) or (ar==0 and (br==3 or br==4)) then return "liberator" end
    if (br==1 and loss(ar)) or (br==0 and (ar==3 or ar==4)) then return "boss" end
end
-- Apply both validated reports only after both battle exits. A disputed or
-- missing result never awards victory or guesses a winner.
function V.apply(m,s,e,a,b)
    if not s:is_active() or m.versus_result or not here(m,m.commander_player) then return false end
    local before=s.health
    local outcome=V.outcome(a,b)
    local ah=type(a)=="table" and not a.cancelled and finite_health(a.health,s.max_health)
    local bh=type(b)=="table" and not b.cancelled and finite_health(b.health,e.max_health)
    if ah~=nil and ah~=false then s.health=ah end
    if bh~=nil and bh~=false then e.health=bh end
    if outcome=="liberator" then e.health=0 end
    if type(a)=="table" and (tonumber(a.reason)==3 or tonumber(a.reason)==4) then s.health=math.max(0,s.health-20) end
    -- An unconfirmed zero boss HP cannot leave an unchallengeable piece.
    if not outcome and e.health==0 then return nil end
    if not Memory.set_player_health_state(s.player.id,s.max_health,s.health,false) or not V.sync_boss(m) then return nil end
    Indicators.update_player_hp(m,s.player.id,s.health)
    if s.health==0 then s:paralyze() end
    if e.health==0 and outcome~="liberator" then return nil end
    -- Only actual reported HP loss counts. Exclude escape penalties and disputed results.
    if outcome and ah and before and bh then Darkloid.damage(m,e,s,before-ah) end
    return outcome=="liberator"
end

function V.challenge(m,s,e)
    local attacker,boss=s.player,m.commander_player
    if m.versus_duel or m.updating or not s:is_active() or not here(m,boss)
        or not e or e~=m.boss or not e.player_id or e.health<=0 then return false,"busy" end
    local session={activity="nebulous-liberations",lobby_id=m.lobby_id}
    if not Lobby.can_start_battles({attacker.id,boss.id},session) or attacker:is_battling() or boss:is_battling() then return false,"busy" end
    local duel={players={attacker,boss},elapsed=0,results={},done=false}
    m.versus_duel=duel
    -- Suspend a spectator camera before native PvP takes the screen.
    if m.commander and m.commander.survey then
        require("scripts/ezlibs-custom/nebulous-liberations/liberations/commander").close_free_camera(m)
    end
    -- Keep the boss root capture intact; camera is on the boss and its command
    -- menu is inactive during the liberation phase.
    Control.acquire_capture(boss.id,"liberation:versus-duel")
    local promise=Async.create_promise(function(resolve) duel.resolve=resolve end)
    local function receive(pid,result)
        if m.versus_duel~=duel or duel.done then return end
        duel.results[pid]=result or {missing_battle_results=true}
        if duel.results[attacker.id] and duel.results[boss.id] then
            duel.done=true
            duel.resolve(duel.results)
        end
    end
    for _,p in ipairs(duel.players) do
        local id=p.id
        p.pending_battle_stats=nil
        p.battle_exit_fallback_token=nil
        p.resolve_battle=function(result) receive(id,result) end
    end
    local started=require("scripts/ezlibs-scripts/ezencounters/dispatch").initiate_pvp(attacker.id,boss.id,{native=true,session=session,prepare=function()
        return Memory.set_player_health_state(attacker.id,s.max_health,s.health,false) and V.sync_boss(m)
    end})
    if not started then
        for _,p in ipairs(duel.players) do p.resolve_battle=nil;p.pending_battle_stats=nil;p.battle_exit_fallback_token=nil end
        m.versus_duel=nil
        Control.release_capture(boss.id,"liberation:versus-duel")
        return false,"dispatch"
    end
    local reports=Async.await(promise)
    -- The wrapper's legacy result fallback can settle before the client
    -- exits. Keep the duel reserved and leave health untouched until both
    -- clients are out of battle.
    while not m.versus_result and ((here(m,attacker) and Net.is_player_battling(attacker.id))
        or (here(m,boss) and Net.is_player_battling(boss.id))) do
        Async.await(Async.sleep(.25))
    end
    m.versus_duel=nil
    Control.release_capture(boss.id,"liberation:versus-duel")
    local c=m.commander
    if not m.versus_result and c and c.camera and here(m,boss) then
        pcall(c.camera.move_to,c.camera,e.x+.5,e.y+.5,e.z)
        if c.root and c.root:is_current() then c.root:guard_input(.20) end
    end
    if not reports or m.versus_result then return false,"cancelled" end
    local won=V.apply(m,s,e,reports[attacker.id],reports[boss.id])
    if won==nil then m:set_versus_result("aborted");return false,"cancelled" end
    return won,"resolved"
end
function V.tick(m,dt)
    local d=m.versus_duel
    if not d or d.done then return end
    d.elapsed=d.elapsed+math.max(0,dt or 0)
    -- Failed/disconnected fights settle, but do not dispatch a new battle or
    -- remove an area while either client is still in an active engine battle.
    if m.versus_result or d.elapsed>=300 then
        for _,p in ipairs(d.players) do
            if here(m,p) and Net.is_player_battling(p.id) then return end
        end
        d.done=true
        for _,p in ipairs(d.players) do p.resolve_battle=nil;p.pending_battle_stats=nil;p.battle_exit_fallback_token=nil end
        if not m.versus_result then m:set_versus_result("aborted") end
        d.resolve(nil)
    end
end
return V
