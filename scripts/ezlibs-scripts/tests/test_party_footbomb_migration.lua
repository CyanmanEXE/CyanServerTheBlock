-- Actual FootBomb matchmaking entry logic; stub field construction, visuals and engine.
local areas={A="hub",B="hub",C="hub",D="hub"}
local callbacks={}
Net={is_player=function(pid) return areas[pid]~=nil end,
    get_player_area=function(pid) return areas[pid] end,
    get_player_secret=function(pid) return "s-"..pid end,
    list_areas=function() return {"hub","template"} end,
    list_objects=function() return {} end,
    clone_area=function() return true end,remove_area=function() return true end,
    message_player=function() end,on=function(_,event,callback) callbacks[event]=callback end}
Async={promisify=function(co) local ok,err=coroutine.resume(co); assert(ok,err) end,
    await=function(v) return v end,sleep=function() end}
local logger={info=function() end}; logger.register_subsystem=function() return logger end
package.preload["scripts/logger/logger"]=function() return {register=function() return logger end} end
for _,name in ipairs({"scripts/player-interface/main","scripts/net-games/main","scripts/net-games/ui-safe",
    "scripts/ezlibs-scripts/ezexplosions","scripts/displayer/text-layout","scripts/boom/main",
    "scripts/ezlibs-scripts/ezbus","scripts/world-attachment","scripts/ezlibs-custom/footbomb/sfx_driver"}) do
    package.preload[name]=function() return {} end
end
package.preload["scripts/ezlibs-scripts/object_registry"]=function() return {register_handler=function() end} end
package.preload["scripts/displayer/displayer"]=function() return {Builder={sliceStyle9=function() return {} end}} end
local mode,join=1,0
package.preload["scripts/ezlibs-custom/footbomb/referee_menu"]=function()
    return {select_mode=function() return mode end,select_join=function() return join end,
        select_waiting=function() return 0 end,configure=function() return {points_to_win=5,grace_enabled=true} end}
end
local L=require("scripts/activityAPI/lobby")
local P=require("scripts/activityAPI/party")
local M=require("scripts/activityAPI/map")
local FootBomb=require("scripts/ezlibs-custom/footbomb/main")
local State=require("scripts/ezlibs-custom/footbomb/state")
local function up(fn,key,new)
    for i=1,100 do local k,v=debug.getupvalue(fn,i); if not k then break end
        if k==key then if new then debug.setupvalue(fn,i,new) end; return v end
    end
    error("Missing upvalue: "..key)
