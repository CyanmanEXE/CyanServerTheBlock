-- Actual tournament manager, core, and state; mock UI/battle and authored board.
local choice,started
local area={A="hub",B="hub",C="hub",D="hub"}
local live={A=true,B=true,C=true,D=true}
local board={id=1,type="Tournament Board",custom_properties={["Board Type"]="hosted"}}
Net={
    is_player=function(pid) return live[pid]==true end,
    get_player_area=function(pid) return area[pid] end,
    get_player_name=function(pid) return pid end,
    get_player_secret=function(pid) return "secret-"..pid end,
    get_player_mugshot=function() return {} end,
    list_areas=function() return {"hub"} end,
    list_objects=function() return {1} end,
    get_object_by_id=function() return board end,
    message_player=function() end,
    on=function() end
}
Async={
    promisify=function(co) local ok,err=coroutine.resume(co); assert(ok,err) end,
    await=function(v) return v end, sleep=function() end,
    quiz_player=function() return choice end
}
package.preload["scripts/net-game-tourney/tournament-flow"]=function() return {
    run_tournament=function(id) started=id end,handle_player_disconnect=function() end
} end
package.preload["scripts/net-game-tourney/tournament-ui"]=function() return {} end
package.preload["scripts/net-game-tourney/tournament-npcs"]=function() return {
    get_unique_random_npcs=function(_,n) local a={} for i=1,n do a[i]={id="NPC"..i,name="NPC"..i,type="npc"} end return a end,
    cleanup_tournament_npcs=function() end
} end
package.preload["scripts/net-game-tourney/ui-pos"]=function() return {
    get_mugshot_positions=function() local a={} for i=1,8 do a[i]={x=i,y=1} end return a end
} end
local L=require("scripts/ezlibs-scripts/ezlobby")
local Manager=require("scripts/net-game-tourney/tournament-manager")
local State=require("scripts/net-game-tourney/tournament-state")
Manager.init()
local function interact(pid,response) choice=response; Manager.handle_board_interaction(pid,board,"hub") end
local function lobby() return Manager.get_queue("hub",1).lobby end
-- Hosted board config uses "Board Type"; accept actual authored spelling below.
assert(Manager.get_queue("hub",1).board_type=="hosted")
interact("A",0); interact("B",0); interact("C",1)
assert(lobby().host_id=="A" and #lobby().player_ids==2 and #lobby().spectator_ids==1)
local other=assert(L.create("footbomb")); assert(not L.join(other.id,"A"))
interact("A",1); assert(lobby().host_id=="B")
interact("B",2); assert(started)
local t=assert(State.get_tournament(started)); assert(#t.participants==8 and t.spectators.C)
assert(lobby().state=="active")
interact("D",0); assert(t.spectators.D)
assert(not L.join(other.id,"D"))
t.config.on_complete(started,nil,nil)
assert(lobby().state=="open" and #lobby().player_ids==0 and not L.get_for_player("B") and not L.get_for_player("C"))
State.delete_tournament(started)
assert(L.join(other.id,"B"))
L.finish(other.id)
print("PASS: actual tournament board registration, spectators, host migration, NPC fill, launch and completion")
