-- Standalone test from server root: lua scripts/ezlibs-scripts/tests/test_npc_map_compat.lua [optional generated map fixture]
-- Engine API is mocked; this tests the real eznpcs/registry/dialogue/quest modules.
local root = "scripts/ezlibs-scripts/"
local function check(ok, msg) assert(ok, msg) end
local function eq(a,b,msg) assert(a==b,(msg or "").." expected "..tostring(b).." got "..tostring(a)) end
local fixture_path = arg and arg[1]
local areas = fixture_path and dofile(fixture_path) or {}
local function obj(id,t,props,x,y)
    return {id=id,type=t,name=t..id,x=x or 0,y=y or 0,z=0,custom_properties=props or {}}
end
areas.compat_a = {
    obj(1,"NPC",{["Asset Name"]="test",Direction="Down Left",["First Dialogue"]="10",["Next Waypoint 1"]="20"}),
    obj(2,"NPC",{["Asset Name"]="test",Direction="Down Left",["Player Exclusive"]="true",["Dialogue Type"]="first",["Text 1"]="private"}),
    obj(3,"NPC",{["Asset Name"]="test",Direction="Down Left",["Quest Exclusive"]="Villan Hunter",["Quest State"]="accepted",["Dialogue Type"]="first",["Text 1"]="quest target"}),
    -- The prior waypoint resolves object 4 before registry reaches it.
    obj(4,"NPC",{["Asset Name"]="test",Direction="Down Left",["Dialogue Type"]="first",["Text 1"]="anchor",["Next Waypoint 1"]="20"},1,0),
    obj(10,"Dialogue",{["Dialogue Type"]="first",["Event Name"]="",["Text 1"]="hello",["Next 1"]="11"}),
    obj(11,"Dialogue",{["Dialogue Type"]="question",["Text 1"]="Choose?",["Next 1"]="12",["Next 2"]="13"}),
    obj(12,"Dialogue",{["Dialogue Type"]="first",["Text 1"]="yes"}),
    obj(13,"Dialogue",{["Dialogue Type"]="first",["Text 1"]="no"}),
    obj(20,"Waypoint",{["Next Waypoint 3"]="4",["Wait Time"]="0"},0,1),
    obj(21,"NPC",{["Asset Name"]="test",Direction="Down Left",["Dialogue Type"]="first",["Text 1"]="en route",["Next Waypoint 1"]="4"}),
    obj(22,"NPC",{["Asset Name"]="test",Direction="Down Left",["Event Name"]="test_error"}),
    obj(23,"NPC",{["Asset Name"]="test",Direction="Down Left",["Dialogue Type"]="random",["Text 27"]="late text"}),
    obj(24,"NPC",{["Asset Name"]="test",Direction="Down Left",["Dialogue Type"]="itemcheck",["Item 5"]="30",["Next 1"]="12",["Next 2"]="13",["Take Item"]="true"}),
    obj(30,"keyitem",{Name="Badge",Amount="1",Description="badge"}),
    obj(31,"NPC",{["Asset Name"]="test",Direction="Down Left",["Dialogue Type"]="itemcheck",["Item 1"]="30",["Item 3"]="999",["Next 1"]="12",["Next 2"]="13",["Take Item"]="true"}),
    obj(32,"NPC",{["Asset Name"]="test",Direction="Down Left",["Dialogue Type"]="quest_switch",["Quest Name"]="Villan Hunter",unaccepted="13",accepted="12"}),
}
-- Force the registry to see the route-to-NPC link before target object 4.
areas.compat_a[1].custom_properties["Next Waypoint 1"]="4"
areas.compat_b = {obj(2,"NPC",{["Asset Name"]="test",Direction="Down Left",["Player Exclusive"]="true",["Dialogue Type"]="first",["Text 1"]="different private"})}
local objects, bots, areas_order, messages, locks = {}, {}, {}, {}, {}
local log_errors, next_bot, choice, item_count = 0, 0, 1, 0
local area_by_player={p="compat_a", other="compat_a"}
local player_memory = {}
local log={}
function log:info(...) 
    for i=1,select("#",...) do if select(i,...)=="NPC dialogue failed" then log_errors=log_errors+1 end end
