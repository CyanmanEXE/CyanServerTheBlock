return function(services)
-- Server-wide social parties. Membership is independent of game sessions.
local Emitter = require("scripts/activityAPI/internal/emitter")
local P = {DEFAULT_MAX_MEMBERS=4, DEFAULT_INVITE_SECONDS=30, DEFAULT_RECONNECT_SECONDS=60}
P.events = Emitter.new():set_error_handler(function(err) print("[ezparty] listener failed: "..tostring(err)) end)
local parties, by_player, by_secret, invites, invite_pairs = {}, {}, {}, {}, {}
local serial, clock, installed = 0, 0, false
local reconnect_pending = {}
-- Keep the index private to the party service across all activities.
local codes={}
local function assign_code(p,rotate)
    if p.code and not rotate then return true end
    local start=math.random(0,9999)
    for offset=0,9999 do
        local code=string.format("%04d",(start+offset)%10000)
        if not codes[code] then
            if p.code then codes[p.code]=nil end
            codes[code]=p
            p.code=code
            return true
        end
    end
    return false,"No private codes available."
end
local function release_code(p)
    if p.code then codes[p.code]=nil;p.code=nil end
end
local function id(prefix) serial=serial+1; return prefix..serial end
local function copy_members(p)
    local a={}
    for _,m in ipairs(p.members) do a[#a+1]={player_id=m.player_id, online=m.online, slot=m.slot} end
    return a
end
local function snapshot(p)
    if not p then return nil end
    return {id=p.id,leader_id=p.leader_id,visibility=p.visibility,max_members=p.max_members,
        activity=p.activity,mission_area_id=p.mission_area_id,revision=p.revision,members=copy_members(p)}
end
local function safe_net(name,...)
    if not Net or type(Net[name])~="function" then return nil end
    local ok,v=pcall(Net[name],...)
    if ok then return v end
end
local function live(pid)
    return type(pid)=="string" and pid~="" and safe_net("is_player",pid)==true
end
local function secret(pid)
    local s=safe_net("get_player_secret",pid)
    if type(s)=="string" and s~="" then return s end
end
local function member(p,pid)
    for i,m in ipairs(p.members) do if m.player_id==pid then return m,i end end
end
local function emit(event,p,...)
    P.events:emit(event,p.id,snapshot(p),...)
end
local function cancel_invite(i,reason)
    if not invites[i.id] then return end
    invites[i.id]=nil
    local row=invite_pairs[i.from]
    if row then row[i.to]=nil; if next(row)==nil then invite_pairs[i.from]=nil end end
    P.events:emit("invite_removed",i.id,reason,i.from,i.to)
end
local function cancel_where(predicate,reason)
    local list={}
    for _,i in pairs(invites) do if predicate(i) then list[#list+1]=i end end
    for _,i in ipairs(list) do cancel_invite(i,reason) end
end
local function invite_view(i)
    return i and {id=i.id,party_id=i.party_id,from=i.from,to=i.to,expires_in=math.max(0,i.expires-clock),area_id=i.area_id,
        recruitment_region_id=i.recruitment_region_id} or nil
end
local function attach(p,pid,s)
    p.next_slot=p.next_slot+1
    local m={player_id=pid,online=true,secret=s,slot=p.next_slot}
    p.members[#p.members+1]=m
    by_player[pid]=p.id
    if s then by_secret[s]=p.id end
    p.revision=p.revision+1
    return m
end
local function elect(p)
    local old=p.leader_id
    local current=old and member(p,old)
    if current and current.online then return nil end
    p.leader_id=nil
    for _,m in ipairs(p.members) do if m.online then p.leader_id=m.player_id; break end end
    return old~=p.leader_id,old
end
local function detach_member(p,pid,reason)
    local m,index=member(p,pid)
    if not m then return nil,"Not a member." end
    table.remove(p.members,index)
    by_player[pid]=nil; if m.secret then by_secret[m.secret]=nil end
    p.revision=p.revision+1
    local changed,old=elect(p)
    local disbanded=#p.members==0
    if disbanded then release_code(p);parties[p.id]=nil end
    return function()
        cancel_where(function(i) return i.from==pid or i.to==pid or (disbanded and i.party_id==p.id) end,reason)
        emit("member_left",p,pid,reason)
        if changed then emit("leader_changed",p,p.leader_id,old) end
        if disbanded then emit("disbanded",p,reason) end
    end
end
local function remove_member(p,pid,reason)
    local notify,err=detach_member(p,pid,reason)
    if not notify then return false,err end
    notify()
    return true
end
-- A player's current seat may be replaced only by a different activity tag.
-- The private identity must belong to this exact member, not another connection.
function P._identity_available(pid)
    local s=secret(pid)
    if not s or not by_secret[s] then return true end
    local p=parties[by_player[pid]]
    local m=p and member(p,pid)
    return m~=nil and m.secret==s and by_secret[s]==p.id
end
local function lobby_service() return services.lobby end
local function entering(pid,activity,opts)
    if not live(pid) then return false,"Player is not connected." end
    local old=parties[by_player[pid]]
    if old and old.activity==activity then return false,"Leave your current party first." end
    local s=secret(pid)
    local available,why=lobby_service().can_enter(pid,activity,opts)
    if not available then return false,why end
    return true,s,old
end
function P.can_enter_activity(pid,activity,opts)
    if type(activity)~="string" or activity=="" then return false,"Invalid party activity." end
    local ok,reason=entering(pid,activity,opts)
    if not ok then return false,reason end
    return true
end
-- Used after a separate activity lobby has successfully admitted the player.
-- A linked generic social party is preserved by the lobby caller.
-- Internal transactional helper: detach now, publish after both services
-- have committed their indexes. No gameplay teardown is performed here.
function P._detach_for_activity(pid,activity,linked_party_id)
    local p=parties[by_player[pid]]
    if p and p.activity~=activity and p.id~=linked_party_id then
        return detach_member(p,pid,"activity_switched")
    end
end
function P.get(party_id) return snapshot(parties[party_id]) end
function P.list(visibility, activity)
    local result={}
    for _,p in pairs(parties) do if (not visibility or p.visibility==visibility) and (not activity or p.activity==activity) then result[#result+1]=snapshot(p) end end
    table.sort(result,function(a,b) return a.id<b.id end)
    return result
end
-- General snapshots, event payloads and invitation previews omit the code.
function P.get_for_player(pid)
    local p=parties[by_player[pid]]
    if not p then return nil end
    local result=snapshot(p)
    result.invite_code=p.code
    return result
end
function P.get_members(party_id) local p=parties[party_id]; return p and copy_members(p) or {} end
function P.is_leader(pid)
    local p=parties[by_player[pid]]
    return p~=nil and p.leader_id==pid
end
function P.same_party(a,b) return by_player[a]~=nil and by_player[a]==by_player[b] end
function P.create(leader,opts)
    opts=opts or {}
    if not live(leader) then return nil,"Player is not connected." end
    local max=opts.max_members or P.DEFAULT_MAX_MEMBERS
    if type(max)~="number" or max<1 or max>64 or max%1~=0 then return nil,"Invalid party capacity." end
    local visibility=opts.visibility or "private"
    if visibility~="private" and visibility~="public" then return nil,"Invalid party visibility." end
    local grace=opts.reconnect_seconds
    if grace==nil then grace=P.DEFAULT_RECONNECT_SECONDS end
    if type(grace)~="number" or grace<0 or grace>600 then return nil,"Invalid reconnect duration." end
    local activity=opts.activity or "social"
    local mission=opts.mission_area_id
    if type(activity)~="string" or activity=="" or (mission~=nil and (activity~="nebulous-liberations" or type(mission)~="string" or mission=="")) then return nil,"Invalid party activity or mission." end
    local ok,s,old=entering(leader,activity); if not ok then return nil,s end
    local p={activity=activity,mission_area_id=mission,id=id("party_"),leader_id=leader,max_members=max,visibility=visibility,
        reconnect_seconds=grace,members={},revision=0,next_slot=0}
    if visibility=="private" then
        local assigned,err=assign_code(p)
        if not assigned then return nil,err end
    end
    local notify=old and detach_member(old,leader,"activity_switched")
    parties[p.id]=p
    attach(p,leader,s)
    local lobby_notice=lobby_service()._detach_waiting_for_activity(leader,activity)
    if lobby_notice then lobby_notice() end
    if notify then notify() end
    emit("created",p)
    return snapshot(p)
end
function P.set_visibility(leader,visibility)
    local p=parties[by_player[leader]]
    if not p or p.leader_id~=leader then return false,"Only the leader can change visibility." end
    if visibility~="private" and visibility~="public" then return false,"Invalid visibility." end
    if visibility=="private" then
        local assigned,err=assign_code(p)
        if not assigned then return false,err end
    else
        release_code(p)
    end
    p.visibility=visibility
    emit("updated",p)
    return true
end
local function can_enter(p,pid)
    if #p.members>=p.max_members then return nil,"Party is full." end
    if not p.leader_id or not live(p.leader_id) then return nil,"Party has no online leader." end
    for _,m in ipairs(p.members) do
        if m.online then
            local ok,why=lobby_service().is_available(m.player_id)
            if not ok then return nil,why end
        end
    end
    return entering(pid,p.activity)
end
local function join(p,pid,s,old,accepted)
    local notify=old and detach_member(old,pid,"activity_switched")
    attach(p,pid,s)
    local lobby_notice=lobby_service()._detach_waiting_for_activity(pid,p.activity)
    if lobby_notice then lobby_notice() end
    if accepted then cancel_invite(accepted,"accepted") end
    if notify then notify() end
    cancel_where(function(i) return i.to==pid or i.from==pid end,"joined")
    emit("member_joined",p,pid)
    return snapshot(p)
end
function P.join(pid,party_id)
    local p=parties[party_id]
    if not p or p.visibility~="public" then return nil,"Party is not public." end
    local ok,s,old=can_enter(p,pid); if not ok then return nil,s end
    return join(p,pid,s,old)
end
function P.join_by_code(pid,code,eligible)
    if type(code)~="string" or not code:match("^%d%d%d%d$") then return nil,"Enter four digits." end
    local p=codes[code]
    if not p or (eligible and not eligible(snapshot(p))) or codes[code]~=p then
        return nil,"Invalid or unavailable code"
    end
    local ok,s,old=can_enter(p,pid)
    if not ok then return nil,s end
    return join(p,pid,s,old)
end
function P.invite(from,to,opts)
    opts=opts or {}
    if from==to or not live(from) or not live(to) then return nil,"Invalid players." end
    local p=parties[by_player[from]]
    local requested=opts.party_options and opts.party_options.activity
    local activity=requested or (p and p.activity) or "social"
    if p and p.activity~=activity then p=nil end
    if p and p.leader_id~=from then return nil,"Only the leader can recruit." end
    if p then
        for _,m in ipairs(p.members) do
            if m.online then
                local ok,why=lobby_service().is_available(m.player_id)
                if not ok then return nil,why end
            end
        end
    end
    local allowed,why=P.can_enter_activity(to,activity)
    if not allowed then return nil,why end
    if p and #p.members>=p.max_members then return nil,"Party is full." end
    local duration=opts.seconds or P.DEFAULT_INVITE_SECONDS
    if type(duration)~="number" or duration<=0 or duration>600 then return nil,"Invalid invitation duration." end
    if opts.area_id and (safe_net("get_player_area",from)~=opts.area_id or safe_net("get_player_area",to)~=opts.area_id) then
        return nil,"Both players must be in the recruitment area."
    end
    if opts.recruitment_region_id ~= nil and (not opts.area_id
        or type(opts.recruitment_region_id) ~= "string" or opts.recruitment_region_id == "") then
        return nil,"Invalid recruitment region."
    end
    local existing=invite_pairs[from] and invite_pairs[from][to]
    if p and existing and invites[existing] and invites[existing].party_id==p.id then return invite_view(invites[existing]) end
    if not p then
        if opts.party_options and opts.party_options.max_members==1 then return nil,"Party is full." end
        local created,err=P.create(from,opts.party_options)
        if not created then return nil,err end
        p=parties[created.id]
        if not p then return nil,"Party was closed." end
    end
    local i={id=id("invite_"),party_id=p.id,from=from,to=to,expires=clock+duration,area_id=opts.area_id,
        recruitment_region_id=opts.recruitment_region_id}
    invites[i.id]=i
    invite_pairs[from]=invite_pairs[from] or {}; invite_pairs[from][to]=i.id
    P.events:emit("invite_created",invite_view(i))
    return invite_view(i)
end
function P.get_invite(from,to)
    local key=invite_pairs[from] and invite_pairs[from][to]
    local i=key and invites[key]
    if i and i.expires>clock then return invite_view(i) end
end
function P.list_invites()
    local a={}
    for _,i in pairs(invites) do if i.expires>clock then a[#a+1]=invite_view(i) end end
    return a
end
function P.accept(pid,invite_id)
    local i=invites[invite_id]
    if not i or i.to~=pid or i.expires<=clock then return nil,"Invitation expired or invalid." end
    local p=parties[i.party_id]
    if not p or p.leader_id~=i.from or not live(i.from) then cancel_invite(i,"invalid"); return nil,"Recruiter unavailable." end
    if i.area_id and (safe_net("get_player_area",pid)~=i.area_id or safe_net("get_player_area",i.from)~=i.area_id) then
        cancel_invite(i,"area_changed"); return nil,"Recruitment area changed."
    end
    local ok,s,old=can_enter(p,pid); if not ok then return nil,s end
    return join(p,pid,s,old,i)
end
function P.decline(pid,invite_id)
    local i=invites[invite_id]
    if not i or i.to~=pid then return false,"Invalid invitation." end
    cancel_invite(i,"declined"); return true
end
function P.cancel_invite(pid,invite_id)
    local i=invites[invite_id]
    if not i or i.from~=pid then return false,"Invalid invitation." end
    cancel_invite(i,"cancelled"); return true
end
function P.leave(pid)
    local p=parties[by_player[pid]]
    if not p then return false,"Not in a party." end
    return remove_member(p,pid,"left")
end
-- Internal transactional removal for an explicitly linked waiting lobby.
-- The caller publishes the notification only after both indexes are updated.
function P._detach_for_kick(leader,target,expected_party_id)
    local p=parties[by_player[leader]]
    if not p or p.leader_id~=leader or leader==target
        or (expected_party_id and p.id~=expected_party_id) then return nil,"Invalid kick." end
    -- A removed member knows the previous code. Rotate before publishing.
    if not member(p,target) then return nil,"Not a member." end
    if p.code then
        local ok,err=assign_code(p,true)
        if not ok then return nil,err end
    end
    return detach_member(p,target,"kicked")
end
function P.kick(leader,target)
    local notify,err=P._detach_for_kick(leader,target)
    if not notify then return false,err end
    notify()
    return true
end
function P.set_leader(leader,target)
    local p=parties[by_player[leader]]
    local m=p and member(p,target)
    if not p or p.leader_id~=leader or not m or not m.online then return false,"Invalid leader transfer." end
    if leader==target then return true end
    p.leader_id=target; p.revision=p.revision+1
    cancel_where(function(i) return i.party_id==p.id end,"leader_changed")
    emit("leader_changed",p,target,leader)
    return true
end
function P.disband(leader)
    local p=parties[by_player[leader]]
    if not p or p.leader_id~=leader then return false,"Only the leader can disband." end
    release_code(p)
    parties[p.id]=nil
    for _,m in ipairs(p.members) do by_player[m.player_id]=nil; if m.secret then by_secret[m.secret]=nil end end
    p.revision=p.revision+1
    cancel_where(function(i) return i.party_id==p.id end,"disbanded")
    emit("disbanded",p,"leader")
    return true
end
function P.handle_disconnect(pid)
    reconnect_pending[pid]=nil
    cancel_where(function(i) return i.from==pid or i.to==pid end,"disconnect")
    local p=parties[by_player[pid]]
    local m=p and member(p,pid)
    if not m or not m.online then return end
    if not m.secret or p.reconnect_seconds<=0 then return remove_member(p,pid,"disconnect") end
    m.online=false; m.deadline=clock+p.reconnect_seconds; p.revision=p.revision+1
    local changed,old=elect(p)
    emit("member_offline",p,pid)
    if changed then emit("leader_changed",p,p.leader_id,old) end
end
function P.handle_join(pid)
    if not live(pid) then return false end
    local s=secret(pid)
    if not s then return false end
    local p=parties[by_secret[s]]
    if not p then return true end
    for _,m in ipairs(p.members) do
        if m.secret==s and not m.online and m.deadline>clock then
            local old=m.player_id
            if by_player[pid] and pid~=old then return false end
            local lobby=lobby_service().get_for_player(pid)
            if lobby and lobby.activity~=p.activity and lobby.party_id~=p.id then
                -- A newer reservation wins over the disconnected seat.
                remove_member(p,old,"activity_switched")
                return true
            end
            by_player[old]=nil; by_player[pid]=p.id
            m.player_id=pid; m.online=true; m.deadline=nil; p.revision=p.revision+1
            local changed,leader=elect(p)
            emit("member_reconnected",p,pid,old)
            if changed then emit("leader_changed",p,p.leader_id,leader) end
            return true
        end
    end
    return true
end
function P.on_tick(dt)
    clock=clock+math.max(0,tonumber(dt) or 0)
    cancel_where(function(i) return i.expires<=clock end,"expired")
    local expired={}
    for _,p in pairs(parties) do for _,m in ipairs(p.members) do
        if not m.online and m.deadline<=clock then expired[#expired+1]={p,m.player_id} end
    end end
    for _,e in ipairs(expired) do if parties[e[1].id] then remove_member(e[1],e[2],"reconnect_timeout") end end
    for pid,deadline in pairs(reconnect_pending) do
        if deadline<=clock or P.handle_join(pid) then reconnect_pending[pid]=nil end
    end
end
function P.install()
    if installed then return end
    assert(Net and type(Net.on)=="function","Net:on is required")
    installed=true
    Net:on("tick",function(e) P.on_tick(e.delta_time) end)
    Net:on("player_disconnect",function(e) P.handle_disconnect(e.player_id) end)
    Net:on("player_join",function(e) if not P.handle_join(e.player_id) then reconnect_pending[e.player_id]=clock+10 end end)
    Net:on("player_area_transfer",function(e)
        local pid=e.player_id
        cancel_where(function(i) return i.area_id and (i.from==pid or i.to==pid)
            and safe_net("get_player_area",pid)~=i.area_id end,"area_changed")
    end)
end
return P

end
