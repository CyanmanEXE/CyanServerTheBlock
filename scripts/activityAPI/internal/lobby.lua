return function(services)
-- Activity-specific membership, readiness, and session reservations.
-- No UI or gameplay logic. One reservation per connection, across activities.
local Emitter=require("scripts/activityAPI/internal/emitter")
local Enums=require("scripts/libs/enums")
local Party=services.party
local L={}
L.events=Emitter.new():set_error_handler(function(err) print("[ezlobby] listener failed: "..tostring(err)) end)
local lobbies, keys, index, identity_index={}, {}, {}, {}
local dispatching={}
local sequence, clock, installed=0,0,false
local seat_sequence=0
local detach_lobby_member
local function copy(v,seen)
    if type(v)~="table" then return v end
    seen=seen or {}; if seen[v] then return seen[v] end
    local r={}; seen[v]=r
    for k,x in pairs(v) do r[k]=copy(x,seen) end
    return r
end
local function snapshot(l)
    if not l then return nil end
    -- Opaque reservation tokens distinguish a fresh rejoin from the seat
    -- a host originally selected, including spectators.
    local tokens={}
    for _,list in ipairs({l.players,l.spectators}) do
        for _,pid in ipairs(list) do
            local seat=index[pid]
            if seat and seat.id==l.id then tokens[pid]=seat.token end
        end
    end
    return {id=l.id,activity=l.activity,key=l.key,state=l.state,host_id=l.host_id,member_tokens=tokens,
        party_id=l.party_id,player_ids=copy(l.players),spectator_ids=copy(l.spectators),
        ready=copy(l.ready),settings=copy(l.settings),revision=l.revision,
        min_players=l.min,max_players=l.max,area_id=l.area_id,instance_id=l.instance_id}
end
local function emit(e,l,...) L.events:emit(e,l.id,snapshot(l),...) end
local function safe(name,...)
    if not Net or type(Net[name])~="function" then return nil end
    local ok,v=pcall(Net[name],...); if ok then return v end
end
local function contains(list,pid)
    for i,v in ipairs(list) do if v==pid then return i end end
end
local function identity(pid)
    local secret=safe("get_player_secret",pid)
    if type(secret)=="string" and secret~="" then return secret end
end
local function reserve(pid,id,role)
    local secret=identity(pid)
    seat_sequence=seat_sequence+1
    index[pid]={id=id,role=role,secret=secret,token=seat_sequence}
    if secret then identity_index[secret]=pid end
end
local function release(pid,id)
    local i=index[pid]
    if not i or i.id~=id then return end
    if i.secret and identity_index[i.secret]==pid then identity_index[i.secret]=nil end
    index[pid]=nil
