-- One ActivityAPI record per party. Only rooms own coordinates, bots and panel IDs.
local L={rooms={}}
local path="scripts/ezlibs-custom/nebulous-liberations/liberations/"
local kinds={["Custom Warp"]=true,["Interact Warp"]=true,["Radius Warp"]=true}
local function trim(v) return tostring(v or ""):match("^%s*(.-)%s*$") end
local function objects(area)
    local out={}
    for _,id in ipairs(Net.list_objects(area)) do
        local obj=Net.get_object_by_id(area,id)
        if obj then out[tostring(id)]=obj end
    end
    for k,o in pairs(require("scripts/ezlibs-scripts/ezcache").cache[area] or {}) do
        out[tostring(o.id or k)]=o
    end
    return out
end
function L.room_only(id)
    local v=Net.get_area_custom_property and Net.get_area_custom_property(id,"Liberation Room Only")
    return v==true or v=="true" or v=="1" or v==1
end
function L.enabled(id)
    return trim(Net.get_area_custom_property and Net.get_area_custom_property(id,"Liberation Areas"))~=""
end
function L.plan(base,versus)
    assert(not L.room_only(base),"Choose the entrance map for this Liberation mission.")
    local raw=trim(Net.get_area_custom_property and Net.get_area_custom_property(base,"Liberation Areas"))
    if raw=="" then return end
    assert(not versus,"Linked Liberation areas currently require cooperative mode.")
    local areas,byName={},{}
    for _,id in ipairs(Net.list_areas()) do
        areas[id]=true
        local name=Net.get_area_name(id)
        if name and not id:match("^liberation_") then
            if byName[name]==nil then byName[name]=id else byName[name]=false end
        end
    end
    local plan={list={},members={}}
    local function add(id)
        if plan.members[id] then return end
        assert(not id:match("^liberation_") and areas[id],"Invalid linked area "..id)
        local m={base=id,objects=objects(id),routes={}}
        plan.list[#plan.list+1]=m;plan.members[id]=m
        local config=false
        for _,o in pairs(m.objects) do if o.type=="Liberation Config" then config=true end end
        assert(config,id.." needs a Liberation Config")
    end
    add(base)
    for item in raw:gmatch("[^,;\n]+") do
        local id=trim(item)
        if id~="" then add(areas[id] and id or assert(byName[id],"Unknown or ambiguous Liberation area "..id)) end
    end
    if #plan.list==1 then return end
    for _,m in ipairs(plan.list) do
        for id,o in pairs(m.objects) do
            local k=o.type or o.class
            local p=o.custom_properties or {}
            if kinds[k] and not (tostring(p["Dont Teleport"]):lower()=="true" or tostring(p["Dont Teleport"])=="1") then
                local target=trim(p["Target Area"])
                local dest=plan.members[target] or (not areas[target] and plan.members[byName[target]])
                local key=trim(p["Target Object"])
                local label=m.base.." #"..id.." → "..target.." #"..key
                assert(dest,"Warp outside Liberation Areas: "..label)
                assert(dest.objects[key],"Missing warp landing: "..label)
                local radius=tonumber(p["Activation Radius"])
                if k=="Radius Warp" then assert(radius and radius>0,"Invalid radius: "..label) end
                m.routes[id]={kind=k,object=o,dest=dest,landing=dest.objects[key],radius=radius}
            end
        end
    end
    local seen={}
    local function visit(m)
        if seen[m] then return end
        seen[m]=true
        for _,r in pairs(m.routes) do visit(r.dest) end
    end
    visit(plan.list[1])
    for _,m in ipairs(plan.list) do assert(seen[m],"No warp from mission entrance to "..m.base) end
    return plan
end
function L.attach(root,plan,build)
    if not plan then return end
    local g={root=root,list={root},byId={[root.area_id]=root},pending={},inside={},guard={},phase=1}
    root.linked=g
    plan.list[1].room=root
    local taken={}
    for _,id in ipairs(Net.list_areas()) do taken[id]=true end
    for i=2,#plan.list do
        local m=plan.list[i]
        local id=root.area_id.."__room_"..i
        while taken[id] do id=id.."_" end
        assert(Net.clone_area(m.base,id)~=false,"Cannot clone "..m.base)
        g.partial=id
        local room=build(m.base,id)
        g.partial=nil
        m.room=room;g.list[i]=room;g.byId[id]=room;room.linked=g
        room.players={};room.lobby_id=root.lobby_id
        room.begin_started=true;room.return_destination=root.return_destination
        room.MAX_ORDER_POINTS=root.MAX_ORDER_POINTS;room.order_points=root.order_points
    end
    local bosses=0
    for _,room in ipairs(g.list) do bosses=bosses+#room.boss_definitions end
    assert(bosses>0,"A linked mission needs a boss in at least one area.")
    root.pending_exit_transfers={}
    for _,m in ipairs(plan.list) do
        local room=m.room
        room.pending_exit_transfers=root.pending_exit_transfers
        room.routes=m.routes
        L.rooms[room.area_id]=room
        for _,route in pairs(room.routes) do
            route.to=route.dest.room;route.dest=nil
        end
    end
end
function L.members(m)
    if not m.linked then return m:get_players() end
    local out={}
    for _,room in ipairs(m.linked.list) do
        for _,p in ipairs(room.players) do out[#out+1]=p end
    end
    return out
end
function L.contains(m,id)
    return m.area_id==id or (m.linked and m.linked.byId[id]~=nil)
end
function L.points(m,value)
    for _,r in ipairs(m.linked and m.linked.list or {m}) do
        r.order_points=value
        for id,gauge in pairs(r.points_gauges) do if id~=r.commander_id then gauge:set_value(value) end end
    end
end
function L.cleared(g)
    for _,r in ipairs(g.list) do
        for _,d in ipairs(r.boss_definitions) do if not d.defeated then return false end end
    end
    return true
end
function L.detach(m,id)
    if not m.linked then return end
    local g=m.linked
    g.pending[id]=nil;g.inside[id]=nil;g.guard[id]=nil
end
local function overlaps(r,x,y,z)
    local o=r.object
    return math.floor(z)==math.floor(o.z) and (x-o.x)^2+(y-o.y)^2<=r.radius^2
end
function L.arrived(m,p,pos)
    local g=m.linked
    local id=p.id
    local dest=g.byId[Net.get_player_area(id)]
    local s=m.player_sessions[id]
    if not dest or not s then return end
    local pending=g.pending[id]
    if dest==m and not pending then return end
    if pending and dest~=pending.to then return end
    local assets=require(path.."preloader")
    if dest~=m then assets.forget_player(m.area_id,id) end
    assets.prepare_player(dest.area_id,id)
    L.detach(m,id)
    if pending then g.guard[id]={key=tostring(pending.landing.id),x=pos.x,y=pos.y} end
    local set={}
    g.inside[id]=set
    for key,r in pairs(dest.routes) do
        if r.kind=="Radius Warp" and overlaps(r,pos.x,pos.y,pos.z) then set[key]=true end
    end
    if m==dest then return end
    if s.completed_turn then m.ready_count=math.max(0,m.ready_count-1);dest.ready_count=dest.ready_count+1 end
    local hp=require(path.."hp_indicators")
    hp.remove_player(m,id)
    m.combat:remove(s)
    for i,v in ipairs(m.players) do if v.id==id then table.remove(m.players,i);break end end
    m.player_sessions[id]=nil
    dest.players[#dest.players+1]=p;dest.player_sessions[id]=s
    dest.points_gauges[id]=m.points_gauges[id];m.points_gauges[id]=nil
    p.activity=dest;s.instance=dest;s.shadowsteps={};s.shadow_intent=nil
    s.selection=require(path.."player_selection"):new(dest,id)
    dest.combat:register(s,{team="liberators",role="liberator",owner_id=id,controller_id=id})
    require(path.."panel_flicker").preload(dest)
    hp.enter_room(dest,p)
    if dest.points_gauges[id] then
        dest.points_gauges[id]:hide()
        dest.points_gauges[id]:show()
    end
    s:emote_state()
end
function L.use(m,id,key,kind)
    key=tostring(key)
    local g=m.linked
    local r=m.routes[key]
    if not r or r.kind~=kind then return false end
    local s=m.player_sessions[id]
    if g.pending[id] or g.busy or g.done or g.root.party_cleanup_requested or m.updating or m.phase_banner
        or not s or not s:is_active() or s.completed_turn or s.health<=0 or s.is_trapped
        or s.player:is_battling() or Net.is_player_in_widget(id) then return true end
    if kind=="Custom Warp" and g.guard[id] and g.guard[id].key==key then return true end
    local pc=require("scripts/player-interface/main")
    if pc.get_active(id) or pc.is_free_camera_active(id) or pc.has_capture(id,"ezwarps") or pc.has_capture(id,"liberation:intro") or pc.has_capture(id,"liberation:turn") then return true end
    local assets=require(path.."preloader")
    if r.to~=m then assets.forget_player(r.to.area_id,id) end
    assets.prepare_player(r.to.area_id,id)
    local token={to=r.to,landing=r.landing,time=0}
    g.pending[id]=token
    s.selection:clear()
    for _,obj in ipairs(s.shadowsteps) do Net.include_object_for_player(id,obj) end
    s.shadowsteps={};s.shadow_intent=nil
    local function active()
        return g.pending[id]==token and not g.root.party_cleanup_requested and not g.done
            and Net.is_player(id) and Net.get_player_area(id)==m.area_id
    end
    local function fail()
        if g.pending[id]==token then
            g.pending[id]=nil
            if r.to~=m then assets.forget_player(r.to.area_id,id) end
        end
    end
    local ok,err=pcall(require("scripts/ezlibs-scripts/ezwarps/main").linked_warp,id,r.object,r.to.area_id,r.landing,active,fail)
    if not ok then fail();print("[Liberation] linked warp failed",err) end
    return true
end
function L.move(m,id,x,y,z)
    local g=m.linked
    if g.pending[id] or not m.player_sessions[id] then return end
    local guard=g.guard[id]
    if guard and (guard.x-x)^2+(guard.y-y)^2>=1 then g.guard[id]=nil end
    local set=g.inside[id] or {};g.inside[id]=set
    for k,r in pairs(m.routes) do
        if r.kind=="Radius Warp" then
            local inside=overlaps(r,x,y,z)
            local entered=inside and not set[k]
            set[k]=inside
            if entered then L.use(m,id,k,r.kind);return end
        end
    end
end
-- The group barrier releases the party only when every occupied room finishes.
function L.tick(root,dt,enemy)
    local g=root.linked
    if not g then root:on_tick(dt);return end
    if g.done then return end
    for id,t in pairs(g.pending) do
        t.time=t.time+dt
        if t.time>=15 then
            local s=root
            for _,r in ipairs(g.list) do if r.player_sessions[id] then s=r;break end end
            if Net.is_player(id) and Net.get_player_area(id)==t.to.area_id and s.player_sessions[id] then
                local p=s.player_sessions[id].player
                local pos=Net.get_player_position(id)
                p.x,p.y,p.z=pos.x,pos.y,pos.z
                L.arrived(s,p,pos)
            else g.pending[id]=nil end
        end
    end
    if g.busy then
        for _,r in ipairs(g.list) do if r.updating then return end end
        -- Wait for the slowest occupied room before announcing the new turn.
        if not g.announcing then
            g.announcing=0
            local banner=require(path.."phase_banner")
            for _,r in ipairs(g.list) do
                if #r.players>0 then
                    g.announcing=g.announcing+1
                    Async.promisify(coroutine.create(function()
                        banner.wait(r,banner.liberation,g.phase+1)
                        g.announcing=g.announcing-1
                    end))
                end
            end
        end
        if g.announcing>0 then return end
        g.announcing=nil
        g.phase=g.phase+1
        for _,r in ipairs(g.list) do
            r.phase=g.phase
            for _,s in pairs(r.player_sessions) do s:give_turn() end
        end
        g.busy=false
        return
    end
    local count,alive,ready=0,0,true
    for _,r in ipairs(g.list) do
        if #r.players>0 then
            r:on_tick(dt)
            count=count+#r.players
            if r.updating or not r.begin_started or r.phase_banner or r.ready_count~=#r.players then ready=false end
            for _,s in pairs(r.player_sessions) do if s.health>0 then alive=alive+1 end end
        end
    end
    if not ready or count==0 or next(g.pending) then return end
    g.busy=true;g.allDown=alive==0
    local weather=require("scripts/ezlibs-custom/nebulous-liberations/liberations/mission_weather")
    for _,r in ipairs(g.list) do weather.end_player_phase(r) end
    if g.allDown then g.done=true end
    for _,r in ipairs(g.list) do
        if #r.players>0 then r.ready_count=0;enemy(r) end
    end
end
return L
