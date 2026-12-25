-- Offline regression for the human boss and command preview rules.
local prefix="scripts/ezlibs-custom/nebulous-liberations/liberations/"
local function mock(name,value) package.preload[name]=function() return value end end
local states={B={max=1000,hp=900},P={max=500,hp=400},Q={max=500,hp=500}}
local players={B=true,P=true,Q=true}
local bots={M=true,X=true}
local writes,dispatches,centers,bot_ops=0,0,0,0
local coords={B={x=2.5,y=2.5,z=0}}
Net={
    is_player=function(id) return players[id]==true end,
    get_player_area=function() return "arena" end,
    is_player_battling=function() return false end,
    is_bot=function(id) return bots[id]==true end,
    get_tile=function(_,x,y,z) return {gid=(z==0 and x>=0 and x<=5 and y>=0 and y<=5) and 1 or 0} end,
    animate_bot=function() bot_ops=bot_ops+1 end,
    set_bot_direction=function() bot_ops=bot_ops+1 end,
    get_bot_direction=function() return "Up Right" end,
    animate_player=function() end,
    get_player_position=function(id) return coords[id] end,
    animate_player_properties=function(id,f)
        assert(id=="B" and f[1].duration==0);local p=f[1].properties
        coords[id]={x=p[1].value,y=p[2].value,z=p[3].value};centers=centers+1
    end,
}
Async={}
function Async.create_promise(executor)
    local done,value,list=false,nil,{}
    local p={and_then=function(f) assert(type(f)=="function");if done then f(value) else list[#list+1]=f end end}
    executor(function(v) assert(not done);done,value=true,v;for _,f in ipairs(list) do f(v) end end)
    return p
end
function Async.await(p)
    local done,value=false,nil
    local co=coroutine.running()
    p.and_then(function(v) value=v;if not done then done=true else assert(coroutine.resume(co,v)) end end)
    if done then return value end
    done=true;return coroutine.yield()
end
function Async.sleep() return Async.create_promise(function(r) r(true) end) end
local memory={
    get_effective_player_health=function(id) return states[id].max,states[id].hp end,
    set_player_health_state=function(id,max,current,persist)
        assert(persist==false,"versus HP must be temporary")
        assert(players[id]);writes=writes+1;states[id]={max=max,hp=current};return true
    end
}
mock("scripts/ezlibs-scripts/ezmemory",memory)
mock(prefix.."hp_indicators",{update_enemy_hp=function() end,update_player_hp=function() end})
mock("scripts/player-interface/main",{acquire_capture=function() end,release_capture=function() end})
local function wrapper(id,x,y)
    return {id=id,x=x,y=y,z=0,is_battling=function(self) return self.resolve_battle~=nil end}
end
local attacker,boss=wrapper("P",2.5,.5),wrapper("B",2.5,2.5)
local lobby={
    can_start_battles=function(ids,session) assert(ids[1]=="P" and ids[2]=="B" and session.lobby_id=="L");return true end,
    initiate_pvp=function(a,b,opts)
        assert(a=="P" and b=="B" and opts.native and opts.session.activity=="nebulous-liberations")
        assert(attacker.resolve_battle and boss.resolve_battle,"reserve both before dispatch")
        assert(opts.prepare())
        dispatches=dispatches+1
        return true
    end
}
mock("scripts/activityAPI/lobby",lobby)
local V=require(prefix.."versus_battle")
local Actor=require(prefix.."enemy_actor")
local Direction=require("scripts/libs/direction")
local S=require(prefix.."selection")
-- Selection collision and preview geometry have identical coordinates for
-- asymmetric patterns in every supported orientation.
for _,direction in ipairs({Direction.UP_RIGHT,Direction.UP_LEFT,Direction.DOWN_RIGHT,Direction.DOWN_LEFT}) do
    local s=S:new({});s:set_filter(function() return true end)
    s:set_shape({{1,0,1},{0,1,0}},1,-2)
    s:move({x=3,y=3,z=0},direction)
    local mapped={}
    for _,p in ipairs(s:cells()) do mapped[("%d:%d"):format(p.x,p.y)]=true end
    for x=-1,7 do for y=-1,7 do
        assert(s:is_within(x,y,0)==(mapped[("%d:%d"):format(x,y)]==true),"preview mismatch")
    end end
end
local m={area_id="arena",commander_player=boss,commander_id="B",lobby_id="L",enemies={},player_sessions={},
    boss_definitions={{group_id="boss",object_id=1}}, set_versus_result=function(self,r) self.versus_result=r end}
local e={id="B",player_id="B",instance=m,x=2,y=2,z=0,health=1000,max_health=1200,is_boss=true,ai_type="simple_charge",direction=Direction.UP_RIGHT}
local minion={id="M",instance=m,x=1,y=1,z=0,health=50,source_dark_hole={custom_properties={["Boss ID 1"]="boss"}}}
local unrelated={id="X",instance=m,x=4,y=4,z=0,health=50,source_dark_hole={custom_properties={["Boss ID 1"]="other"}}}
m.boss=e;m.enemies={e,minion,unrelated}
local s={player=attacker,max_health=600,health=450,is_active=function() return not m.versus_result end,paralyze=function(self) self.paralyzed=true end}
m.player_sessions.P=s
local q={player=wrapper("Q",3.5,2.5),max_health=600,health=500,is_active=function() return true end}
m.player_sessions.Q=q

mock(prefix.."enemy_helpers",{can_move_to=function(_,x,y,z,moving)
    for _,piece in ipairs(m.enemies) do if piece~=moving and piece.x==x and piece.y==y and piece.z==z then return false end end
    return true
end})
mock(prefix.."enemy_templates",{command_attack_kind=function(en) return en.ai_type end,ai={}})
mock(prefix.."ai/patterned_attack",{})
local R=require(prefix.."commander_rules")
assert(R.controlled(m,e) and R.controlled(m,minion) and not R.controlled(m,unrelated))
e.selection={selection=S:new(m)};e.selection.selection:set_shape({{1},{1}},0,0)
local path=R.moves(m,e)
assert(#path>0)
for _,dest in ipairs(path) do
    assert(#dest.path<=2)
    for _,step in ipairs(dest.path) do assert(not(step.x==3 and step.y==2),"occupied player tile") end
end
local cells,hits=R.preview(m,e,{direction=Direction.UP_RIGHT})
assert(#cells==2 and #hits==1 and hits[1]==s)
assert(R.valid_attack(m,e,{direction=Direction.UP_RIGHT}))
assert(not R.valid_attack(m,e,{direction=Direction.DOWN_LEFT}))
-- The boss is a PLAYER, not a duplicate bot. Warp fallback uses zero-duration frames.
local ok,err=coroutine.resume(coroutine.create(function()
    assert(Actor.warp_player(e,2,3,0,Direction.DOWN_LEFT))
end));assert(ok,err)
assert(e.x==2 and e.y==3 and coords.B.y==3.5 and centers==1 and bot_ops==0)
assert(V.snapshot(m,boss) and V.snapshot(m,attacker))
assert(V.sync_boss(m) and states.B.max==1200 and states.B.hp==1000)
local D=require(prefix.."darkloid")
D.init(m,{})
D.enemy(m,e,true)
m.combat:register(s,{team="liberators"})
-- Both actual battle reports are required, and second challenge is rejected.
local won,why
local co=coroutine.create(function() won,why=V.challenge(m,s,e) end)
assert(coroutine.resume(co));assert(dispatches==1 and m.versus_duel)
local busy,reason=V.challenge(m,s,e);assert(not busy and reason=="busy")
local callback=attacker.resolve_battle;attacker.resolve_battle=nil
callback({reason=2,health=0})
assert(m.versus_duel and states.B.hp==1000)
callback=boss.resolve_battle;boss.resolve_battle=nil
callback({reason=1,health=750})
assert(coroutine.status(co)=="dead" and not won and why=="resolved")
assert(m.darkloid.team.points==4 and m.darkloid.progress==50)
m.darkloid,m.combat=nil,nil
assert(s.health==0 and s.paralyzed and e.health==750 and states.B.hp==750)
assert(V.outcome({reason=1},{reason=1})==nil and V.outcome({reason=1},{reason=2})=="liberator")
assert(V.outcome({reason=1},{reason=2,missing_battle_results=true})==nil)
s.health=400;s.paralyzed=false
co=coroutine.create(function() won,why=V.challenge(m,s,e) end)
assert(coroutine.resume(co));assert(dispatches==2)
callback=boss.resolve_battle;boss.resolve_battle=nil;callback({reason=2,health=0})
callback=attacker.resolve_battle;attacker.resolve_battle=nil;callback({reason=1,health=200})
assert(won and why=="resolved" and states.B.hp==0 and states.P.hp==200)
V.restore(m,"B");V.restore(m,"P")
assert(states.B.hp==900 and states.B.max==1000 and states.P.hp==400 and states.P.max==500)
assert(V.valid_hp(3000)==3000 and not V.valid_hp(0) and not V.valid_hp(10000))
print("PASS: real player actor, command ownership and movement, exact preview, reserved PvP, two-sided HP, restoration")

-- Drive the actual command menu coroutine through a piece, its replacement
-- action menu, movement choice, Back, and End phase. All menu promises use
-- the native dot-listener convention.
local root={alive=true}
local camera={slide_to=function(_,x,y,z) centers=centers+1 end,move_to=function() end}
function root:camera() return camera end
function root:poll() return {events={}} end
function root:on_suspend(fn) self.suspended=fn end
function root:on_resume(fn) self.resumed=fn end
function root:guard_input() return true end
function root:is_current() return self.alive end
function root:input() return {},self end
function root:on_close(fn) self.closed=fn end
function root:is_alive() return self.alive end
function root:close() self.alive=false;if self.closed then self.closed() end end
package.loaded["scripts/player-interface/main"].begin=function(id,opts)
    assert(id=="B" and opts.camera=="exclusive");return root
end
local logger={warn_data=function() end,error_data=function() end}; logger.register_subsystem=function() return logger end; mock("scripts/logger/logger",{register=function() return logger end})
mock(prefix.."preloader",{ensure_paths=function() return false end})
local marks,excluded=0,0
Net.get_tileset=function(_,p) return {first_gid=p:find("attack indicator",1,true) and 20 or 10} end
Net.create_object=function(_,o) marks=marks+1;return marks end
Net.exclude_object_for_player=function(id) assert(id=="P" or id=="Q");excluded=excluded+1 end
Net.remove_object=function() end
Net.get_player_name=function(id) return id end
m.players={attacker,q.player}
e.health=700;e.x=2;e.y=2;e.display_name="Human Boss"
m.versus_result=nil
local Helpers=package.loaded[prefix.."enemy_helpers"]
Helpers.movement_style=function() return "warp" end
Helpers.reposition=function(_,piece,x,y,z,d)
    piece.x,piece.y,piece.z=x,y,z
    return Async.create_promise(function(resolve) resolve(true) end)
end
local menu_calls,state={},nil
local next_choices={"1","move","move","back","end"}
mock("scripts/net-games/menuAPI/main",{
    select=function(id,spec)
        assert(id=="B" and spec.parent_session==root and spec.visible_rows==4)
        menu_calls[#menu_calls+1]=spec.title
        local chosen=table.remove(next_choices,1)
        assert(chosen)
        local row
        for i,r in ipairs(spec.rows) do
            if r.id==chosen then assert(r.enabled~=false);row=i;break end
        end
        assert(row,"missing selected row "..chosen)
        state={control_session={parent=root},rows=spec.rows,cursor=row}
        return Async.create_promise(function(resolve) resolve(chosen) end)
    end,
    get_state=function() return state end
})
-- The fully integrated real Input/renderer test is in test_slice_fit.
-- Here make a deliberate accept on the next mission tick.
mock("scripts/net-games/menuAPI/input",{
    guard=function() return true end,
    step=function() return false,true,nil,false,false end,
})
local Commander=require(prefix.."commander")
assert(Commander.prepare(m))
local co=coroutine.create(function() assert(Commander.run(m)) end)
local ok,err=coroutine.resume(co);assert(ok,err)
assert(coroutine.status(co)=="suspended" and m.commander.selector)
Commander.tick(m,.25)
assert(coroutine.status(co)=="dead" and #next_choices==0)
assert(table.concat(menu_calls,"|")=="Choose Piece|Human Boss|Move Human Boss|Human Boss|Choose Piece")
assert(marks>0 and excluded==marks*2 and centers>2)
Commander.stop(m);assert(not root.alive and not m.commander.active and #m.commander.objects==0)
print("PASS: managed piece menu flow, movement, back navigation, private indicator cleanup")

-- Main and piece survey menus, idle L, forced closure and the existing
-- decision timeout use the same child camera without spending unit actions.
local Control=package.loaded["scripts/player-interface/main"]
local survey_camera={is_active=false,exit_remaining=0}
local origins={}
local root_centers={}
local preview_slides={}
local raw_slide=camera.slide_to
camera.slide_to=function(self,...)
    preview_slides[#preview_slides+1]=#menu_calls
    return raw_slide(self,...)
end
local l_pressed=false
function root:poll()
    if l_pressed then l_pressed=false;return {events={{name="survey",state=1}}} end
    return {events={}}
end
function root:is_current() return self.alive and not survey_camera.is_active end
function root:guard_input() return true end
camera.move_to=function(_,x,y,z) root_centers[#root_centers+1]={x=x,y=y,z=z} end
Control.CameraMode={PlayerControlled=1}
Control.get_camera_controller=function() return survey_camera end
Control.activate_free_camera=function(id,mode,lock,options)
    assert(id=="B" and mode==1 and lock and options.parent==root)
    origins[#origins+1]=options.start_position
    survey_camera.input_session={parent=root}
    survey_camera.is_active=true
    return true
end
local survey_policy={update_hint=function()end,remove_hint=function()end,activate_survey=function(mission,id,options)
    assert(mission==m and options.parent==root,"commander must use mission survey entry")
    return Control.activate_free_camera(id,Control.CameraMode.PlayerControlled,true,options)
end}
-- Commander holds the loaded policy, so patch its methods rather than
-- replacing a cached module after require.
local loaded_policy=require(prefix.."free_camera")
for k,v in pairs(survey_policy) do loaded_policy[k]=v end
Control.deactivate_free_camera=function()
    survey_camera.is_active=false;survey_camera.input_session=nil
    return true
end
local function user_exit()
    survey_camera.input_session.survey_user_exit=true
    local before=#root_centers
    Control.deactivate_free_camera()
    survey_camera.exit_remaining=.20
    Commander.tick(m,.10)
    assert(m.commander.survey,"menu reopened before exit guard ended")
    assert(#root_centers==before,"commander overwrote native self tracking")
    survey_camera.exit_remaining=0
    local reopened=#menu_calls+1
    local previous_slides=#preview_slides
    Commander.tick(m,.20)
    for i=previous_slides+1,#preview_slides do
        assert(preview_slides[i]~=reopened,"initial command menu preview replaced native self tracking")
    end
end
root.alive=true;m.commander=nil;m.begin_started=true;m.updating=true
assert(Commander.prepare(m))
next_choices={"free_camera","2","free_camera","back","end"}
menu_calls={}
co=coroutine.create(function() assert(Commander.run(m)) end)
assert(coroutine.resume(co))
assert(m.commander.survey.piece==e and survey_camera.is_active)
assert(origins[1].x==e.x+.5 and origins[1].y==e.y+.5)
user_exit()
assert(m.commander.survey.piece==minion and survey_camera.is_active)
assert(origins[2].x==minion.x+.5 and origins[2].y==minion.y+.5)
user_exit()
assert(coroutine.status(co)=="dead" and #next_choices==0)
assert(table.concat(menu_calls,"|")=="Choose Piece|Choose Piece|Enemy|Enemy|Choose Piece")
m.updating=false;l_pressed=true
Commander.tick(m,.1)
assert(m.commander.survey.piece==e and survey_camera.is_active)
user_exit()
assert(not m.commander.survey and root:is_current())
-- A phase transition closes the survey immediately, before menu ownership.
l_pressed=true;Commander.tick(m,.1)
assert(m.commander.survey)
m.updating=true
Commander.close_free_camera(m)
assert(not m.commander.survey and root:is_current())
-- Existing timeout continues to run while surveying.
next_choices={"free_camera"}
co=coroutine.create(function() assert(Commander.run(m)) end)
assert(coroutine.resume(co))
assert(m.commander.survey)
Commander.tick(m,91)
assert(coroutine.status(co)=="dead" and not m.commander.survey and root:is_current())
-- Native PvP reserves both wrappers and closes an ongoing survey before
-- dispatch. ShoulderL is ignored during the duel.
m.updating=false;l_pressed=true;Commander.tick(m,.1)
assert(m.commander.survey and survey_camera.is_active)
s.health=400;e.health=700
co=coroutine.create(function() won,why=V.challenge(m,s,e) end)
assert(coroutine.resume(co))
assert(m.versus_duel and not m.commander.survey and not survey_camera.is_active)
l_pressed=true;Commander.tick(m,.1)
assert(not survey_camera.is_active)
callback=attacker.resolve_battle;attacker.resolve_battle=nil;callback({reason=2,health=0})
callback=boss.resolve_battle;boss.resolve_battle=nil;callback({reason=1,health=650})
assert(coroutine.status(co)=="dead" and why=="resolved")
Commander.stop(m)
assert(not survey_camera.is_active and not root.alive)
print("PASS: both survey menus, idle L, origins, guarded return, phase cancellation, timeout and PvP handoff")
