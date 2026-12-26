if Net then require("scripts/diagnostics/printer") end
local Config = require("scripts/indy-trains/config")
local position = require("scripts/indy-trains/alignment").position
local assets = "/server/assets/indy-trains/"
local prog = assets.."conductor-prog"
local function warn(msg) print("[trains] "..tostring(msg)) end
local areas,stations,cargo = Config.load(warn)
local Tracks=require("scripts/indy-trains/tracks")
Tracks.index(areas)
local clearing={}
local previews={}
local UI=require("scripts/indy-trains/interface")
local conductors,trips,servers = {},{},{}
local function async(fn) return Async.promisify(coroutine.create(fn)) end

local function frame(p,state,seconds,ease)
    return {duration=seconds,properties={
        {property="Animation",value=state},
        {property="X",value=p.x,ease=ease or "Linear"},
        {property="Y",value=p.y,ease=ease or "Linear"},
        {property="Z",value=p.z,ease=ease or "Linear"}
    }}
end

local function spawn(t,role,point,avatar)
    local p = position(t,role,point)
    local stem = assets..t.color..(role=="Engine" and "_train" or "_car")
    local texture,animation = stem..".png",stem..".animation"
    if avatar then
        texture,animation=avatar.texture_path,avatar.animation_path
    elseif role=="Driver" then
        texture = t.properties["Driver Texture"] or prog..".png"
        animation = t.properties["Driver Animation"] or prog..".animation"
    elseif role=="Pedestal" or role=="Lightpath" then
        texture = assets..role:lower()..".png"
        animation = assets..role:lower().."_"..t.color..".animation"
    end
    t.bots[role] = assert(Net.create_bot({
        name="",area_id=t.area,texture_path=texture,animation_path=animation,
        x=p.x,y=p.y,z=p.z,solid=false,warp_in=false,animation="IDLE_"..(role=="Exit" and t.profile.leave or t.dir)
    }),"unable to spawn "..role)
end

local function create(t,point)
    point=point or t.start
    t.bots={}
    for _,role in ipairs({"Driver","Car","Engine"}) do spawn(t,role,point) end
    for i=2,t.cars do spawn(t,i,point) end
    if not t.cargo and t.profile.Pedestal then spawn(t,"Pedestal",point) end
end

local function remove(t,role)
    local id = t.bots[role]
    if id then
        local ok,err = pcall(Net.remove_bot,id,false)
        if not ok then warn(err) end
        t.bots[role]=nil
    end
end

local function release(t,trip)
    if t and t.owner==trip then
        for role in pairs(t.bots or {}) do remove(t,role) end
        t.owner=nil
    end
end

local function move(t,from,to,duration,ease,pid)
    local function frames(role)
        return {frame(position(t,role,from),"IDLE_"..t.dir,0),
                frame(position(t,role,to),"IDLE_"..t.dir,duration,ease)}
    end
    for role,id in pairs(t.bots) do
        if role~="Lightpath" then Net.animate_bot_properties(id,frames(role)) end
    end
    if pid then Net.animate_player_properties(pid,frames("Passenger")) end
end
local function snap(t,point)
    for role,id in pairs(t.bots) do
        if role~="Lightpath" then
            local p=position(t,role,point)
            Net.move_bot(id,p.x,p.y,p.z)
        end
    end
end

local function finish(q,disconnected)
    if trips[q.pid]~=q then return end
    trips[q.pid]=nil
    release(q.source,q)
    release(q.dest,q)
    UI.restore(q,disconnected)
end

-- A delayed coroutine must never act on a newer trip for the same player.
local cancelled={}
local function wait(q,phase,seconds)
    q.phase=phase
    q.watch=seconds+10
    Async.await(Async.sleep(seconds))
    if trips[q.pid]~=q or (Net.is_player and not Net.is_player(q.pid)) then
        error(cancelled)
    end
    if not UI.owns(q) or q.track.owner~=q or Net.get_player_area(q.pid)~=q.track.area then
        finish(q)
        error(cancelled)
    end
    q.watch=nil
end
-- A rejected transfer can leave the Navi at an off-map track endpoint.
-- Only reposition a rider still in the affected area and under our control.
local function abort(q)
    if trips[q.pid]~=q then return end
    if (UI.owns(q) or q.landed) and q.recovery then
        local ok,area=pcall(Net.get_player_area,q.pid)
        local t=q.recovery
        if ok and area==t.area then
            pcall(Net.animate_player_properties,q.pid,{frame(t.exit,"IDLE_"..t.profile.leave,0)})
        end
    end
    finish(q)