end
local interaction=up(FootBomb.handle_actor_interaction,"begin_interaction")
up(interaction,"await_player_message",function() end)
up(interaction,"get_area_role",function() return "other" end)
local join_waiting=up(interaction,"join_waiting_match")
local roster,match_mode
local launch=function(r,_,_,how) roster=r; match_mode=how; L.commit(r.id,"field"); return true end
up(join_waiting,"launch_match",launch)
up(up(interaction,"launch_npc_match"),"launch_match",launch)
State.npc_refs.hub={ref1={object={id=1,custom_properties={}},npc={}},ref2={object={id=2,custom_properties={}},npc={}}}
FootBomb.handle_actor_interaction("A","ref1",0)
FootBomb.handle_actor_interaction("C","ref2",0)
assert(L.find("footbomb","3:hub:1").host_id=="A")
assert(L.find("footbomb","3:hub:2").host_id=="C")
FootBomb.handle_actor_interaction("B","ref1",0)
assert(roster.host_id=="A" and #roster.player_ids==2 and roster.player_ids[2]=="B")
assert(not L.find("footbomb","3:hub:1"),"new match can wait at the same referee")
FootBomb.handle_actor_interaction("C","ref2",0)
assert(not L.find("footbomb","3:hub:2"),"host cancels existing reservation")
L.finish(roster.id)
-- The NPC path previously passed an incompatible tournament party_id to
-- EzLobby.create. Exercise both a tagged social party and a waiting board.
local tagged=assert(P.create("A",{activity="tournament",visibility="public"}))
assert(P.join("B",tagged.id))
local queue=assert(L.create("tournament",{key="test-board",max_players=8,persistent=true,require_ready=false}))
assert(L.join(queue.id,"A")); assert(L.join(queue.id,"B"))
mode=0
FootBomb.handle_actor_interaction("A","ref1",0)
assert(match_mode=="npc" and roster.activity=="footbomb" and roster.player_ids[1]=="A" and not roster.party_id)
assert(not P.get_for_player("A") and P.get(tagged.id).leader_id=="B")
assert(#L.get(queue.id).player_ids==1 and L.get(queue.id).host_id=="B")
L.finish(roster.id)
FootBomb.handle_actor_interaction("B","ref1",0)
assert(match_mode=="npc" and roster.player_ids[1]=="B" and not P.get(tagged.id))
assert(#L.get(queue.id).player_ids==0)
L.finish(roster.id)
-- Active tournaments cannot be abandoned by interacting with the NPC.
assert(L.join(queue.id,"C")); assert(L.begin(queue.id,"C")); assert(L.commit(queue.id,"tournament"))
local stale=roster
FootBomb.handle_actor_interaction("C","ref1",0)
assert(roster==stale and L.get_for_player("C").id==queue.id)
L.finish(queue.id)
-- Verify FootBomb event fan-out does not unregister another activity's players.
local other=assert(M.create("template","other",{player_ids={"D"},metadata={game="nebulous-liberations"}}))
FootBomb.handle_player_transfer("D")
assert(M.get_for_player("D")==other)
FootBomb.handle_player_disconnect("D")
assert(M.get_for_player("D")==other)
M.remove(other.id)
print("PASS: actual FootBomb referee flow, concurrent per-referee lobbies, guest join, host cancel and scoped ownership")

-- Drive actual FootBomb selection transitions with the presentation and
-- confirmation result stubbed. The real input and child MenuAPI session are
-- separately exercised in the MenuAPI synthetic-asset integration fixture.
local tick=assert(callbacks.tick)
local confirm_bomb=up(tick,"confirm_bomb_selection")
local confirm_navi=up(tick,"confirm_navi_selection")
local back_to_bomb=up(tick,"back_to_bomb_selection")
local cycle_bomb=up(tick,"cycle_bomb_skin")
local confirm_direction=up(tick,"confirm_direction_selection")
local begin_match=up(confirm_navi,"try_begin_match")
local start_direction=up(begin_match,"start_direction_selection")
local finish_directions=up(confirm_direction,"finish_direction_selection_if_ready")
local accept=false
local responder=function() return accept end
up(confirm_navi,"await_selector_confirmation",responder)
-- Keep the actual selector drawing/hiding logic and record the text calls.
-- Synthetic metrics deliberately force the long Back prompt to fit/shrink.
local games=require("scripts/net-games/main")
local text_layout=require("scripts/displayer/text-layout")
local ui_safe=require("scripts/net-games/ui-safe")
local config=require("scripts/ezlibs-custom/footbomb/constants")
local text_by_id, previews, panels={},{},{}
local displayer=require("scripts/displayer/displayer")
displayer.SlicedPanel={
    create=function(pid,id,text,x,y,style,opts)
        panels[id]={x=x,y=y,width=opts.width,height=opts.height,text=text}
        assert(opts.slice_options.fit_x and opts.slice_options.fit_y)
        assert(opts.slice_options.opacity == config.UI.SELECTOR_PANEL_OPACITY)
        assert(not opts.color or opts.color.a == 255)
        assert(x>=0 and y>=0 and x+opts.width<=480 and y+opts.height<=320)
        text_by_id[id]={text=text,x=(x+opts.padding)/2,y=(y+opts.padding)/2,scale=opts.scale}
        return {getSize=function() return opts.width,opts.height end}
    end,
    remove=function(pid,id) panels[id]=nil; text_by_id[id]=nil end,
}
text_layout.measureLine=function(text,opts) return #text*4*opts.scale end
text_layout.measure=function(text,opts)
    return {width=text_layout.measureLine(text,opts),height=12*opts.scale/2}
end
games.draw_text=function(id,pid,text,x,y,z,font,scale)
    text_by_id[id]={text=text,x=x,y=y,font=font,scale=scale}
end
games.remove_text=function(id) text_by_id[id]=nil end
games.add_ui_element=function() end
games.remove_ui_element=function() end
ui_safe.draw=function(pid,id,texture) previews[id]=texture; return true end
ui_safe.erase=function(pid,id) previews[id]=nil end
up(confirm_direction,"show_direction_selector_ui",function() end)
local begins,resolves=0,0
up(confirm_navi,"try_begin_match",function() begins=begins+1 end)
up(finish_directions,"resolve_round_winner",function() resolves=resolves+1 end)
local control={poll=function() return {events={}} end,on_suspend=function() end,on_resume=function() end,input=function() return nil end,is_current=function() return true end,is_alive=function() return true end,guard_input=function() return true end}
local function rep(pid,slot)
    areas[pid]="field"
    local r={instance_id="field",area_id="field",slot=slot,bomb_skin_index=2,skin_index=2,control=setmetatable({},{__index=control}),
        skin_text_id=pid.."skin",confirm_prompt_text_id=pid.."confirm",back_prompt_text_id=pid.."back",
        bomb_skin_text_id=pid.."ballname",bomb_confirm_prompt_text_id=pid.."ballconfirm",bomb_preview=pid.."preview"}
    State.player_representations[pid]=r
    return r
end
local a,b=rep("A",1),rep("B",2)
local bots={{role="Kicker"},{role="Defender"},round_number=1,power_rules={powerups_enabled=false}}
State.instance_bots.field=bots
confirm_bomb("A",a)
assert(a.bomb_selection_confirmed and a.selector_input.phase=="navi")
local prompt=assert(text_by_id[a.back_prompt_text_id])
assert(prompt.text==config.UI.BACK_PROMPT and prompt.scale>0 and prompt.scale<=config.UI.BACK_PROMPT_SCALE)
local size=text_layout.measure(prompt.text,{scale=prompt.scale})
assert(math.abs(prompt.x+size.width/2-config.UI.SCREEN_WIDTH/2)<=1, "Back prompt not centered")
assert(prompt.y+size.height<=config.UI.SCREEN_HEIGHT and prompt.y>config.UI.SCREEN_HEIGHT-20, "Back prompt not at bottom")
assert(size.width<=config.UI.SCREEN_WIDTH-2*config.UI.BACK_PROMPT_MARGIN+0.001)

-- Actual tick dispatch sends Navi Back to the ball picker without changing
-- either preview index, and removes the Navi-only footer.
local selector_input=require("scripts/ezlibs-custom/footbomb/selector_input")
local original_poll=selector_input.poll
selector_input.poll=function(r) if r==a then return "navi","back" end end
tick({delta_time=.08})
selector_input.poll=original_poll
assert(not a.bomb_selection_confirmed and not a.selection_confirmed and a.selector_input.phase=="bomb")
assert(a.bomb_skin_index==2 and a.skin_index==2 and not text_by_id[a.back_prompt_text_id])
assert(panels[a.bomb_skin_text_id] and not panels[a.back_prompt_text_id])
assert(previews[a.bomb_preview]:find("default%-skin%.png$"), "previous ball preview was not restored")
cycle_bomb("A",1)
assert(a.bomb_skin_index==3 and previews[a.bomb_preview]:find("pokemon%.png$"))
assert(panels[a.bomb_skin_text_id].text==require("scripts/ezlibs-custom/footbomb/bomb_options")[3].name)
confirm_bomb("A",a)
assert(a.bomb_selection_confirmed and a.selector_input.phase=="navi" and a.skin_index==2)
assert(not previews[a.bomb_preview] and text_by_id[a.back_prompt_text_id])
assert(not panels[a.bomb_skin_text_id] and panels[a.skin_text_id] and panels[a.confirm_prompt_text_id])
confirm_navi("A",a)
assert(not a.selection_confirmed and not a.confirming and a.selector_input.phase=="navi" and begins==0)
assert(text_by_id[a.back_prompt_text_id], "Back hint not restored after No")
accept=true; confirm_navi("A",a)
assert(a.selection_confirmed and a.confirmed_skin_index==2 and a.bomb_skin_index==3 and not a.selector_input and begins==1)
assert(not text_by_id[a.back_prompt_text_id], "Back hint survived confirmation")
confirm_navi("A",a); back_to_bomb("A",a)
assert(begins==1 and a.bomb_selection_confirmed and a.selection_confirmed)
b.bomb_selection_confirmed=true; b.selection_confirmed=true
bots.match_started=true
local humans={{player_id="A",rep=a},{player_id="B",rep=b}}
start_direction("field",humans)
assert(a.selector_input.phase=="direction" and b.selector_input.phase=="direction")
confirm_direction("A",a)
assert(a.direction_selection_active and not a.direction_selection_confirmed and resolves==0)
a.selected_direction="Left"; accept=false; confirm_direction("A",a)
assert(a.direction_selection_active and a.selected_direction=="Left" and a.selector_input.phase=="direction")
accept=true; confirm_direction("A",a)
assert(a.direction_selection_confirmed and not a.selector_input and resolves==0)
b.selected_direction="Right"; confirm_direction("B",b)
assert(b.direction_selection_confirmed and bots.directions_resolved and resolves==1)
assert(bots[1].direction_choice=="Left" and bots[2].direction_choice=="Right")
confirm_direction("B",b); assert(resolves==1)
bots.round_number=2; start_direction("field",humans)
assert(a.selected_direction==nil and not a.direction_selection_confirmed and a.selector_input.phase=="direction")
a.selected_direction="Up"
up(confirm_direction,"await_selector_confirmation",function()
    State.player_representations.A=nil -- async response after departure
    return true
end)
confirm_direction("A",a)
assert(not a.direction_selection_confirmed and resolves==1)
print("PASS: actual FootBomb selector phase transitions, Back/preserved and changed skins, centered footer lifecycle, rejected/accepted Navi, two-player round, next-round reset, stale confirmation")
