-- Regression of the real service and recruitment callbacks (no native UI).
local areas,secrets,busy={},{},{}
for _,p in ipairs({"A","B","C","D","E","F","G","H","I","J","K","M","N","O"}) do areas[p]="hub"; secrets[p]="s-"..p end
Net={is_player=function(p)return areas[p]~=nil end,get_player_area=function(p)return areas[p] end,
    get_player_secret=function(p)return secrets[p] end,is_player_battling=function(p)return busy[p]==true end,
    get_player_area_custom_properties=function()return {} end,get_player_name=function(p)return p end,
    get_player_position=function()return {x=1,y=1,z=0} end,on=function()end}
require("scripts/activityAPI/authority").map.get_for_player = ({get_for_player=function()end}).get_for_player
local P=require("scripts/activityAPI/party")
local L=require("scripts/activityAPI/lobby")
local I=require("scripts/ezlibs-scripts/ezparty-interactions")
local function create(pid,activity,opts)
    opts=opts or {};opts.activity=activity;opts.visibility=opts.visibility or "public"
    return assert(P.create(pid,opts))
end
local a=create("A","tournament")
assert(P.join("B",a.id))
local outgoing=assert(P.invite("A","C"))
local changed,disbanded,reason
P.events:on("member_left",function(id,_,pid,why)
    if id==a.id and pid=="A" then changed=P.get_for_player(pid);reason=why end
end)
P.events:on("disbanded",function(id)if id==a.id then disbanded=true end end)
assert(not P.create("A",{activity="footbomb",max_members=0}))
assert(P.get_for_player("A").id==a.id)
local b=create("A","footbomb")
assert(changed and changed.id==b.id and reason=="activity_switched")
assert(P.get(a.id).leader_id=="B" and not disbanded and not P.get_invite("A","C"))
assert(not P.accept("C",outgoing.id))
assert(not P.create("A",{activity="footbomb"}))
local private=create("D","footbomb",{visibility="private"})
assert(not P.join("B",private.id) and P.get_for_player("B").id==a.id)
local full=create("E","footbomb",{max_members=1})
assert(not P.join("B",full.id) and P.get_for_player("B").id==a.id)
assert(P.join("B",b.id) and not P.get(a.id) and disbanded)
assert(not P.join("A",full.id))
-- Invitation issued to member of another tag; acceptance is the switch point.
local f=create("F","nebulous-liberations",{mission_area_id="mission_1"})
local token=assert(P.invite("F","B",{area_id="hub"}))
assert(P.get_for_player("B").id==b.id)
areas.B="remote";assert(not P.accept("B",token.id));assert(P.get_for_player("B").id==b.id)
areas.B="hub";token=assert(P.invite("F","B",{area_id="hub"}));assert(P.accept("B",token.id))
assert(P.get_for_player("B").id==f.id and #P.get(b.id).members==1)
assert(not P.create("B",{activity="nebulous-liberations",mission_area_id="mission_2"}))
-- A second connection cannot steal a private identity's seat, even for another tag.
secrets.G=secrets.B;assert(not P.create("G",{activity="tournament"}));assert(not P.join("G",b.id))
-- New reservation is validated before disturbing the old party or waiting queue.
local queue=assert(L.create("tournament",{key="board",persistent=true,require_ready=false}))
assert(L.join(queue.id,"A",{ready=true}))
assert(not P.get(b.id),"unrelated party is removed when registering")
local next_lobby=assert(L.create("footbomb",{min_players=1,max_players=2}))
busy.H=true
assert(not L.join_many(next_lobby.id,{"A","H"},{switch_activity=true}))
assert(L.get_for_player("A").id==queue.id and not P.get_for_player("A"))
busy.H=false
assert(L.join(next_lobby.id,"A",{ready=true,switch_activity=true}))
assert(L.get_for_player("A").id==next_lobby.id and #L.get(queue.id).player_ids==0)
assert(not P.get_for_player("A"))
assert(L.begin(next_lobby.id,"A"));assert(L.commit(next_lobby.id))
assert(not L.join(queue.id,"A",{switch_activity=true}))
assert(not I.prompt("A",{activity="tournament"}),"active game must not open switch browser")
L.finish(next_lobby.id)
assert(L.join(queue.id,"A",{switch_activity=true}))
assert(not P.get(b.id),"last seat removed during tournament admission")
-- Browser exposes an unrelated member's Create and Join options, waits for
-- confirmation, and only then removes old party/queue membership.
local old=create("I","footbomb")
local old_queue=assert(L.create("footbomb",{require_ready=false}))
assert(L.join(old_queue.id,"I"))
local browser
Async={promisify=function(co)local ok,e=coroutine.resume(co);assert(ok,e);return co end,
       await=function(v) return coroutine.yield(v) end}
package.loaded["scripts/ezlibs-scripts/ezparty-menu"]={select=function(pid,candidates,opts)
    browser={pid=pid,candidates=candidates,opts=opts};return true
end}
local function open(pid,activity)
    local co=assert(I.prompt(pid,{activity=activity}));return co,browser.opts
end
local co,opts=open("I","nebulous-liberations")
assert(#browser.candidates==1 and browser.candidates[1].party.id==f.id and browser.candidates[1].joinable)
assert(opts.get_actions()[1].id=="__create")
assert(opts.options_for(f.id)[1].id=="join")
assert(P.get(old.id) and L.get_for_player("I").id==old_queue.id)
assert(opts.apply(f.id,"join"))
assert(not P.get(old.id) and P.get_for_player("I").id==f.id and not L.get_for_player("I"))
assert(coroutine.resume(co))
local co2,opts2=open("I","tournament")
assert(opts2.options_for("__create")[1].id=="create")
assert(opts2.apply("__create","create") and P.get_for_player("I").activity=="tournament")
assert(#P.get(f.id).members==2)
assert(coroutine.resume(co2))
-- Independent waiting FootBomb lobby is removed when its sole host switches;
-- a linked ready-check cannot be automatically withdrawn.
local h=assert(L.create("footbomb",{key="ref",max_players=2,min_players=1}))
assert(L.join(h.id,"J",{ready=true}))
assert(L.join(queue.id,"J",{switch_activity=true}) and not L.get(h.id))
local linked=create("K","social")
local ready=assert(L.create("nebulous-liberations",{party_id=linked.id,cancel_on_leave=true}))
assert(L.join(ready.id,"K"))
assert(not L.join(queue.id,"K",{switch_activity=true}) and P.get(linked.id))
L.finish(ready.id)
local keep=assert(L.create("footbomb",{party_id=linked.id}))
assert(L.join(keep.id,"K",{switch_activity=true}) and P.get(linked.id))
print("PASS: activity-switch atomic admission, cleanup, leader transfer, invitation, identity, browser create/join, waiting handoff and active/ready-check protection")

local active=assert(L.create("footbomb",{require_ready=false}))
local old=assert(P.create("M",{activity="footbomb",visibility="public"}))
assert(L.join(active.id,"M"))
assert(P.get_for_player("M").id==old.id,"matching recruitment party stays")
assert(L.begin(active.id,"M"));assert(L.commit(active.id,"field"))
local spectator_board=assert(L.create("tournament",{allow_spectators=true,persistent=true,min_players=0,require_ready=false}))
assert(not L.spectate(spectator_board.id,"M"))
assert(not P.create("M",{activity="nebulous-liberations"}))
assert(not P.join("M",f.id))
assert(L.can_dispatch("M",active.id,"footbomb"))
assert(not L.can_dispatch("M",spectator_board.id,"tournament"))
local lib=assert(P.create("N",{activity="nebulous-liberations"}))
assert(L.spectate(spectator_board.id,"N"))
assert(not P.get(lib.id) and L.get_for_player("N").id==spectator_board.id)
local switched=assert(P.create("N",{activity="nebulous-liberations"}))
assert(not L.get_for_player("N") and #L.get(spectator_board.id).spectator_ids==0)
assert(L.begin(spectator_board.id,nil,{system=true}));assert(L.commit(spectator_board.id))
assert(L.spectate(spectator_board.id,"N") and not P.get(switched.id))
assert(not P.create("N",{activity="footbomb"}))
assert(not L.join(active.id,"N"))
L.finish(active.id); L.finish(spectator_board.id)
local previous=assert(P.create("O",{activity="footbomb"}))
local auto=assert(L.create("endless-runner"))
assert(not L.join(auto.id,"O",{switch_activity=false}) and P.get(previous.id))
assert(L.join(auto.id,"O") and not P.get(previous.id))
print("PASS: direct API exclusivity, strict automatic admission, waiting/active spectator switching, active dispatch ownership")