end
function L.get(id) return snapshot(lobbies[id]) end
function L.list(activity)
    local result={}
    for _,l in pairs(lobbies) do if not activity or l.activity==activity then result[#result+1]=snapshot(l) end end
    table.sort(result,function(a,b) return a.id<b.id end)
    return result
end
function L.find(activity,key)
    return L.get(keys[activity] and keys[activity][key])
end
function L.get_for_player(pid)
    local i=index[pid]; return i and L.get(i.id), i and i.role
end
-- Only independent, waiting registrations can be replaced automatically.
-- Launching/active games and linked party ready checks remain protected.
function L.can_switch_waiting(pid,activity)
    if type(activity)~="string" or activity=="" then return false end
    local i=index[pid]; local l=i and lobbies[i.id]
    return l~=nil and l.state=="open" and l.activity~=activity and l.party_id==nil and not l.cancel_on_leave
end
function L._detach_waiting_for_activity(pid,activity)
    if L.can_switch_waiting(pid,activity) then
        return detach_lobby_member(index[pid].id,pid,"activity_switched")
    end
end
function L.is_available(pid,opts)
    opts=opts or {}
    if type(pid)~="string" or pid=="" or safe("is_player",pid)~=true then return false,"Player is offline." end
    if index[pid] and index[pid].id~=opts.lobby_id and not (opts.switch_activity and L.can_switch_waiting(pid,opts.switch_activity)) then return false,"Player is already registered or playing another activity." end
    local secret=identity(pid)
    if secret and identity_index[secret] and identity_index[secret]~=pid then return false,"Player identity is already reserved." end
    local Map=services.map
    local instance=Map.get_for_player(pid)
    if instance and (not opts.lobby_id or (instance.lobby_id~=opts.lobby_id and instance.session_id~=opts.lobby_id)) then
        return false,"Player is already in a map instance."
    end
    if dispatching[pid] or safe("is_player_battling",pid)==true then return false,"Player is battling.","busy" end
    if opts.check_widget then
        if safe("is_player_in_widget",pid)==true then return false,"Player has a menu or textbox open." end
        local interface=package.loaded["scripts/player-interface/main"]
        if type(interface)=="table" and type(interface.get_input_controller)=="function" then
            local ok,ctrl=pcall(interface.get_input_controller,pid)
            if ok and ctrl and type(ctrl.get_input_owner)=="function" then
                local ok_owner,owner=pcall(ctrl.get_input_owner,ctrl)
                if ok_owner and owner then return false,"Player is using another interface." end
            end
        end
    end
    if opts.area_id and safe("get_player_area",pid)~=opts.area_id then return false,"Player is not in the required area." end
    return true
end
function L.create(activity,opts)
    opts=opts or {}
    if type(activity)~="string" or activity=="" then return nil,"Activity name required." end
    if opts.key and L.find(activity,opts.key) then return nil,"Lobby already exists." end
    local min,max=opts.min_players or 1,opts.max_players or 4
    if type(min)~="number" or type(max)~="number" or min%1~=0 or max%1~=0 or min<0 or max<1 or max<min or max>64 then return nil,"Invalid player limits." end
    local timeout=opts.timeout_seconds
    if timeout~=nil and (type(timeout)~="number" or timeout<=0 or timeout>86400) then return nil,"Invalid lobby timeout." end
    if opts.party_id then
        local party=Party.get(opts.party_id)
        if not party then return nil,"Party not found." end
        if party.activity~="social" and party.activity~=activity then return nil,"Party is for another activity." end
    end
    sequence=sequence+1
    local l={id="lobby_"..sequence,activity=activity,key=opts.key,state="open",party_id=opts.party_id,
        area_id=opts.area_id,min=min,max=max,players={},spectators={},ready={},settings=copy(opts.settings or {}),
        revision=0,require_ready=opts.require_ready~=false,allow_spectators=opts.allow_spectators==true,
        reset_ready=opts.reset_ready~=false,persistent=opts.persistent==true,
        timeout=timeout,deadline=timeout and clock+timeout,party_revision=opts.party_revision,
        release_key_on_commit=opts.release_key_on_commit==true,cancel_on_leave=opts.cancel_on_leave==true}
    lobbies[l.id]=l
    if l.key~=nil then keys[activity]=keys[activity] or {}; keys[activity][l.key]=l.id end
    emit("created",l)
    return snapshot(l)
end
local function changed(l)
    l.revision=l.revision+1
    if l.reset_ready then for _,pid in ipairs(l.players) do l.ready[pid]=false end end
end
-- An explicitly linked social party may serve as the roster for an activity.
-- An unrelated activity-tagged party is never compatible.
-- Resolve compatible recruitment context centrally; never link a foreign party.
function L.get_compatible_party(pid,activity)
    local p=Party.get_for_player(pid)
    if p and (p.activity=="social" or p.activity==activity) then return p end
end

-- Preflight a new activity or interaction with one's own waiting lobby.
-- This is advisory; only join/spectate actually reserve a seat.
function L.can_enter(pid,activity,opts)
    opts=opts or {}
    if type(activity)~="string" or activity=="" then return false,"Activity name required." end
    local allowed_id=opts.waiting_lobby_id
    local waiting=allowed_id and lobbies[allowed_id]
    if allowed_id and (not waiting or waiting.activity~=activity or waiting.state~="open") then
        return false,"Waiting lobby is no longer open."
    end
    local switching=opts.switch_activity~=false
    local ok,err=L.is_available(pid,{
        lobby_id=allowed_id,area_id=opts.area_id,check_widget=opts.check_widget,
        switch_activity=switching and activity or nil,
    })
    if not ok then return false,err end
    if not Party._identity_available(pid) then return false,"Identity already has a party seat." end
    local p=Party.get_for_player(pid)
    if not switching and p and p.activity~=activity and p.id~=opts.party_id then
        return false,"Player is in a party for another activity."
    end
    return true
end

local function admission(l,pid,opts,role)
    local ok,err=L.can_enter(pid,l.activity,{
        area_id=(l.state=="open" or role=="player") and l.area_id or nil,
        check_widget=opts.check_widget and pid~=opts.widget_exempt_player,
        switch_activity=opts.switch_activity,party_id=l.party_id,
    })
    if not ok then return false,err end
    local p=Party.get_for_player(pid)
    if role=="player" and l.party_id and (not p or p.id~=l.party_id) then
        return false,"Player is not in the linked party."
    end
    return true
end
local function detach_previous(l,pid,notices)
    local notify=L._detach_waiting_for_activity(pid,l.activity)
    if notify then notices[#notices+1]=notify end
    notify=Party._detach_for_activity(pid,l.activity,l.party_id)
    if notify then notices[#notices+1]=notify end
end
function L.join_many(id,ids,opts)
    opts=opts or {}
    local l=lobbies[id]
    if not l or l.state~="open" then return false,"Lobby is not open." end
    if type(ids)~="table" or #ids==0 then return false,"No players supplied." end
    if #l.players+#ids>l.max then return false,"Lobby is full." end
    local seen,identities={},{}
    for _,pid in ipairs(ids) do
        if seen[pid] then return false,"Duplicate player." end
        seen[pid]=true
        local ok,err=admission(l,pid,opts,"player")
        if not ok then return false,err end
        local secret=identity(pid)
        if secret and identities[secret] then return false,"Duplicate player identity." end
        if secret then identities[secret]=true end
    end
    -- All validations succeeded; commit both service indexes before publishing
    -- either the old roster changes or the new admission.
    local notices={}
    for _,pid in ipairs(ids) do detach_previous(l,pid,notices) end
    changed(l)
    for _,pid in ipairs(ids) do
        l.players[#l.players+1]=pid; l.ready[pid]=opts.ready==true
        reserve(pid,id,"player"); l.host_id=l.host_id or pid
    end
    for _,notify in ipairs(notices) do notify() end
    emit("members_joined",l,copy(ids))
    return true
end
function L.join(id,pid,opts) return L.join_many(id,{pid},opts) end
-- Create and admit an initial roster; dispose of the unclaimed new lobby on failure.
function L.open(activity,ids,lobby_options,join_options)
    local lobby,err=L.create(activity,lobby_options)
    if not lobby then return nil,err end
    local ok,why=L.join_many(lobby.id,ids,join_options)
    if not ok then L.finish(lobby.id,"join_failed"); return nil,why end
    local current=L.get(lobby.id)
    if not current then return nil,"Lobby was cancelled during admission." end
    return current
end

-- Solo games follow the same open -> launching -> active lifecycle.
-- Caller commits after game-specific setup, or finishes on failure.
function L.start_solo(activity,pid,opts)
    opts=opts or {}
    local config=copy(opts.lobby or {})
    config.min_players,config.max_players=1,1
    if opts.link_party then
        local p=L.get_compatible_party(pid,activity)
        config.party_id=p and p.id or nil
    end
    local lobby,err=L.open(activity,{pid},config,{
        ready=true,switch_activity=opts.switch_activity,check_widget=opts.check_widget,
    })
    if not lobby then return nil,err end
    local roster,why=L.begin(lobby.id,pid)
    if not roster then L.finish(lobby.id,"start_failed"); return nil,why end
    return roster
end

function L.spectate(id,pid,opts)
    local l=lobbies[id]
    if not l or not l.allow_spectators or (l.state~="open" and l.state~="active") then return false,"Spectating is unavailable." end
    local ok,err=admission(l,pid,opts or {},"spectator")
    if not ok then return false,err end
    local notices={}
    detach_previous(l,pid,notices)
    l.spectators[#l.spectators+1]=pid; reserve(pid,id,"spectator")
    for _,notify in ipairs(notices) do notify() end
    emit("spectator_joined",l,pid); return true
end
-- Validate the exact live reservation, not a cached game roster.
function L.owns(pid,id,activity,role,state)
    local i=index[pid]; local l=i and lobbies[i.id]
    return l~=nil and l.id==id
        and (activity==nil or l.activity==activity)
        and (role==nil or i.role==role)
        and (state==nil or l.state==state)
end

-- Map instances track spatial membership, but may not claim an activity
-- participant outside the exact launching/active reservation.
function L.can_use_instance(pid,id)
    if not id then return index[pid]==nil end
    return L.owns(pid,id,nil,"player","launching") or L.owns(pid,id,nil,"player","active")
end

function L.can_dispatch(pid,id,activity)
    if not L.owns(pid,id,activity,"player","active") then
        return false,"Activity reservation is no longer active."
    end
    return L.is_available(pid,{lobby_id=id})
end

-- A nil context denotes an ordinary overworld battle. A supplied context must
-- name the exact active lobby AND activity; malformed context never falls back.
function L.can_start_battle(pid,session)
    if session==nil then return L.is_available(pid) end
    if type(session)~="table" or type(session.lobby_id)~="string"
        or type(session.activity)~="string" or session.activity=="" then
        return false,"Invalid battle activity context."
    end
    return L.can_dispatch(pid,session.lobby_id,session.activity)
end
function L.can_start_battles(ids,session)
    if type(ids)~="table" or #ids==0 then return false,"No battle participants." end
    local busy,why,seen=nil,nil,{}
    for _,pid in ipairs(ids) do
        if type(pid)~="string" or seen[pid] then return false,"Invalid or duplicate player.",pid end
        seen[pid]=true
        local ok,reason,code=L.can_start_battle(pid,session)
        if not ok then
            if code~="busy" then return false,reason,pid end
            busy,why=busy or pid,why or reason
        end
    end
    if busy then return false,why,busy,"busy" end
    return true
end

-- Shared bounded wait for already-battling participants (e.g. tournament series).
-- Ownership is checked on every iteration, including after a sleep.
function L.wait_for_battle(ids,session,seconds)
    return Async.promisify(coroutine.create(function()
        local elapsed,limit=0,math.max(0,tonumber(seconds) or 0)
        while true do
            local ok,err,pid,code=L.can_start_battles(ids,session)
            if ok or code~="busy" or elapsed>=limit then return ok,err,pid end
            local delay=math.min(0.5,limit-elapsed)
            Async.await(Async.sleep(delay))
            elapsed=elapsed+delay
        end
    end))
end

-- All engine battle starts go through this boundary. A synchronous prepare
-- callback may configure game-specific HP, assets or input. Revalidate after
-- preparation, immediately before calling the engine. The short dispatch lock
-- prevents reentrant admissions/dispatches from engine callbacks.
local function dispatch(ids,session,prepare,fn,...)
    local ok,err,pid=L.can_start_battles(ids,session)
    if not ok then return false,err,pid end
    if type(fn)~="function" then return false,"Battle engine method unavailable." end
    if prepare then
        local prepared,result,why=pcall(prepare)
        if not prepared or result==false then return false,prepared and (why or "Battle preparation rejected.") or result end
        ok,err,pid=L.can_start_battles(ids,session)
        if not ok then return false,err,pid end
    end
    for _,player in ipairs(ids) do dispatching[player]=true end
    local started,result=pcall(fn,...)
    for _,player in ipairs(ids) do dispatching[player]=nil end
    if not started or result==false then return false,started and "Battle rejected by engine." or result end
    return true,result
end

-- opts.native=true uses Net; otherwise use Async and return its promise.
-- opts.session={lobby_id=...,activity=...}; omit for overworld battle.
-- opts.prepare is optional synchronously executed game setup.
-- Every individual PvE package request uses the encounter asset hint.
-- Do not provision the same ZIP again at the caller.
function L.initiate_encounter(pid,path,data,opts)
    opts=opts or {}
    if type(pid)~="string" or pid=="" then return false,"Invalid player." end
    if type(path)~="string" or path=="" then return false,"Invalid encounter package path." end
    local engine=Async
    if opts.native then engine=Net end
    local started_wall,started_cpu=os.time(),os.clock()
    local perf_ok,perf_log=pcall(function() return require("scripts/logger/logger").register_subsystem("ENCOUNTERS","PERFORMANCE") end)
    local function perf(stage,...)
        print("[EZPERF][SERVER]",stage,pid,path,...)
        if perf_ok then pcall(perf_log.info,perf_log,stage,pid,path,...) end
    end
    perf("ENCOUNTER_REQUEST")
    local function prepare()
        -- dispatch checks activity ownership before this callback and again
        -- before entering the engine. Only the selected encounter is sent.
        local hint={Enums.AssetType.DATA,Enums.PackageType.ENCOUNTER}
        print("[EZDBG][SERVER][BATTLE_ASSET_PLAYER_BEGIN]",pid,path)
        local asset_cpu=os.clock()
        local ok,result=pcall(Net.provide_asset_for_player,pid,path,hint)
        perf("ASSET_API_RETURN","cpu_ms="..math.floor((os.clock()-asset_cpu)*1000),"accepted="..tostring(ok and result~=false))
        if not ok or result==false then
            print("[EZDBG][SERVER][BATTLE_ASSET_PLAYER_FAIL]",pid,path,tostring(result))
            return false,ok and "Encounter asset provisioning rejected." or result
        end
        print("[EZDBG][SERVER][BATTLE_ASSET_PLAYER_REQUESTED]",pid,path,"hint=DATA,ENCOUNTER")
        -- No game-specific setup (e.g. temporary tournament HP) on a
        -- failed request or on a reservation that changed while preparing.
        local allowed,why=L.can_start_battles({pid},opts.session)
        if not allowed then return false,why end
        if opts.prepare then return opts.prepare() end
        return true
    end
    -- Explicit weather preparation avoids relying on encounter API monkeypatch order.
    local weather = rawget(_G, "__rw_battle_adapter")
    if not weather then
        local ok, module = pcall(require, "scripts/real_weather/battle")
        if ok then weather = module end
    end
    local function launch_prepared(player_id, encounter_path, encounter_data)
        -- dispatch invokes this only after opts.prepare populated the payload.
        if weather and weather.prepare_shared then
            local ok, prepared = pcall(weather.prepare_shared, player_id, encounter_path, encounter_data)
            if ok then encounter_data = prepared else print("[RealWeather] Static preparation failed:", tostring(prepared)) end
        end
        perf("PAYLOAD_READY","enemies="..tostring(type(encounter_data)=="table" and type(encounter_data.enemies)=="table" and #encounter_data.enemies or "nil"),"weather="..tostring(type(encounter_data)=="table" and type(encounter_data.rw_battle_visuals)=="table"),"cpu_ms="..math.floor((os.clock()-started_cpu)*1000))
        local result=engine.initiate_encounter(player_id, encounter_path, encounter_data)
        perf("ENGINE_RETURN","wall_seconds="..(os.time()-started_wall),"cpu_ms="..math.floor((os.clock()-started_cpu)*1000),"result_type="..type(result))
        return result
    end
    return dispatch({pid},opts.session,prepare,engine and engine.initiate_encounter and launch_prepared,pid,path,data)
end
function L.initiate_pvp(a,b,opts)
    opts=opts or {}
    if type(a)~="string" or type(b)~="string" or a=="" or b=="" then return false,"Invalid PvP participants." end
    local engine=Async
    if opts.native then engine=Net end
    return dispatch({a,b},opts.session,opts.prepare,engine and engine.initiate_pvp,a,b)
end

function L.set_ready(id,pid,ready)
    local l=lobbies[id]
    if not l or l.state~="open" or not contains(l.players,pid) then return false,"Not a waiting member." end
    if type(ready)~="boolean" then return false,"Ready must be boolean." end
    l.ready[pid]=ready; emit("ready_changed",l,pid,ready); return true
end
function L.set_settings(id,host,settings)
    local l=lobbies[id]
    if not l or l.state~="open" or l.host_id~=host or host==nil then return false,"Only the waiting host can change settings." end
    if type(settings)~="table" then return false,"Settings must be a table." end
    l.settings=copy(settings); l.revision=l.revision+1
    for _,pid in ipairs(l.players) do l.ready[pid]=false end
    emit("settings_changed",l); return true
end
function L.finish(id,reason)
    local l=lobbies[id]; if not l then return false,"Lobby not found." end
    lobbies[id]=nil
    if l.key~=nil and keys[l.activity][l.key]==id then keys[l.activity][l.key]=nil end
    for _,pid in ipairs(l.players) do release(pid,id) end
    for _,pid in ipairs(l.spectators) do release(pid,id) end
    l.state="closed"; emit("closed",l,reason or "finished")
    return true
end
function L.cancel(id,host)
    local l=lobbies[id]
    if not l or l.state~="open" or host==nil or l.host_id~=host then return false,"Only the waiting host can cancel." end
    return L.finish(id,"cancelled")
end
-- The owner may release individual participants after their gameplay cleanup.
-- Active roster already returned by begin() is never mutated by this operation.
detach_lobby_member=function(id,pid,reason)
    local l=lobbies[id]
    local i=index[pid]
    if not l or not i or i.id~=id then return nil,"Player is not registered here." end
    local list=i.role=="player" and l.players or l.spectators
    local n=contains(list,pid)
    if n then table.remove(list,n) end
    release(pid,id); l.ready[pid]=nil
    local old=l.host_id
    if i.role=="player" then
        if l.state=="open" then changed(l) end
        if old==pid then l.host_id=l.players[1] end
    end
    return function()
        if i.role=="player" then
            emit("member_left",l,pid,reason)
            if old~=l.host_id then emit("host_changed",l,l.host_id,old) end
        else emit("spectator_left",l,pid,reason) end
        if l.state=="open" and i.role=="player" and l.cancel_on_leave then L.finish(id,"roster_changed")
        elseif l.state=="open" and not l.persistent and #l.players==0 then L.finish(id,"empty") end
    end
end
function L.leave(id,pid,reason)
    local notify,err=detach_lobby_member(id,pid,reason)
    if not notify then return false,err end
    notify()
    return true
end
function L.set_host(id,host,target)
    local l=lobbies[id]
    if not l or (l.state~="open" and l.state~="active") or not host or l.host_id~=host or not contains(l.players,target) then
        return false,"Host transfer is not permitted."
    end
    if host==target then return true end
    l.host_id=target
    if l.state=="open" then changed(l) end
    emit("host_changed",l,target,host); return true
end
function L.kick(id,host,target,opts)
    local l=lobbies[id]
    local seat=index[target]
    if not l or l.state~="open" or not host or l.host_id~=host or target==host
        or not seat or seat.id~=id then return false,"Kick is not permitted." end
    opts=opts or {}
    if opts.member_token and seat.token~=opts.member_token then return false,"Member changed." end
    local party_notice
    -- A linked ready check may explicitly dismiss the member from its source
    -- party as well. Both indexes are updated before events are published.
    -- Independent lobby kicks never alter social party membership.
    if opts.remove_linked_party and l.party_id and seat.role=="player" then
        local err
        party_notice,err=Party._detach_for_kick(host,target,l.party_id)
        if not party_notice then return false,err end
    end
    local notice,err=detach_lobby_member(id,target,"kicked")
    if not notice then return false,err end
    if party_notice then party_notice() end
    notice()
    return true
end
-- Queue owners may prune unavailable entrants before scheduled starts.
-- Linked ready checks must be resolved by their own consent/timeout policy.
function L.prune_waiting(id)
    local l=lobbies[id]
    if not l or l.state~="open" or l.party_id or l.cancel_on_leave then return {} end
    local removed={}
    for _,ids in ipairs({copy(l.players),copy(l.spectators)}) do
        for _,pid in ipairs(ids) do
            if not L.is_available(pid,{lobby_id=id,area_id=l.area_id}) then
                if L.leave(id,pid,"unavailable") then removed[#removed+1]=pid end
            end
        end
    end
    return removed
end

function L.begin(id,host,opts)
    opts=opts or {}
    local l=lobbies[id]
    if not l or l.state~="open" then return nil,"Lobby is not open." end
    if not opts.system and (not host or host~=l.host_id) then return nil,"Only the host can start." end
    if #l.players<l.min or #l.players>l.max then return nil,"Incorrect player count." end
    if l.party_revision then
        local p=Party.get(l.party_id)
        if not p or p.revision~=l.party_revision or p.leader_id~=l.host_id then return nil,"Party changed; start again." end
    end
    for _,pid in ipairs(l.players) do
        if not L.owns(pid,id,l.activity,"player","open") then return nil,"Player reservation changed." end
        if l.party_id then
            local p=Party.get_for_player(pid)
            if not p or p.id~=l.party_id then return nil,"Linked party changed." end
        end
        if l.require_ready and not l.ready[pid] then return nil,"Waiting for ready players." end
        local ok,err=L.is_available(pid,{lobby_id=id,area_id=l.area_id,check_widget=opts.check_widget})
        if not ok then return nil,err end
    end
    for _,pid in ipairs(l.spectators) do
        if not L.owns(pid,id,l.activity,"spectator","open") then return nil,"Spectator reservation changed." end
        local ok,err=L.is_available(pid,{lobby_id=id,area_id=l.area_id})
        if not ok then return nil,err end
    end
    l.state="launching"; l.deadline=nil
    l.launch_players=copy(l.players)
    local roster=snapshot(l)
    emit("launching",l)
    if lobbies[id]~=l or l.state~="launching" then return nil,"Lobby launch was cancelled." end
    return roster
end
function L.commit(id,instance_id)
    local l=lobbies[id]
    if not l or l.state~="launching" then return false,"Lobby is not launching." end
    -- Async setup may finish after a participant disconnected. A stale launch
    -- snapshot cannot activate a different or incomplete player roster.
    if not l.launch_players or #l.players~=#l.launch_players then return false,"Launch roster changed." end
    for i,pid in ipairs(l.launch_players) do
        if l.players[i]~=pid or not L.owns(pid,id,l.activity,"player","launching") then
            return false,"Launch roster changed."
        end
        local available,err=L.is_available(pid,{lobby_id=id})
        if not available then return false,err end
    end
    l.launch_players=nil
    l.state="active"; l.instance_id=instance_id
    if l.release_key_on_commit and l.key~=nil and keys[l.activity][l.key]==id then keys[l.activity][l.key]=nil end
    emit("started",l)
    if lobbies[id]~=l or l.state~="active" then return false,"Lobby was cancelled during activation." end
    return true
end
function L.rollback(id,reason)
    local l=lobbies[id]
    if not l or l.state~="launching" then return false,"Lobby is not launching." end
    l.state="open"; l.deadline=l.timeout and clock+l.timeout
    l.launch_players=nil
    changed(l); emit("rollback",l,reason); return true
end
function L.on_tick(dt)
    clock=clock+math.max(0,tonumber(dt) or 0)
    local expired={}
    for id,l in pairs(lobbies) do if l.state=="open" and l.deadline and l.deadline<=clock then expired[#expired+1]=id end end
    for _,id in ipairs(expired) do L.finish(id,"timeout") end
end
function L.handle_disconnect(pid)
    local i=index[pid]
    if not i then return end
    local l=lobbies[i.id]
    -- Waiting groups can be updated immediately. Active game code owns its
    -- forfeit/cleanup policy; the index of an offline connection is released.
    if l then L.leave(l.id,pid,"disconnect") end
end
function L.handle_transfer(pid)
    local i=index[pid]; local l=i and lobbies[i.id]
    if l and l.state=="open" and l.area_id and safe("get_player_area",pid)~=l.area_id then L.leave(l.id,pid,"area_changed") end
end
function L.install()
    if installed then return end
    Party.install()
    installed=true
    Net:on("tick",function(e) L.on_tick(e.delta_time) end)
    Net:on("player_disconnect",function(e) L.handle_disconnect(e.player_id) end)
    Net:on("player_area_transfer",function(e) L.handle_transfer(e.player_id) end)
end
return L

end
