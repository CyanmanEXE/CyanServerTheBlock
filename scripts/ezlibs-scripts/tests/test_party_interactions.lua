-- Real EzParty/EzLobby and button-qualified eztriggers, deterministic native UI mocks.
local areas, pos, properties, objects, pending, busy, notices, callbacks, events = {}, {}, {}, {}, {}, {}, {}, {}, {}
for _, id in ipairs({"A","B","C","D","E","F","G","H","I","J","K","L"}) do
    areas[id] = "hub"; pos[id] = {x=1,y=1,z=0}
end
properties.hub = {["Party Area"]="true"}
local logger = setmetatable({}, {__index=function() return function() end end})
logger.register_subsystem=function() return logger end
logger.for_area=function() return logger end
package.loaded["scripts/logger/logger"] = {register=function() return logger end}
package.loaded["scripts/ezlibs-scripts/helpers"] = {}
package.loaded["scripts/ezlibs-scripts/object_registry"] = {
    register_handler=function(t, cb, cache) callbacks[t] = {cb=cb,cache=cache} end
}
Net = {
    is_player=function(p) return areas[p] ~= nil end,
    get_player_area=function(p) assert(areas[p]); return areas[p] end,
    get_player_secret=function(p) return "id:"..p end,
    get_player_name=function(p) return p end,
    get_player_position=function(p) return pos[p] end,
    get_area_custom_properties=function(a) return properties[a] or {} end,
    get_object_by_id=function(a,id) return (objects[a] or {})[id] end,
    is_player_battling=function(p) return busy[p] == true end,
    is_player_in_widget=function(p) return pending[p] ~= nil end,
    exclusive_player_emote=function() end,
    on=function(_, e, cb) events[e] = events[e] or {}; table.insert(events[e],cb) end,
}
-- Model await with actual coroutine suspension and independent native responses.
local active
Async = {
    promisify=function(co)
        local previous = active; active = co
        local ok, err = coroutine.resume(co); active = previous
        assert(ok,err)
        return co
    end,
    message_player=function(id,text) return {id=id,kind="message",text=text} end,
    quiz_player=function(id,...) return {id=id,kind="quiz",options={...}} end,
    await=function(w)
        assert(not pending[w.id], "duplicate native widget")
        w.co=active; assert(w.co)
        pending[w.id]=w
        if w.kind=="message" then notices[#notices+1]=w.text end
        return coroutine.yield()
    end
}
local function respond(pid, result)
    local w=assert(pending[pid],"no widget for "..pid)
    pending[pid]=nil
    local previous=active; active=w.co
    local ok,err=coroutine.resume(w.co,result); active=previous; assert(ok,err)
end
local function close(pid) assert(pending[pid].kind=="message"); respond(pid,0) end
local function choice(pid,value) assert(pending[pid].kind=="quiz"); respond(pid,value) end
local function msg(pid, fragment)
    assert(pending[pid] and pending[pid].kind=="message" and pending[pid].text:find(fragment,1,true),
        "expected message "..fragment.." got "..tostring(pending[pid] and pending[pid].text))
end
-- Browser rendering is tested separately with real MenuAPI; here model its promise.
package.loaded['scripts/ezlibs-scripts/ezparty-menu']={select=function(pid,candidates,opts)
    return {id=pid,kind='browser',candidates=candidates,opts=opts}
end}
local function menu_action(pid,id,action,expected)
    local w=assert(pending[pid]); assert(w.kind=="browser")
    local applied,err=w.opts.apply(id,action)
    assert((not not applied)==(expected~=false),pid.." "..id.." "..action.." "..tostring(err))
    respond(pid,nil)
end
local function browser(pid,leader,expected)
    local w=assert(pending[pid]); assert(w.kind=="browser")
    for _,item in ipairs(w.candidates) do
        if item.party.leader_id==leader then menu_action(pid,item.party.id,"join",expected); return end
    end
    error("missing party "..leader)
end
local function dismiss(pid) assert(pending[pid].kind=="browser"); respond(pid,nil) end
local P=require("scripts/activityAPI/party")
local L=require("scripts/activityAPI/lobby")
local I=require("scripts/ezlibs-scripts/ezparty-interactions")
local T=require("scripts/ezlibs-scripts/eztriggers/eztriggers")
local npc_event
I.register({add_event=function(e) npc_event=e end, get_dialogue_mugshot=function() return {texture_path="x",animation_path="y"} end})
assert(npc_event.name=="Party Recruitment")
assert(callbacks["Party Recruitment Board"].cache==false)
assert(I.is_party_area("hub") and not I.is_party_area("other"))
I.enable_area("legacy",{tile=true})
assert(I.is_party_area("legacy"))
properties.legacy={["Party Area"]=false,["Party Tile Prompt"]=false}
assert(not I.is_party_area("legacy"))
assert(not I.handle_actor_interaction("A","B",1))
pos.B.x=10
assert(not I.handle_actor_interaction("A","B",0),"remote actor")
pos.B.x=1
assert(I.handle_actor_interaction("A","B",0))
msg("A","Recruit B")
-- Repeated A cannot create a concurrent textbox.
assert(I.handle_actor_interaction("A","B",0))
close("A"); choice("A",0); msg("A","Invitation sent"); close("A")
local invite=assert(P.get_invite("A","B"))
assert(P.get_for_player("A").visibility=="private")
assert(I.handle_actor_interaction("B","A",0)); close("B"); choice("B",0)
msg("B","Party joined"); close("B")
assert(P.same_party("A","B"))
assert(not P.get_invite("A","B"))
-- Make the private party discoverable using the NPC; no Party Area needed.
areas.A="other"; areas.B="other"
assert(npc_event.action({}, "A", {})); menu_action("A",P.get_for_player("A").id,"public")
assert(P.get_for_player("A").visibility=="public")
areas.C="other"
assert(#I.list_joinable("C")==1)
assert(#I.list_joinable("D")==0,"remote parties not visible")
-- Rectangle trigger only from standing position + A, not walking, not on other floor.
local rect={id=10,x=0,y=0,z=0,width=3,height=3,data={type="rect"}}
callbacks["Party Recruitment Trigger"].cb("other",rect)
assert(not T.handle_tile_interaction("C",1,1,0,1))
pos.C.z=1; assert(not T.handle_tile_interaction("C",1,1,0,0)); pos.C.z=0
pos.C.x=4; assert(not T.handle_tile_interaction("C",1,1,0,0)); pos.C.x=1
assert(T.handle_tile_interaction("C",99,99,0,0)); assert(pending.C.kind=="browser")
-- Fill or close party while a player is viewing the stale entry.
assert(P.set_visibility("A","private")); browser("C","A",false)
assert(not P.get_for_player("C")); assert(P.set_visibility("A","public"))
-- Board target validated by ID, actual type, floor, and distance.
local board={id=11,type="Party Recruitment Board",x=1,y=1,z=0,width=1,height=1}
objects.other={[11]=board}
callbacks["Party Recruitment Board"].cb("other",board)
assert(not I.handle_object_interaction("C",99,0))
assert(not I.handle_object_interaction("C",11,1))
pos.C.x=20; assert(I.handle_object_interaction("C",11,0)); assert(not pending.C); pos.C.x=1
assert(I.handle_object_interaction("C",11,0)); browser("C","A",true)
assert(P.same_party("A","C"))
-- Activity reservations hide a party even if only one member is reserved.
local l=assert(L.create("social",{min_players=1,max_players=4,area_id="other"}))
assert(L.join(l.id,"B"))
areas.D="other"; assert(#I.list_joinable("D")==0)
assert(L.finish(l.id,"test complete"))
assert(#I.list_joinable("D")==1)
-- Transfer during a pending prompt invalidates the response.
assert(I.prompt("D")); assert(pending.D.kind=="browser")
areas.D="hub"; I.handle_player_transfer("D"); browser("D","A",false)
assert(not P.get_for_player("D") and not pending.D)
-- Create public via board/tile; no automatic switching.
assert(I.prompt("D")); menu_action("D","__create","create")
assert(P.get_for_player("D").visibility=="public")
assert(I.prompt("D")); menu_action("D",P.get_for_player("D").id,"leave")
assert(not P.get_for_player("D"))
-- Private invite can be accepted through a recruitment point.
assert(P.invite("F","G",{area_id="hub",seconds=1}))
assert(I.prompt("G")); assert(pending.G.kind=="browser")
P.on_tick(2); browser("G","F",false)
assert(not P.get_for_player("G"))
assert(P.invite("F","G",{area_id="hub"}))
assert(I.prompt("G")); browser("G","F",true)
assert(P.same_party("F","G"))
-- Full parties, busy players, and disconnects cannot join or create.
assert(P.create("H",{visibility="public",max_members=1}))
assert(#I.list_joinable("I")==0)
local visible=I.list_visible("I",nil,function(p) return p.leader_id=="H" end)
assert(#visible==1 and visible[1].party.leader_id=="H" and not visible[1].joinable)
assert(#I.list_visible("I",nil,function() return false end)==0)
busy.I=true; assert(not I.prompt("I")); busy.I=nil
assert(I.prompt("I")); areas.I=nil; I.handle_player_disconnect("I"); menu_action("I","__create","create",false)
assert(not P.get_for_player("I"))
-- Whole-area legacy fallback optional; configured regions take precedence.
assert(not I.handle_tile_interaction("J",1,1,0,0))
areas.J="legacy"; properties.legacy={}; assert(I.handle_tile_interaction("J",1,1,0,0))
dismiss("J")
-- Generic ellipse button trigger: no movement activation, no wrong button.
local triggered=0
local ellipse={id=99,x=0,y=0,width=2,height=2,z=0,data={type="ellipse"}}
assert(T.add_tile_interaction_trigger("hub",ellipse,2,function() triggered=triggered+1 end))
pos.K.x=0; pos.K.y=0; assert(not T.handle_tile_interaction("K",1,1,0,2))
pos.K.x=1; pos.K.y=1; assert(not T.handle_tile_interaction("K",1,1,0,0))
assert(T.handle_tile_interaction("K",1,1,0,2)); assert(triggered==1)
T.remove_tile_interaction_trigger("hub",99)
assert(not T.handle_tile_interaction("K",1,1,0,2))
print("PASS: four recruitment routes, private invites, public discovery, visibility, proximity, activity exclusion, stale response guards, full parties, and rectangle/ellipse A-trigger geometry")

-- Gate-linked Party Area Trigger regression coverage.
local G=require("scripts/ezlibs-custom/nebulous-liberations/liberations/gate_party")
local Cache=require("scripts/ezlibs-scripts/ezcache")
for _,id in ipairs({"M","N","O","Q","R","S","T","U","V","W"}) do
    areas[id]="regional"; pos[id]={x=12,y=12,z=3}
end
local region={id=100,type="Party Area Trigger",x=10,y=10,z=3,width=9,height=9,data={type="rect"},
    custom_properties={["Party Tile Prompt"]="true"}}
local other_region={id=101,class="Party Area Trigger",x=30,y=30,z=3,width=9,height=9,data={type="rect"}}
local no_tile={id=102,type="Party Area Trigger",x=50,y=50,z=3,width=9,height=9,data={type="rect"},
    custom_properties={["Party Tile Prompt"]=false}}
local wrong={id=103,type="Party Recruitment Trigger",x=10,y=10,z=3,width=9,height=9,data={type="rect"}}
objects.regional={[100]=region,[101]=other_region,[102]=no_tile,[103]=wrong}
assert(callbacks["Party Area Trigger"] and callbacks["Party Area Trigger"].cache ~= false)
callbacks["Party Area Trigger"].cb("regional",region)
assert(not I.is_player_in_party_area("M"),"unreferenced metadata must not activate regional recruitment")
-- Model object_registry caching the metadata before asynchronous Liberation initialization.
Cache.cache.regional={["100"]=region}
objects.regional[100]=nil
local function gate(ref,whole)
    return {type="Liberation Gate",custom_properties={["Party Area Trigger"]=ref,["Party Area"]=whole}}
end
assert(G.configure("regional",gate("100",true),"mission_test")=="region","reference wins when both modes set")
assert(not I.is_party_area("regional"),"region must not enable whole area")
assert(G.configure("regional",gate(100,false),"mission_test")=="region","duplicate reference is idempotent")
assert(G.configure("regional",gate(101,false),"mission_test")=="region")
assert(G.configure("regional",gate(102,false),"mission_test")=="region")
local mode,err=G.configure("regional",gate(103,true),"mission_test")
assert(mode=="none" and err and not I.is_party_area("regional"),"wrong class fails closed")
mode,err=G.configure("regional",gate(999,true),"mission_test")
assert(mode=="none" and err and not I.is_party_area("regional"),"missing reference fails closed")
assert(G.configure("regional",gate("0",false),"mission_test")=="none")
assert(G.configure("wide",gate(0,"true"))=="area")
assert(I.is_party_area("wide"))
areas.W="wide"; assert(I.handle_tile_interaction("W",1,1,0,0)); dismiss("W")
properties.wide={["Party Area"]=false,["Party Tile Prompt"]=false}
assert(not I.is_party_area("wide") and not I.handle_tile_interaction("W",1,1,0,0))
-- True 9x9 half-open bounds and elevation.
pos.M.x=19; assert(not I.is_player_in_party_area("M") and not T.handle_tile_interaction("M",12,12,3,0))
pos.M.x=18.999; assert(I.is_player_in_party_region("M",100))
pos.M.x=12; pos.M.z=2; assert(not I.is_player_in_party_area("M") and not T.handle_tile_interaction("M",12,12,3,0))
pos.M.z=3
pos.N.x=9.5; pos.M.x=10.5
assert(not I.handle_actor_interaction("M","N",0),"nearby actor just outside boundary")
pos.M.x=12; pos.N.x=12
assert(I.handle_actor_interaction("M","N",0)); close("M")
pos.N.x=20; choice("M",0); msg("M","Recruitment details changed"); close("M")
assert(not P.get_invite("M","N"),"actor left while confirmation open")
pos.N.x=12
assert(I.handle_actor_interaction("M","N",0)); close("M"); choice("M",0); close("M")
local regional_invite=assert(P.get_invite("M","N"))
assert(regional_invite.recruitment_region_id=="100")
-- Inside different regions on same map: invite is not discoverable.
pos.N.x=31; pos.N.y=31
assert(T.handle_tile_interaction("N",31,31,3,0)); assert(#pending.N.candidates==0); dismiss("N")
local emitted=0
Net.exclusive_player_emote=function(viewer,actor,value) if viewer=="N" and actor=="M" then emitted=emitted+1 end end
I.on_tick(1); assert(emitted==0)
pos.N.x=12; pos.N.y=12; I.on_tick(1); assert(emitted==1)
-- Region-bound invite revalidated even through a regular unscoped point.
assert(I.prompt("N",{activity="nebulous-liberations"})); assert(pending.N.kind=="browser")
pos.M.x=21; browser("N","M",false)
assert(not P.get_for_player("N")); pos.M.x=12
assert(T.handle_tile_interaction("N",0,0,3,0)); browser("N","M",true)
assert(P.same_party("M","N"))
assert(P.set_visibility("M","public"))
pos.O.x=31; pos.O.y=31
assert(#I.list_joinable("O","101")==0)
pos.O.x=12; pos.O.y=12
assert(#I.list_joinable("O","100")==1)
assert(T.handle_tile_interaction("O",0,0,3,0)); assert(pending.O.kind=="browser")
pos.M.x=31; pos.M.y=31
browser("O","M",false)
assert(not P.get_for_player("O")); pos.M.x=12; pos.M.y=12
-- Leaving the region during a prompt cannot create a party or change membership.
assert(T.handle_tile_interaction("O",0,0,3,0)); pos.O.x=20; menu_action("O","__create","create",false)
assert(not P.get_for_player("O") and not pending.O)
-- Actor-only region allows direct recruitment but does not intercept the tile A.
pos.Q.x=51; pos.Q.y=51; pos.R.x=51; pos.R.y=51
assert(I.is_player_in_party_region("Q","102"))
assert(not T.handle_tile_interaction("Q",51,51,3,0))
assert(I.handle_actor_interaction("Q","R",0)); close("Q"); choice("Q",1)
-- Overlap: only one prompt; both actors may share either region.
local overlap={id=104,type="Party Area Trigger",x=17,y=10,z=3,width=9,height=9,data={type="rect"}}
assert(I.register_party_area("regional",overlap))
pos.S.x=18; pos.S.y=12; pos.T.x=19; pos.T.y=12
assert(T.handle_tile_interaction("S",18,12,3,0)); dismiss("S")
assert(I.handle_actor_interaction("S","T",0)); close("S"); choice("S",1)
assert(I.unregister_party_area("regional",104))
assert(not I.handle_actor_interaction("S","T",0))
-- Established social membership survives exiting the region.
pos.N.x=40; assert(P.same_party("M","N"))
print("PASS: gate modes, cached references, invalid/duplicate refs, exact regional geometry, scoped invitations/listing/emotes, boundary/overlap/actor-only behavior")

-- Two members of another tag can interact to form a new team for this area.
areas.X="switch";areas.Y="switch";pos.X={x=1,y=1,z=0};pos.Y={x=1,y=1,z=0}
I.enable_area("switch",{activity="footbomb",actor=true})
local previous=assert(P.create("X",{activity="tournament",visibility="public"}))
assert(P.join("Y",previous.id))
assert(I.handle_actor_interaction("X","Y",0)); msg("X","Recruit Y")
close("X");choice("X",0);msg("X","Invitation sent");close("X")
assert(P.get_for_player("X").activity=="footbomb" and P.get(previous.id).leader_id=="Y")
assert(I.handle_actor_interaction("Y","X",0));msg("Y","Join X")
close("Y");choice("Y",0);msg("Y","Party joined");close("Y")
assert(not P.get(previous.id) and P.same_party("X","Y"))
print("PASS: direct cross-activity recruitment between previous teammates")

-- NPC-linked party areas allow the recruitment browser but never direct
-- actor invitations, including across an overlapping gate or map flag.
for _,id in ipairs({"NPC_A","NPC_B","NPC_C"}) do
    areas[id]="npc_hub";pos[id]={x=11,y=11,z=2}
end
local nrect={id=200,type="Party Area Trigger",x=10,y=10,z=2,width=3,height=3,data={type="rect"}}
local grect={id=201,type="Party Area Trigger",x=8,y=8,z=2,width=7,height=7,data={type="rect"}}
objects.npc_hub={[200]=nrect,[201]=grect}
assert(G.configure("npc_hub",{class="NPC",custom_properties={["Party Area Trigger"]=200}})=="region")
assert(G.configure("npc_hub",gate(201,false),"mission_test")=="region")
I.enable_area("npc_hub",{activity="nebulous-liberations",actor=true})
assert(I.is_player_in_party_area("NPC_A"))
assert(not I.handle_actor_interaction("NPC_A","NPC_B",0) and not pending.NPC_A)
pos.NPC_B.x=9.5;pos.NPC_A.x=10.5
assert(not I.handle_actor_interaction("NPC_A","NPC_B",0))
assert(not I.handle_actor_interaction("NPC_B","NPC_A",0))
-- The region does not block a different floor.
pos.NPC_A.z=1;pos.NPC_B.z=1
assert(I.handle_actor_interaction("NPC_A","NPC_B",0));close("NPC_A");choice("NPC_A",1)
pos.NPC_A.z=2;pos.NPC_B.z=2;pos.NPC_A.x=9.5;pos.NPC_B.x=9.5
-- They may open an invite outside the NPC region; moving in before Yes
-- invalidates the action from either side.
assert(I.handle_actor_interaction("NPC_A","NPC_B",0));close("NPC_A")
pos.NPC_B.x=10.5;choice("NPC_A",0)
assert(not P.get_invite("NPC_A","NPC_B") and not P.get_for_player("NPC_A"))
pos.NPC_A.x=11;pos.NPC_B.x=11
assert(I.prompt("NPC_A",{npc_dialogue=true,activity="nebulous-liberations",selector=true}))
menu_action("NPC_A","__create","create")
assert(P.get_for_player("NPC_A").activity=="nebulous-liberations")
-- Use the NPC's own registered region in isolation for the tile prompt.
assert(I.unregister_party_area("npc_hub",201))
assert(T.handle_tile_interaction("NPC_B",0,0,2,0));browser("NPC_B","NPC_A",true)
assert(P.same_party("NPC_A","NPC_B"))
-- Existing invitation emotes are suppressed inside the NPC recruitment
-- region without removing the invitation itself.
pos.NPC_C.x=9.5;pos.NPC_A.x=9.5
assert(P.invite("NPC_A","NPC_C",{area_id="npc_hub"}))
local npc_emotes=0
Net.exclusive_player_emote=function(viewer,actor,value) if viewer=="NPC_C" and actor=="NPC_A" then npc_emotes=npc_emotes+1 end end
I.on_tick(1);assert(npc_emotes==1)
pos.NPC_C.x=10.5;I.on_tick(1);assert(npc_emotes==1 and P.get_invite("NPC_A","NPC_C"))
pos.NPC_A.x=11
assert(T.handle_tile_interaction("NPC_C",0,0,2,0));browser("NPC_C","NPC_A",true)
assert(P.same_party("NPC_C","NPC_A"))
-- Whole-map NPC opt-out overrides authored map flags and later gate
-- fallback registration. Tile menus survive.
areas.NPC_A="npc_wide";areas.NPC_B="npc_wide"
properties.npc_wide={["Party Area"]=true}
assert(G.configure("npc_wide",{type="NPC",custom_properties={["Party Area"]=true}})=="area")
assert(G.configure("npc_wide",gate(0,true))=="area")
assert(not I.is_party_area("npc_wide") and I.is_player_in_party_area("NPC_A"))
assert(not I.handle_actor_interaction("NPC_A","NPC_B",0))
assert(I.handle_tile_interaction("NPC_A",0,0,2,0));dismiss("NPC_A")
I.disable_area("npc_wide");assert(I.is_party_area("npc_wide"))
-- Shared exact rectangle: whichever source registered first, menu-only wins.
areas.NPC_A="npc_hub";areas.NPC_B="npc_hub"
pos.NPC_A.x=11;pos.NPC_B.x=11
local identical={activity="nebulous-liberations",selector=true,max_members=9}
assert(I.register_party_area("npc_hub",nrect,identical))
assert(not I.handle_actor_interaction("NPC_A","NPC_B",0))
print("PASS: NPC menu-only region, overlapping gate/map, boundary, elevation, stale invitation, tile/NPC menus, emote suppression and whole-map veto")