end
local function run(q,fn)
    async(function()
        if trips[q.pid]~=q then return end
        local ok,err=pcall(fn,q)
        if not ok then
            if err~=cancelled then warn(err) end
            if err==cancelled then finish(q,true) else abort(q) end
        end
    end)
end
local function sound(q,name) Net.play_sound_for_player(q.pid,assets.."train_"..name..".ogg") end
local function interrupted(q)
    if trips[q.pid]~=q then return end
    if not Net.is_player or Net.is_player(q.pid) then
        q.landed=true
        abort(q)
    else
        finish(q,true)
    end
end

-- Every moving part and the seated passenger use the same two frames.
-- Keep boarding and disembarking delays tied to the frames actually sent.
local function walk_frames(q,phase,frames,settle)
    local seconds=settle
    for _,f in ipairs(frames) do seconds=seconds+f.duration end
    Net.animate_player_properties(q.pid,frames)
    wait(q,phase,seconds)
end

local function approach(q,t,aboard)
    if not aboard then Net.animate_player(q.pid,"IDLE_"..t.profile.board,true) end
    create(t)
    wait(q,"spawn",.1)
    move(t,t.start,t.stop,t.first,"Out",aboard and q.pid)
    wait(q,"approach",t.first+1)
    snap(t,t.stop)
    spawn(t,"Lightpath",t.stop)
    sound(q,"jingle")
end

-- Once the rider is on the platform the departing train belongs to
-- the track. Leaving the area or disconnecting must not erase it.
local function clear_platform(q,t)
    local token={remaining=t.last+1}
    t.owner=token
    clearing[t]=token
    trips[q.pid]=nil
    local function done()
        if clearing[t]~=token then return end
        clearing[t]=nil
        release(t,token)
    end
    local ok,err=pcall(function()
        move(t,t.stop,t.finish,t.last,"In")
        Async.await(Async.sleep(t.last+.5))
    end)
    if not ok then warn(err) end
    done()
end

local function arrive(q)
    local t=q.dest
    UI.begin(q,interrupted)
    UI.fade(q,255,0)
    assert(q.camera:follow_player())
    sound(q,"arrive_short")
    UI.fade(q,0,2)
    approach(q,t,true)
    wait(q,"exit signal",.5)
    local walk="WALK_"..t.profile.leave
    walk_frames(q,"disembark",{
        frame(position(t,"Passenger",t.stop),walk,0),
        frame(t.exit,walk,1),frame(t.exit,"IDLE_"..t.profile.leave,0)
    },.5)
    sound(q,"away")
    remove(t,"Lightpath")
    UI.restore(q)
    clear_platform(q,t)
end

local function transfer(q)
    local t=q.dest
    local p=position(t,"Passenger",t.start)
    q.phase="transfer"
    q.pending=30
    local result=Net.transfer_player(q.pid,t.area,false,p.x,p.y,p.z,t.profile.direction)
    assert(result~=false,"transfer failed to "..t.area)
end

