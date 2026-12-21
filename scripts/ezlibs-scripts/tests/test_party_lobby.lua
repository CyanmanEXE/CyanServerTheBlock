-- Run from the server root with Lua 5.2+; mocks only engine functions.
local areas,live,secrets,busy,widgets,handlers={},{},{},{},{},{}
local maps={hub=true,template=true}
for _,pid in ipairs({"A","B","C","D","E","F","G","H","I","J","K"}) do
    areas[pid]="hub"; live[pid]=true; secrets[pid]="private-"..pid
end
Net={
    is_player=function(pid) return live[pid]==true end,
    get_player_area=function(pid) assert(live[pid],"offline"); return areas[pid] end,
    get_player_secret=function(pid) assert(live[pid],"offline private call"); return secrets[pid] end,
    is_player_battling=function(pid) return busy[pid]==true end,
    is_player_in_widget=function(pid) return widgets[pid]==true end,
    clone_area=function(base,id) assert(maps[base]); maps[id]=true; return true end,
    remove_area=function(id) maps[id]=nil; return true end,
    list_areas=function() local a={} for id in pairs(maps) do a[#a+1]=id end return a end,
    transfer_player=function(pid,id) if not live[pid] then return false end areas[pid]=id; return true end,
    on=function(_,event,cb) handlers[event]=handlers[event] or {}; table.insert(handlers[event],cb) end,
}
local P=require("scripts/activityAPI/party")
local L=require("scripts/activityAPI/lobby")
local M=require("scripts/activityAPI/map")
local function event(name,e)
    for _,cb in ipairs(handlers[name] or {}) do cb(e) end
end
L.install(); L.install()
assert(#handlers.tick==2 and #handlers.player_disconnect==2)
local p=assert(P.create("A",{max_members=3,reconnect_seconds=5}))
local a=assert(P.invite("A","B",{seconds=1,area_id="hub"}))
assert(P.invite("A","B").id==a.id)
local b=assert(P.invite("C","D",{seconds=10}))
event("tick",{delta_time=2})
assert(not P.accept("B",a.id))
assert(P.get_invite("C","D").id==b.id,"expiry must not consume unrelated invites")
assert(not P.accept("E",b.id))
assert(P.accept("D",b.id))
local invite=assert(P.invite("A","B",{area_id="hub"}))
areas.B="other"; event("player_area_transfer",{player_id="B"})
assert(not P.accept("B",invite.id))
areas.B="hub"
assert(P.accept("B",assert(P.invite("A","B")).id))
assert(not P.invite("B","E"),"non-leader recruitment")
assert(P.accept("E",assert(P.invite("A","E")).id))
assert(not P.invite("A","F"),"capacity")
assert(not P.invite("C","B"),"no silent switching")
local view=P.get(p.id); view.members[1].player_id="tampered"; view.leader_id="Z"
assert(P.get(p.id).leader_id=="A" and P.same_party("A","B"))
assert(P.set_leader("A","B")); assert(P.is_leader("B"))
live.B=nil; event("player_disconnect",{player_id="B"})
assert(P.is_leader("A")); assert(not P.get_for_player("B").members[2].online)
live.G=true; secrets.G=secrets.B; event("player_join",{player_id="G"})
assert(P.same_party("A","G") and not P.get_for_player("B"))
assert(P.get_for_player("G").members[2].slot==2)
assert(not P.get_for_player("G").members[2].secret)
live.E=nil; event("player_disconnect",{player_id="E"}); event("tick",{delta_time=6})
assert(not P.get_for_player("E"))
assert(P.kick("A","G")); assert(#P.get(p.id).members==1)
assert(P.set_visibility("A","public")); assert(P.join("F",p.id))
print("PASS: invitation tokens, expiry, area changes, permissions, caps, defensive snapshots, host migration and stable reconnect")

local l=assert(L.create("liberation",{party_id=p.id,party_revision=P.get(p.id).revision,
    area_id="hub",min_players=2,max_players=3,settings={mission="template"},cancel_on_leave=true}))
busy.F=true
assert(not L.join_many(l.id,{"A","F"}))
assert(not L.get_for_player("A"),"atomic batch admission")
busy.F=false
assert(L.join_many(l.id,{"A","F"}))
local other=assert(L.create("footbomb",{min_players=2,max_players=2}))
assert(not L.join(other.id,"A"))
assert(L.set_ready(l.id,"A",true))
assert(not L.begin(l.id,"A"))
assert(L.set_ready(l.id,"F",true))
assert(not L.begin(l.id,"F"))
assert(L.set_settings(l.id,"A",{mission="template2"}))
assert(not L.begin(l.id,"A"),"settings must invalidate consent")
assert(L.set_ready(l.id,"A",true)); assert(L.set_ready(l.id,"F",true))
local roster=assert(L.begin(l.id,"A"))
assert(not L.begin(l.id,"A"))
assert(not M.create("template","bad",{lobby_id=l.id,party_id=p.id,host_id="A",player_ids={"A"}}))
local record=assert(M.create("template","clone",{lobby_id=l.id,party_id=p.id,host_id="A",player_ids=roster.player_ids}))
assert(L.commit(l.id,record.id))
assert(M.transfer_player(record.id,"A",1,2,0))
assert(M.transfer_player(record.id,"F",2,2,0))
assert(not M.transfer_player(record.id,"C",1,2,0))
assert(not L.join(other.id,"F"))
assert(P.leave("F")); assert(#roster.player_ids==2 and #L.get(l.id).player_ids==2,"social changes must not mutate game session")
assert(M.unregister_player(record.id,"A"))
assert(not L.get_for_player("A") and M.get_host(record.id)=="F")
assert(M.remove(record.id)); assert(not L.get(l.id) and not L.get_for_player("F"))
areas.A="hub"; areas.F="hub"
assert(L.join(other.id,"A",{ready=true}))
L.finish(other.id)
print("PASS: readiness, atomic cross-game reservation, host-only launch, map binding, party/session isolation, cleanup")

local q=assert(L.create("tournament",{key="board",min_players=0,max_players=8,require_ready=false,allow_spectators=true,persistent=true,area_id="hub"}))
assert(L.join(q.id,"A"))
assert(L.spectate(q.id,"C"))
local token=L.get(q.id).member_tokens.C
assert(not L.kick(q.id,"C","A"))
assert(not L.kick(q.id,"A","A"))
assert(not L.kick(q.id,"A","missing"))
assert(L.leave(q.id,"C")); assert(L.spectate(q.id,"C"))
assert(not L.kick(q.id,"A","C",{member_token=token}))
assert(L.kick(q.id,"A","C",{member_token=L.get(q.id).member_tokens.C}))
assert(not L.get_for_player("C"))
assert(L.spectate(q.id,"C"))
assert(not L.join(q.id,"C"))
assert(L.leave(q.id,"A")); assert(L.get(q.id))
local npc=assert(L.begin(q.id,nil,{system=true})); assert(#npc.player_ids==0 and #npc.spectator_ids==1)
assert(L.rollback(q.id))
assert(L.join(q.id,"A")); assert(L.join(q.id,"D"))
assert(L.leave(q.id,"A")); assert(L.get(q.id).host_id=="D")
assert(L.begin(q.id,"D")); assert(L.commit(q.id,100))
assert(L.spectate(q.id,"A"))
assert(not L.get(q.id).ready.A)
L.finish(q.id)
local f=assert(L.create("footbomb",{key="ref1",max_players=2,min_players=2,area_id="hub",reset_ready=false,release_key_on_commit=true,timeout_seconds=3}))
assert(L.join(f.id,"A",{ready=true})); assert(L.join(f.id,"F",{ready=true}))
assert(L.begin(f.id,"A")); assert(L.commit(f.id,"field"))
assert(not L.find("footbomb","ref1"))
local f2=assert(L.create("footbomb",{key="ref1",area_id="hub",timeout_seconds=3}))
assert(L.join(f2.id,"C",{ready=true})); L.finish(f.id)
assert(L.find("footbomb","ref1").id==f2.id)
event("tick",{delta_time=4}); assert(not L.get(f2.id) and not L.get_for_player("C"))
local f3=assert(L.create("footbomb",{area_id="hub"})); assert(L.join(f3.id,"C")); areas.C="other"
event("player_area_transfer",{player_id="C"}); assert(not L.get(f3.id))
print("PASS: tournament spectators, NPC-only start, rollback, independent referee lobbies, timeout and area exit")

local r=assert(L.create("endless-runner",{min_players=1,max_players=1}))
assert(L.join(r.id,"A",{ready=true})); assert(L.begin(r.id,"A")); assert(L.commit(r.id))
local floor1=assert(M.create("template","floor",{host_id="A",session_id=r.id,player_ids={"A"}}))
local floor2=assert(M.create("template","floor",{host_id="A",session_id=r.id}))
local unrelated=assert(M.create("template","unrelated",{}))
assert(not M.register_player(unrelated.id,"A"))
assert(M.register_player(floor2.id,"A"))
assert(M.remove(floor1.id) and L.get(r.id),"floor removal must not release run")
assert(M.remove(floor2.id)); assert(L.get(r.id)); L.finish(r.id)
assert(not L.get_for_player("A")); assert(M.remove(unrelated.id))
print("PASS: Runner same-session floor handoff; unrelated instance cannot steal membership")