end
function log:warn(...) end
log.error=log.warn
function log:register_subsystem() return self end
function log:for_player() return self end
function log:for_area() return self end
package.loaded["scripts/logger/logger"]={register=function() return log end}
package.loaded["scripts/player-interface/main"]={
    acquire_capture=function(pid) locks[pid]=true end,
    release_capture=function(pid) locks[pid]=nil end,
}
package.loaded[root.."ezmemory"]={
    get_player_memory=function(secret) player_memory[secret]=player_memory[secret] or {};return player_memory[secret] end,
    save_player_memory=function()end, object_is_hidden_from_player=function()return false end,
    count_player_item=function()return item_count end,
    remove_player_item=function(_,_,n)item_count=item_count-n end,
    get_player_money=function()return 1000 end, spend_player_money=function()return true end,
    open_shop_async=function()return true end,
}
package.loaded[root.."ezemail"]={}
package.loaded[root.."ezexplosions"]={}
package.loaded[root.."ezencounters/main"]={}
package.loaded["scripts/events/eznpcs_events"]={}
for area,list in pairs(areas) do
    objects[area]={}; areas_order[#areas_order+1]=area
    for _,o in ipairs(list) do objects[area][o.id]=o end
end
table.sort(areas_order)
Net={}
function Net:on() end
function Net.list_areas()return areas_order end
function Net.list_objects(area) local ids={};for id in pairs(objects[area]) do ids[#ids+1]=id end;table.sort(ids);return ids end
function Net.get_object_by_id(area,id)return objects[area] and objects[area][tonumber(id)] end
function Net.remove_object(area,id)objects[area][tonumber(id)]=nil end
function Net.create_bot(data)next_bot=next_bot+1;bots[next_bot]=data;return next_bot end
function Net.remove_bot(id) check(bots[id],"double bot removal");bots[id]=nil end
function Net.get_bot_area(id)return bots[id].area_id end
function Net.set_bot_direction(id,dir) check(bots[id],"missing bot");check(dir,"nil direction")end
function Net.move_bot(id,x,y,z)check(bots[id],"missing movement bot")end
function Net.get_player_area(pid)return area_by_player[pid] end
function Net.list_players()return {} end
function Net.get_player_position()return {x=0,y=0,z=0} end
function Net.get_player_secret(pid)return "abc"..pid..string.rep("x",40)end
function Net.exclude_actor_for_player()end
function Net.include_actor_for_player()end
function Net.is_player()return true end
function Net.get_player_mugshot()return {texture_path="p.png",animation_path="p.animation"} end
Async={}
function Async.promisify(co)
    local packed=table.pack(coroutine.resume(co))
    if not packed[1] then return {error=packed[2]} end
    return {results=packed}
end
function Async.await(p)
    if type(p)~="table" then return p end
    if p.error then error(p.error) end
    if p.results then return table.unpack(p.results,2,p.results.n) end
    return p
end
function Async.message_player(_,msg)check(type(msg)=="string","invalid message");messages[#messages+1]=msg;return true end
function Async.question_player(_,msg)eq(msg,"","question prompt must be separate");return choice end
function Async.quiz_player()return 0 end
function Async.sleep()return true end
eznpcs=require(root.."eznpcs/eznpcs")
local registry=require(root.."object_registry")
local cache=require(root.."ezcache")
local quests=require(root.."ezquests")
local bus=require(root.."ezbus")
local helpers=require(root.."helpers")
eznpcs.add_event({name="test_error",action=function() error("intentional failure") end})
-- preload all actual map NPCs while retaining same IDs and root link validity.
registry.load_all()
eznpcs.load_npcs()
local globals=0
for area,list in pairs(areas) do
    for _,o in ipairs(list) do
        if o.type=="NPC" or o.type=="Liberation Ability Prog" then
            local p=o.custom_properties
            if p["Player Exclusive"]~="true" and not p["Quest Exclusive"] and p["Template Only"]~="true" then
                local b=eznpcs.get_bot_for_placeholder(area,o.id)
                check(b,"missing bot "..area..":"..o.id)
                check(eznpcs.get_bot_record(b).first_dialogue,"missing dialogue "..area..":"..o.id)
                globals=globals+1
            end
        end
    end
end
eq(next_bot,globals,"no duplicates preloading")
eznpcs.load_npcs()
eq(next_bot,globals,"idempotent scan")
check(cache.get_object_by_id_cached("compat_a",10),"cached root missing")
eq(Net.get_object_by_id("compat_a",10),nil,"Dialogue data should be removed from map")
local function interact(id, button)
    messages={}
    local bot=eznpcs.resolve_bot("compat_a",id,"p")
    check(bot,"missing test bot "..id)
    eznpcs.handle_actor_interaction("p",bot,button)
    check(not locks.p,"input lock leaked")
end
interact(1,0);eq(messages[1],"hello");eq(messages[2],"Choose?");eq(messages[3],"yes")
choice=0;interact(1,0);eq(messages[3],"no")
interact(1,1);eq(#messages,0,"non-primary button ignored")
interact(22,0);eq(log_errors,1,"dialogue failure caught")
interact(23,0);eq(messages[1],"late text")
interact(24,0);eq(messages[1],"no");eq(item_count,0)
item_count=1;interact(24,0);eq(messages[1],"yes");eq(item_count,0)
item_count=1;interact(31,0);eq(messages[1],"no");eq(item_count,1,"failed multi-item check must not consume")
eq(quests.get_player_quest_state("p","Villan Hunter"),"unaccepted")
eznpcs.handle_player_join("p")
local a=eznpcs.resolve_bot("compat_a",2,"p");local b=eznpcs.resolve_bot("compat_b",2,"p")
check(a and b and a~=b,"exclusive IDs must be area-specific")
eq(eznpcs.resolve_bot("compat_a",3,"p"),nil)
await(quests.quest_event("p","Villan Hunter","accepted"));bus:emit("quest_event",{player_id="p"})
check(eznpcs.resolve_bot("compat_a",3,"p"),"quest-exclusive NPC not spawned")
await(quests.quest_event("p","Villan Hunter","WaitingForU"));bus:emit("quest_event",{player_id="p"})
eq(eznpcs.resolve_bot("compat_a",3,"p"),nil,"quest-exclusive NPC not removed")
await(quests.quest_event("p","Villan Hunter","reset"));eq(quests.get_player_quest_state("p","Villan Hunter"),"unaccepted")
await(quests.quest_event("p","Villan Hunter2","accepted"));await(quests.quest_event("p","Villan Hunter2","WaitingForU2"))
eq(quests.get_player_quest_state("p","Villan Hunter2"),"WaitingForU2")
eznpcs.handle_player_disconnect("p");eq(bots[a],nil);eq(bots[b],nil)
eq(log_errors,1,"unexpected conversation error")
-- Test waypoint movement and sparse next-link with actual tick logic.
local route=eznpcs.get_bot_record(eznpcs.resolve_bot("compat_a",4))
route.x,route.y=0,1
on_npc_reached_waypoint(route,cache.get_object_by_id_cached("compat_a",20))
eq(route.next_waypoint.id,4,"sparse Next Waypoint 3")
route.x,route.y=2,2
move_npc(route,0.25)
check(route.x<2 and route.y<2,"walk needs to move toward target in negative axes")
local d=require(root.."direction");eq(d.from_offset(-1,0),"Up Left")
check(helpers.extract_numbered_properties({custom_properties={["Text 27"]="late"}},"Text ")[27]=="late")
print("PASS: "..globals.." global NPC records, registry cache, root dialogue, branches, error cleanup, sparse items/text/routes, area-exclusive IDs, quest lifecycle, movement.")