local function depart(q)
    local t=q.source
    q.track=t
    UI.begin(q,interrupted)
    local freight=math.max(Tracks.freight(t),Tracks.freight(q.dest))
    if freight>0 then
        q.phase="freight"
        q.watch=freight+10
        -- Tick completes the cargo pass and removes its bots before resuming.
        q.waiting=true
        return
    end
    sound(q,"arrive")
    approach(q,t,false)
    wait(q,"boarding signal",1.5)
    sound(q,"depart")
    q.recovery=t
    local walk="WALK_"..t.profile.board
    local seat=position(t,"Passenger",t.stop)
    local frames={frame(Net.get_player_position(q.pid),walk,0)}
    if t.boarding then frames[#frames+1]=frame(t.boarding,walk,.5) end
    frames[#frames+1]=frame(seat,walk,1)
    frames[#frames+1]=frame(seat,"IDLE_"..t.dir,0)
    walk_frames(q,"board",frames,.25)
    remove(t,"Lightpath")
    wait(q,"close boarding",.25)
    move(t,t.stop,t.finish,t.last,"In",q.pid)
    wait(q,"departure",t.last*2/3)
    local p=Net.get_player_position(q.pid)
    UI.fade(q,255,t.last/3)
    assert(q.camera:slide_to(p.x,p.y,p.z,t.last/3))
    wait(q,"fade",t.last/3)
    snap(t,t.finish)
    if q.dest==t then
        for role in pairs(t.bots) do remove(t,role) end
    else
        release(t,q)
    end
    if q.dest then
        transfer(q)
    else
        local r=q.route
        q.phase="remote transfer"
        q.pending=30
        assert(Net.transfer_server(q.pid,r.host,r.port,false,"trains__"..r.area.."__"..r.train)~=false,
            "server transfer failed")
    end
end

local function handle_arrival(e)
    local q=trips[e.player_id]
    if not q or not q.pending or not q.dest then return end
    if Net.get_player_area(q.pid)~=q.dest.area then finish(q) return end
    q.pending=nil
    q.track=q.dest
    q.recovery=q.dest
    q.landed=true
    run(q,arrive)
end
Net:on("player_join",handle_arrival)
Net:on("player_area_transfer",function(e)
    if previews[e.player_id] then previews[e.player_id].close() end
    local q=trips[e.player_id]
    if q and not q.pending then
        if not q.dest or q.recovery~=q.dest or Net.get_player_area(q.pid)~=q.dest.area then finish(q) end
    else
        handle_arrival(e)
    end
end)
Net:on("player_request",function(e)
    local area,key=tostring(e.data):match("^trains__(.-)__(.+)$")
    local t=areas[area] and areas[area][key]
    if not t or t.cargo or trips[e.player_id] then return end
    local q={pid=e.player_id,dest=t}
    if Tracks.freight(t)>0 or not Tracks.reserve(q) then
        -- Remote servers cannot share reservations. Use the validated
        -- landing point if the incoming train would overlap another train.
        local p=t.exit
        local ok,result=pcall(Net.transfer_player,q.pid,t.area,false,p.x,p.y,p.z,t.profile.direction)
        if not ok or result==false then warn("remote platform unavailable: "..t.area) end
        return
    end
    trips[q.pid]=q
    local ok,err=pcall(transfer,q)
    if not ok then warn(err) finish(q) end
end)
Net:on("player_disconnect",function(e)
    if previews[e.player_id] then previews[e.player_id].close() end
    local q=trips[e.player_id]
    if q then finish(q,true) end
end)

local function nonempty(v)
    if v and v~="" then return v end
end
local function routes(s,p)
    local list={}
    local i=1
    while p[i.." Area"] and p[i.." Area"]~="" do
        local value=p[i.." Area"]
        local r={kind=(nonempty(p[i.." Type"]) or "area"):lower(),title=nonempty(p[i.." Name"]) or value,value=value}
        local valid=true
        if r.kind=="area" then
            local key=nonempty(p[i.." Train"]) or s.key
            r.dest=areas[value] and areas[value][key]
            valid=r.dest and not r.dest.cargo
        elseif r.kind=="server" then
            r.host,r.port,r.area,r.train=value:match("^([^,]+):(%d+),([^,]+),([^,]+)$")
            r.port=tonumber(r.port)
            valid=r.port and r.port>0 and r.port<=65535
            if valid then
                local key=r.host..":"..r.port
                servers[key]=servers[key] or {host=r.host,port=r.port}
                r.server=servers[key]
            end
        else valid=r.kind=="message" or r.kind=="label" end
        if valid then list[#list+1]=r
        else warn(s.area.." "..s.key.." skipped destination "..i.." ("..tostring(value)..")") end
        i=i+1
    end
    return list
end
local function station(s)
    local o=s.obj
    local p=o.custom_properties
    local t=areas[s.area][s.key]
    assert(t and not t.cargo,"missing passenger train "..s.key)
    s.train=t
    s.routes=routes(s,p)
    assert(#s.routes>0 or t.calibrate,"no valid destinations")
    s.mug=p["Mug Texture"] or p.Mug or prog.."-mug.png"
    s.anim=p["Mug Animation"] or prog.."-mug.animation"
    local facing=(t.dir=="DR" or t.dir=="UL") and "DR" or "DL"
    local id=assert(Net.create_bot({name="",area_id=s.area,texture_path=p.Texture or prog..".png",
        animation_path=p.Animation or prog..".animation",x=o.x,y=o.y,z=o.z,
        animation="IDLE_"..facing,solid=true,warp_in=false}))
    conductors[id]=s
end
for _,s in ipairs(stations) do
    local ok,err=pcall(station,s)
    if not ok then warn(s.area.." conductor #"..s.obj.id.." "..err) end
    Net.remove_object(s.area,tostring(s.obj.id))
end

local Calibration=require("scripts/indy-trains/calibration")
local function preview(pid,t)
    local token={source=t}
    if previews[pid] or not t.calibrate or Tracks.freight(t)>0 or not Tracks.reserve(token) then return end
    local function cleanup()
        if previews[pid]~=token then return end
        previews[pid]=nil
        release(t,token)
    end
    previews[pid]=token
    local ok,err=pcall(Calibration.open,pid,t,token,create,spawn,remove,cleanup)
    if not ok then
        warn(err)
        if token.close then token.close() else cleanup() end
    end
end

Net:on("actor_interaction",function(e)
    local s,pid=conductors[e.actor_id],e.player_id
    if e.button~=0 or not s then return end
    local function available()
        return not trips[pid] and (not Net.is_player or Net.is_player(pid))
            and Net.get_player_area(pid)==s.area
    end
    UI.open(pid,s,available,function(route)
        if route.calibration then return preview(pid,s.train) end
        local q={pid=pid,source=s.train,dest=route.dest,route=route}
        if not Tracks.reserve(q) then return end
        trips[pid]=q
        local ok,err=pcall(function()
            UI.begin(q,interrupted)
            run(q,depart)
        end)
        if not ok then warn(err) abort(q) end
    end)
end)

local function poll(server)
    if server.polling then return end
    server.polling=true
    async(function()
        local ok,result=pcall(function() return Async.await(Async.poll_server(server.host,server.port)) end)
        server.online=ok and result~=nil and result~=false
        server.polling=nil
    end)
end
-- Uncontested cargo keeps its bots. Shared rails clear between passes.
-- Completed passes go behind waiting trains, independent of tick frequency.
local function update_cargo(dt)
    local completed
    for i=#cargo,1,-1 do
        local t=cargo[i]
        if t.remaining then
            t.remaining=t.remaining-dt
            if t.remaining<=0 then
                t.remaining=nil
                if #t.crossings>0 then
                    release(t,nil)
                    completed=completed or {}
                    completed[#completed+1]=table.remove(cargo,i)
                end
            end
        end
    end
    if completed then
        for i=#completed,1,-1 do cargo[#cargo+1]=completed[i] end
    end
    for _,t in ipairs(cargo) do
        if not t.disabled and not t.remaining and not Tracks.busy(t) and Tracks.freight(t)==0 then
            local ok,err=pcall(function()
                if not t.bots or not next(t.bots) then create(t) end
                move(t,t.start,t.finish,t.duration,"Linear")
                t.remaining=t.duration
            end)
            if not ok then
                warn(err)
                release(t,nil)
                t.disabled=true
            end
        end
    end
end
local timer=0
Net:on("tick",function(e)
    timer=timer-e.delta_time
    if timer<=0 then
        for _,server in pairs(servers) do poll(server) end
        timer=60
    end
    for pid,token in pairs(previews) do
        token.idle=token.idle+e.delta_time
        if token.idle>=120 or not token.valid() then token.close() end
    end
    update_cargo(e.delta_time)
    for t,token in pairs(clearing) do
        token.remaining=token.remaining-e.delta_time
        if token.remaining<=0 then
            clearing[t]=nil
            release(t,token)
        end
    end
    for _,q in pairs(trips) do
        if q.pending then
            q.pending=q.pending-e.delta_time
            if q.pending<=0 then
                if q.dest and Net.is_player and Net.is_player(q.pid)
                        and Net.get_player_area(q.pid)==q.dest.area then
                    q.recovery=q.dest
                    q.landed=true
                end
                warn(q.phase.." timed out")
                abort(q)
            end
        elseif q.watch then
            q.watch=q.watch-e.delta_time
            if q.watch<=0 then
                warn(q.phase.." timed out")
                abort(q)
            elseif q.waiting and Tracks.freight(q.source)==0 and Tracks.freight(q.dest)==0 then
                q.waiting,q.watch=nil,nil
                if Net.get_player_area(q.pid)==q.source.area then run(q,depart) else finish(q) end
            end
        end
    end
end)
