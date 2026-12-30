-- Actual liberation camera, prompt, MenuAPI, input, control and sliced renderer.
-- Run from server root with texlua; only native Net and font/asset metrics are mocked.
package.path = './?.lua;./?/init.lua;' .. package.path
local live, allocated, glyphs, sprites, listeners = {}, {}, {}, {}, {}
local area,positions,bots,battle,widgets,locks,hud={},{},{},{},{},{},{}
local moves,follow,slides=0,0,0
local tracked,track_requests={},0
local native_target,camera_unlocks={},0
local view_mode,native_position={},{}
local native_slides={}
local overlapping_slides=0
local draws = 0
local sprite_textures,draw_assets = {},{}
Net = {}
function Net:on(name, cb) listeners[name]=listeners[name] or {}; table.insert(listeners[name],cb) end
local function emit(name,event) for _,cb in ipairs(listeners[name] or {}) do cb(event or {}) end end
function Net.is_player(id) return area[id]~=nil end
function Net.get_player_area(id) return area[id] end
function Net.get_player_position(id) return positions[id] end
function Net.get_player_name(id) return id=="p1" and "Alpha" or id=="p2" and "Beta" or id=="boss2" and "Second Boss" or "Boss"
end
function Net.is_bot(id) return bots[id]~=nil end
function Net.get_bot_position(id) return bots[id] end
function Net.is_player_battling(id) return battle[id]==true end
function Net.is_player_in_widget(id) return widgets[id]==true end
function Net.is_player_input_locked(id) return locks[id]==true end
function Net.lock_player_input(id) locks[id]=true end
function Net.unlock_player_input(id) locks[id]=nil end
function Net.toggle_player_hud(id) hud[id]=not hud[id] end
-- Simulate the user's actual failure: a remote native actor target survives
-- an unlock and keeps pulling the view back after coordinate moves. The
-- liberation survey must never submit such a tracking request.
local ignored_moves=0
function Net.track_with_player_camera(id,actor)
    native_slides[id]=nil
    if not actor then
        follow=follow+1;tracked[id]=id;native_target[id]=id;view_mode[id]="self"
        native_position[id]=positions[id];return
    end
    track_requests=track_requests+1
    assert(area[actor] or bots[actor],"native tracking requested for missing actor")
    tracked[id]=actor;native_target[id]=actor;view_mode[id]="actor"
    native_position[id]=positions[actor] or bots[actor]
end
function Net.unlock_player_camera(id)
    camera_unlocks=camera_unlocks+1
    if native_target[id] and native_target[id]~=id then return end
    tracked[id]=nil;native_target[id]=nil;view_mode[id]="manual"
    native_slides[id]=nil
end
function Net.move_player_camera(id,x,y,z,duration)
    moves=moves+1
    if native_target[id] then ignored_moves=ignored_moves+1 end
    native_slides[id]=nil
    view_mode[id]="manual";native_position[id]={x=x,y=y,z=z}
end
function Net.slide_player_camera(id,x,y,z,duration)
    slides=slides+1;moves=moves+1;assert(duration>0)
    if native_target[id] then ignored_moves=ignored_moves+1 end
    if native_slides[id] then overlapping_slides=overlapping_slides+1 end
    local start=native_position[id] or positions[id]
    native_slides[id]={from=start,to={x=x,y=y,z=z},duration=duration,elapsed=0}
end
function Net.provide_asset_for_player() end
function Net.has_asset() return true end
function Net.player_alloc_sprite(_,id,opts) allocated[id]=opts end
function Net.player_draw_sprite(_,asset,opts) assert(allocated[asset]); live[opts.id]=opts; sprite_textures[opts.id]=allocated[asset].texture_path;draw_assets[opts.id]=asset; draws=draws+1 end
function Net.player_erase_sprite(_,id) live[id]=nil;sprite_textures[id]=nil;draw_assets[id]=nil end
function Net.player_dealloc_sprite(_,id)
    allocated[id]=nil
    for draw,asset in pairs(draw_assets) do
        if asset==id then live[draw]=nil;sprite_textures[draw]=nil;draw_assets[draw]=nil end
    end
end
local function mock(name,value) package.loaded[name]=value end
local logger=setmetatable({},{__index=function() return function() end end})
logger.register_subsystem=function() return logger end
mock('scripts/logger/logger',{register=function() return logger end,register_subsystem=function() return logger end})
mock('scripts/displayer/logging',{get=function() return logger end})
mock('scripts/net-games/logging',{get=function() return logger end})
mock('scripts/net-games/main',{})
-- Use the production TextLayout with deterministic substitute font metrics.
local Font={
    getGlyphState=function() return 'A' end,
    getVirtualAdvance=function(_,_,char,scale) return (char==' ' and 3 or 5)*(scale or 2)/2 end,
    drawGlyph=function(_,pid,_,char,x,y,opts)
        glyphs[opts.instance_id]={pid=pid,char=char,x=x,y=y,r=opts.r,g=opts.g,b=opts.b,scale=opts.scale}
        return opts.instance_id
    end,
    updateGlyph=function(_,pid,id,opts)
        local g=assert(glyphs[id])
        for k,v in pairs(opts) do g[k]=v end
    end,
    eraseGlyph=function(_,pid,id) glyphs[id]=nil end,
}
mock('scripts/displayer/font-system',Font)
local states={top_left='CORNER_UL',top='EDGE_UC',top_right='CORNER_UR',left='EDGE_CL',center='CENTER',right='EDGE_RC',bottom_left='CORNER_LL',bottom='EDGE_LC',bottom_right='CORNER_LR'}
mock('scripts/boom/main',{load=function(path)
    local out={states={}}
    local function add(state,w,h) out.states[state]={framelist={{w=w,h=h,originx=0,originy=0}}} end
    if path:find('scrollbar-track',1,true) then
        for _,state in ipairs({'TOP','EDGE_1','CENTER','EDGE_2','BOTTOM'}) do add(state,13,7) end
    else
        local size=path:find('mugshot-backdrop',1,true) and 4 or 7
        for _,state in pairs(states) do add(state,size,size) end
    end
    return out
end})
local S=require('scripts/displayer/sliced-sprite')
local D={SlicedSprite=S,Builder={},Font={
    allocateAllFontsForPlayer=function() end,
    drawGlyph=function(pid,font,char,x,y,opts) return Font:drawGlyph(pid,font,char,x,y,opts) end,
    updateGlyph=function(pid,id,opts) Font:updateGlyph(pid,id,opts) end,
    eraseGlyph=function(pid,id) Font:eraseGlyph(pid,id) end,
}}
function D:getScreenDimensions() return 480,320 end
function D.Builder.sliceStyle9(texture,anim)
    local parts={}; for key,state in pairs(states) do parts[key]={anim_state=state} end
    return {kind='9',texture_path=texture,anim_path=anim,parts=parts}
end
function D.Builder.sliceStyle5(texture,anim,_,orientation)
    local parts={}
    for i,state in ipairs({'TOP','EDGE_1','CENTER','EDGE_2','BOTTOM'}) do parts[i]={anim_state=state} end
    return {kind='5',texture_path=texture,anim_path=anim,orientation=orientation,parts=parts}
end
mock('scripts/displayer/displayer',D)


local p="p1"
local Interface=require("scripts/player-interface/main")
local Menu=require("scripts/net-games/menuAPI/main")
local prefix="scripts/ezlibs-custom/nebulous-liberations/liberations/"
local Free=require(prefix.."free_camera")
local Hint=require(prefix.."free_camera_hint")
local Palette=require(prefix.."free_camera_palette")
local mission={area_id="liberation_test",begin_started=true,players={},player_sessions={},enemies={}}
for index,id in ipairs({"p1","p2","boss","boss2"}) do
    area[id]=mission.area_id
    positions[id]={x=index,y=index+1,z=0}
    emit("player_join",{player_id=id})
    if id=="p1" or id=="p2" then
        local player={id=id,is_battling=function(self)return battle[self.id]==true end}
        local session={player=player,is_active=function(self)return area[self.player.id]==mission.area_id end}
        mission.players[#mission.players+1]=player
        mission.player_sessions[id]=session
    end
end
local enemy={id="virus",display_name="Mettaur",health=40,x=6,y=3,z=1,
    source_dark_hole={source_type="Dark Hole",custom_properties={["Boss ID 1"]="alpha"}}}
local buffed={id="buffed",display_name="BigBrute",health=80,x=7,y=3,z=1,
    source_dark_hole={source_type="Dark Hole Buffed Virus",custom_properties={["Boss ID 1"]=11}}}
local boss={id="boss",player_id="boss",is_boss=true,health=500,x=3,y=4,z=0}
local boss2={id="boss2",player_id="boss2",is_boss=true,health=500,x=4,y=5,z=0}
local other={id="other_virus",health=80,source_dark_hole={custom_properties={["Boss ID 1"]="beta"}}}
local unrelated={id="unrelated",health=80}
local legacy={id="legacy",health=80,source_dark_hole={custom_properties={}}}
local def1={group_id="alpha",object_id=11,enemy=boss}
local def2={group_id="beta",object_id=12,enemy=boss2}
boss.boss_definition=def1
boss2.boss_definition=def2
mission.boss_definitions={def1,def2}
mission.enemies={enemy,boss,buffed,boss2,other,unrelated,legacy}
for _,id in ipairs({"virus","buffed","other_virus","unrelated","legacy"}) do
    bots[id]={x=6.5,y=3.5,z=1}
end
local camera=Interface.get_camera_controller(p)
local ps=mission.player_sessions[p]
local function tick(dt)
    dt=dt or .1
    -- Model interpolated client travel before the next server tick. A
    -- new slide cannot be sent until the preceding one has finished.
    for viewer,segment in pairs(native_slides) do
        segment.elapsed=segment.elapsed+dt
        local t=math.min(1,segment.elapsed/segment.duration)
        native_position[viewer]={x=segment.from.x+(segment.to.x-segment.from.x)*t,
            y=segment.from.y+(segment.to.y-segment.from.y)*t,
            z=segment.from.z+(segment.to.z-segment.from.z)*t}
        if segment.elapsed+0.000001>=segment.duration then
            native_position[viewer]=segment.to
            native_slides[viewer]=nil
        end
    end
    emit("tick",{delta_time=dt})
    -- A lingering client actor lock overrides the server camera movement.
    for viewer,actor in pairs(native_target) do
        native_position[viewer]=positions[actor] or bots[actor] or native_position[viewer]
    end
    if ps then
        Free.poll_waiting(mission,ps,p)
        Free.update_hint(mission,p,Free.can_activate(mission,ps,p),dt)
    end
end
local function raw(name,state)
    emit("virtual_input",{player_id=p,events={{name=name,state=state}}})
end
local function press(name) raw(name,1);tick();raw(name,3);tick() end
local function arm() for _=1,5 do tick() end end
local function hint_text()
    local result={}
    for id,g in pairs(glyphs) do
        if id:find("menu_hint_",1,true)==1 and g.pid==p then result[#result+1]=g end
    end
    table.sort(result,function(a,b)
        if a.y~=b.y then return a.y<b.y end
        return a.x<b.x
    end)
    local chars={}
    local y
    for _,g in ipairs(result) do
        if y and y~=g.y then chars[#chars+1]="\n" end
        chars[#chars+1]=g.char;y=g.y
    end
    return table.concat(chars),result
end
assert(Hint.ACTIVATE=="Press L To Activate Free-Cam")
assert(Hint.EXIT=="Press B To Exit Free-Cam")
assert(Hint.TARGET=="Press L To Target Entity")
assert(Hint.ACTIVE==Hint.EXIT.."\n"..Hint.TARGET)
assert(Hint.RETURN=="Press B To Return To Free-Cam")
local common_hint_scale
local function expect_hint(text)
    local visible,list=hint_text()
    assert(visible==(text or ""):gsub(" ",""),"Wrong hint: "..visible.." expected "..tostring(text))
    for _,g in ipairs(list) do
        assert(g.x>=4 and g.x<=110 and g.y>=130 and g.y<156,"prompt outside lower-left safe area")
        common_hint_scale=common_hint_scale or g.scale
        assert(g.scale==common_hint_scale,"contextual hints use different scales")
    end
    if text then
        local m=require("scripts/displayer/text-layout").measure(text,{font="THICK",scale=common_hint_scale})
        assert(m.width<=106+.00001,"prompt exceeds the shared width budget")
    end
    return list
end
local function center(x,y,z)
    local pos=camera:getPosition()
    assert(pos.x==x and pos.y==y and pos.z==z,"camera did not follow correct actor")
end
local function native_center(x,y,z)
    local pos=native_position[p]
    assert(pos and pos.x==x and pos.y==y and pos.z==z,"wrong native camera coordinates")
end
local function arrow_count()
    local count=0
    for id in pairs(live) do if id:find("menu_arrows_",1,true) then count=count+1 end end
    return count
end
local function no_menu()
    assert(not Menu.get_state(p),"tracking menu survived closure")
    for id in pairs(glyphs) do assert(not id:find("menuapi_",1,true),"orphaned menu glyph") end
    for id in pairs(live) do assert(not id:find("menuapi_",1,true),"orphaned menu sprite: "..id) end
end

local idle,active=Hint.new(p),Hint.new(p)
local function check(text)
    expect_hint(text)
    local n=0
    for key in pairs(live) do if key:match("^menu_hint_%d+_backdrop$") then n=n+1 end end
    assert(n==(text and 1 or 0))
end
for i=1,25 do
    idle:update(Hint.ACTIVATE,0)
    check(Hint.ACTIVATE)
    active:update(Hint.EXIT,0)
    check(Hint.EXIT)
    idle:update(Hint.ACTIVATE,.2)
    check(Hint.EXIT)
    idle:hide()
    active:update(Hint.ACTIVE,.1)
    check(Hint.ACTIVE)
    active:update(Hint.RETURN,.1)
    check(Hint.RETURN)
    active:hide()
    check(nil)
end
tick();local a=expect_hint(Hint.ACTIVATE)
assert(a[1].r==Palette.high.r and a[1].g==Palette.high.g)
tick(.6);a=expect_hint(Hint.ACTIVATE)
assert(a[1].r==Palette.idle.r and a[1].g==Palette.idle.g)
widgets[p]=true;tick();expect_hint(nil)
widgets[p]=false
Interface.acquire_capture(p,"cutscene");tick();expect_hint(nil)
Interface.release_capture(p,"cutscene");tick();expect_hint(Hint.ACTIVATE)
Free.handle(mission,ps,p,1)
assert(camera.is_active and hud[p] and arrow_count()==4)
local both=expect_hint(Hint.ACTIVE)
assert(both[1].y<both[#both].y,"active prompts overlap")
tick(.6);both=expect_hint(Hint.ACTIVE)
for _,g in ipairs(both) do assert(g.r==both[1].r and g.g==both[1].g and g.b==both[1].b,"prompt lines pulse independently") end
arm()
local scope=camera.input_session
-- L owns a child menu, camera lease is unchanged. Holding L cannot exit or reopen.
raw("Shoulder L",1);tick()
local st=assert(Menu.get_state(p))
assert(st.control_session.parent==scope and camera.input_session==scope and camera.is_active)
assert(Interface.CameraFocus.is_current(scope.camera_handle) and not scope:is_current())
assert(arrow_count()==0 and hud[p])
assert(st.scroll_geometry.total_w==116 and st.scroll_render_layout.x>=114,"tracking menu covers hint")
expect_hint(Hint.RETURN)
assert(#st.rows==3 and st.rows[1].id=="player:p1" and st.rows[1].text=="Alpha"
    and st.rows[2].text=="Beta" and st.rows[3].id=="cancel")
center(1,2,0);native_center(1,2,0)
assert(view_mode[p]=="manual" and not tracked[p],"own nickname must preview coordinates without native tracking")
for _=1,4 do tick() end
assert(Menu.get_state(p)==st)
raw("Shoulder L",3);arm()
press("UI Down")
-- Movement while menu owns focus changes the target rather than panning.
assert(st.rows[st.cursor].id=="player:p2");center(2,3,0)
local before=moves
local before_track=track_requests
local motion_slides=slides
local before_menu_follow,before_menu_unlock=follow,camera_unlocks
assert(not native_target[p])
for i=1,30 do
    positions.p2={x=2+i*.03,y=3+i*.03,z=0}
    tick(1/30)
    local requested=camera:getPendingPosition() or camera:getPosition()
    local rendered=native_position[p]
    assert(math.abs(requested.x-positions.p2.x)<.07,"preview requested stale position")
    assert(math.abs(rendered.x-positions.p2.x)<.16,"interpolated preview fell behind actor")
end
assert(slides>motion_slides and slides-motion_slides<=16,"preview sent excessive or no slides")
assert(follow==before_menu_follow and camera_unlocks==before_menu_unlock and track_requests==before_track)
positions.p2={x=5,y=7,z=2};tick();center(5,7,2);native_center(5,7,2)
before=moves;tick();assert(moves==before and track_requests==before_track,"stationary target retransmitted")
press("Confirm");assert(Menu.get_state(p)==st,"A exited tracking")
local prior_follow,prior_unlock=follow,camera_unlocks
-- B must close only the child, even when held through the settle period.
raw("Cancel",1);tick();for _=1,8 do tick() end
assert(camera.is_active and scope:is_current())
no_menu();expect_hint(Hint.ACTIVE);assert(arrow_count()==4)
center(positions.p2.x,positions.p2.y,positions.p2.z)
assert(not tracked[p] and not native_target[p] and view_mode[p]=="manual" and moves==before+1)
assert(follow==prior_follow and camera_unlocks==prior_unlock,
    "coordinate-only submenu exit must not unlock or request self-follow")
native_center(positions.p2.x,positions.p2.y,positions.p2.z)
-- Moving the previously followed actor during idle manual free-cam does not
-- issue any additional camera requests or affect the pinned origin.
local tracked_position=positions.p2
positions.p2={x=tracked_position.x+1,y=tracked_position.y+1,z=tracked_position.z}
before=moves;tick(.5)
native_center(tracked_position.x,tracked_position.y,tracked_position.z)
center(tracked_position.x,tracked_position.y,tracked_position.z)
assert(moves==before and track_requests==before_track and follow==prior_follow)
positions.p2=tracked_position
raw("Cancel",3);arm()
-- Fresh manual input moves from the tracked actor's last coordinates,
-- without moving the viewing player.
local viewer_start=positions[p]
local manual_start=camera:getPosition()
raw("Move Right",1)
local old_manual_x=manual_start.x
for i=1,10 do
    positions.p2={x=tracked_position.x-i*.1,y=tracked_position.y,z=tracked_position.z}
    tick(.05)
    local q=camera:getPosition()
    assert(q.x>old_manual_x,"manual pan stopped or snapped back to moving target")
    native_center(q.x,q.y,q.z)
    old_manual_x=q.x
end
raw("Move Right",3);tick(.05)
positions.p2=tracked_position
assert(camera:getPosition().x~=manual_start.x,"manual movement not restored")
local manual_end=camera:getPosition()
native_center(manual_end.x,manual_end.y,manual_end.z)
assert(not native_target[p],"client still following previous actor")
tick(.5);native_center(manual_end.x,manual_end.y,manual_end.z)
assert(positions[p]==viewer_start,"viewer actor moved during free camera")
arm();press("Shoulder L");st=assert(Menu.get_state(p));arm()
-- Opening from a panned location immediately previews the viewer.
native_center(positions[p].x,positions[p].y,positions[p].z)
press("UI Down");native_center(positions.p2.x,positions.p2.y,positions.p2.z);assert(not tracked[p])
press("UI Up")
assert(st.rows[st.cursor].id=="player:"..p and not tracked[p])
native_center(positions[p].x,positions[p].y,positions[p].z)
press("UI Down");press("UI Down")
assert(st.rows[st.cursor].id=="cancel" and not tracked[p])
native_center(positions[p].x,positions[p].y,positions[p].z)
local before_cancel_follow,before_cancel_unlock=follow,camera_unlocks
tick(.35);native_center(positions[p].x,positions[p].y,positions[p].z)
press("Confirm")
assert(camera.is_active and scope:is_current());no_menu()
center(positions[p].x,positions[p].y,positions[p].z)
native_center(positions[p].x,positions[p].y,positions[p].z)
assert(not native_target[p] and view_mode[p]=="manual")
assert(follow==before_cancel_follow and camera_unlocks==before_cancel_unlock)
expect_hint(Hint.ACTIVE);assert(arrow_count()==4);arm()
-- Own nickname is a selectable recenter shortcut.
press("Shoulder L");arm();st=assert(Menu.get_state(p))
assert(st.rows[st.cursor].id=="player:"..p and not tracked[p])
press("Cancel");assert(camera.is_active and view_mode[p]=="manual")
center(positions[p].x,positions[p].y,positions[p].z)
arm()
local before_full_exit,before_full_unlock=follow,camera_unlocks
press("Cancel");assert(not camera.is_active and not hud[p] and view_mode[p]=="self");no_menu();arm()
assert(follow==before_full_exit+1 and camera_unlocks==before_full_unlock+1)
native_center(positions[p].x,positions[p].y,positions[p].z)
expect_hint(Hint.ACTIVATE)

-- If a selected actor vanishes, preserve stable row IDs, choose new target
-- when possible and never request tracking the extinct actor.
Free.handle(mission,ps,p,1);arm();press("Shoulder L");arm()
st=assert(Menu.get_state(p))
press("UI Down");assert(st.rows[st.cursor].id=="player:p2")
local lost_pos=positions.p2
area.p2="default";tick(.35)
assert(camera.is_active and camera.input_session:is_current() and not tracked[p])
no_menu();expect_hint(Hint.EXIT);assert(arrow_count()==4)
center(lost_pos.x,lost_pos.y,lost_pos.z);assert(not native_target[p])
before=moves;tick(.35);assert(moves==before,"departed teammate still followed")
arm();press("Shoulder L");no_menu();expect_hint(Hint.EXIT)
area.p2=mission.area_id;tick(.35)
expect_hint(Hint.ACTIVE);arm();press("Shoulder L");arm()
st=assert(Menu.get_state(p))
assert(#st.rows==3 and st.rows[1].id=="player:p1" and st.rows[2].id=="player:p2","returning teammate absent")
-- During a shared cinematic close the descendant menu, all overlay UI and
-- root capture before issuing any camera command.
local resume=Free.suspend(mission)
assert(not camera.is_active and not hud[p] and not locks[p]);no_menu();expect_hint(nil)
before=moves;tick(.4);assert(moves==before);resume();tick()
expect_hint(Hint.ACTIVATE)
-- Entering a survey with no eligible actor must show only the B hint.
area.p2="default"
Free.handle(mission,ps,p,1);arm();expect_hint(Hint.EXIT)
press("Shoulder L");no_menu();assert(camera.is_active)
area.p2=mission.area_id;tick(.35);expect_hint(Hint.ACTIVE)
press("Cancel");arm()
-- Foreign managed camera takeover (handoff while the tracking child is live).
Free.handle(mission,ps,p,1);arm();press("Shoulder L");arm()
local before_follow=follow
local new=assert(Interface.begin(p,{owner="server_cutscene",profile="cinematic",camera="exclusive",handoff_free_camera=true}))
assert(not camera.is_active and Interface.CameraFocus.is_current(new.camera_handle))
no_menu();expect_hint(nil);assert(follow==before_follow and not tracked[p],"old camera restored over incoming owner or left native tracking running")
before=moves;tick(.4);assert(moves==before)
new:close();arm()
-- An unexpected additional named capture also yields without restoring
-- player tracking on top of the scripted owner, even with a menu child.
Free.handle(mission,ps,p,1);arm();press("Shoulder L");arm()
before_follow=follow
Interface.acquire_capture(p,"server_effect")
tick();assert(not camera.is_active and locks[p]);no_menu();expect_hint(nil)
assert(follow==before_follow and not tracked[p])
Interface.release_capture(p,"server_effect");arm()
-- Transfer/disconnect cannot leave tracking or text in the next area.
Free.handle(mission,ps,p,1);arm();press("Shoulder L");arm()
area[p]="default";emit("player_area_transfer",{player_id=p});tick()
assert(not camera.is_active);no_menu();expect_hint(nil);assert(arrow_count()==0)
-- Boss/commander nested lease survives B from tracking, then B from survey.
area[p]=mission.area_id
p="boss";ps=nil;camera=Interface.get_camera_controller(p)
local root=assert(Interface.begin(p,{owner="commander",profile="minigame",camera="exclusive"}))
mission.commander_id=p
assert(Free.activate_survey(mission,p,{parent=root,start_position={x=5,y=6,z=0}}))
native_center(5,6,0);assert(not native_target[p])
arm();expect_hint(Hint.ACTIVE);press("Shoulder L");arm()
st=assert(Menu.get_state(p))
assert(st.control_session.parent==camera.input_session)
local expected={"player:boss","player:p1","player:p2","enemy:virus","enemy:buffed","enemy:boss2","cancel"}
for i,id in ipairs(expected) do assert(st.rows[i].id==id,"unexpected boss target at row "..i) end
assert(#st.rows==#expected)
center(positions.boss.x,positions.boss.y,positions.boss.z);native_center(positions.boss.x,positions.boss.y,positions.boss.z);assert(not tracked[p])
assert(st.rows[1].text=="Boss","boss nickname not first")
press("UI Down");center(1,2,0);assert(not tracked[p])
press("UI Down");center(5,7,2);assert(not tracked[p])
press("UI Down");center(6.5,3.5,1);assert(not tracked[p])
bots.virus={x=8.5,y=9.5,z=2};tick();center(8.5,9.5,2)
-- B on BigBrute must pin the last preview position and transfer only
-- input ownership; no external actor lock should ever have been installed.
prior_follow,prior_unlock=follow,camera_unlocks
press("Cancel");no_menu()
assert(camera.is_active and camera.input_session:is_current() and not tracked[p])
native_center(8.5,9.5,2);center(8.5,9.5,2)
assert(follow==prior_follow and camera_unlocks==prior_unlock)
bots.virus={x=9,y=10,z=2};tick(.5);native_center(8.5,9.5,2)
arm()
raw("Move Right",1);tick(.05);raw("Move Right",3);tick(.05)
local boss_manual=camera:getPosition()
assert(boss_manual.x~=8.5 and not native_target[p])
native_center(boss_manual.x,boss_manual.y,boss_manual.z)
tick(.5);native_center(boss_manual.x,boss_manual.y,boss_manual.z)
arm();press("Shoulder L");arm();st=assert(Menu.get_state(p))
native_center(positions[p].x,positions[p].y,positions[p].z)
press("UI Down");press("UI Down");press("UI Down")
assert(st.rows[st.cursor].id=="enemy:virus" and not tracked[p])
center(9,10,2)
press("UI Down");assert(st.rows[st.cursor].id=="enemy:buffed")
bots.buffed={x=9.5,y=10.5,z=1};tick();center(9.5,10.5,1)
press("UI Down");assert(st.rows[st.cursor].id=="enemy:boss2")
positions.boss2={x=11.5,y=12.5,z=1};tick();center(11.5,12.5,1)
-- Boss Cancel has the same preview as the first row. Go back to a virus
-- afterwards to exercise roster changes, independently of the viewer.
press("UI Down");assert(st.rows[st.cursor].id=="cancel")
native_center(positions[p].x,positions[p].y,positions[p].z)
press("UI Up");assert(st.rows[st.cursor].id=="enemy:boss2" and not tracked[p])
-- Removed mission actor must stop tracking even if its native bot still exists.
press("UI Up");assert(st.rows[st.cursor].id=="enemy:buffed")
table.remove(mission.enemies,3)
before=moves;bots.buffed={x=90,y=90,z=1};tick(.01);assert(moves==before and not tracked[p])
tick(.35);no_menu();assert(camera.is_active and camera.input_session:is_current())
center(9.5,10.5,1);assert(arrow_count()==4)
arm();press("Shoulder L");arm();st=assert(Menu.get_state(p))
for _,row in ipairs(st.rows) do assert(row.id~="enemy:buffed") end
-- Legacy unnumbered holes are allowed only on single-boss maps.
mission.boss_definitions={def1};tick(.35)
local seen_legacy=false
for _,row in ipairs(st.rows) do if row.id=="enemy:legacy" then seen_legacy=true end end
assert(seen_legacy)
local last=camera:getPosition()
press("Cancel");assert(camera.is_active and not root:is_current())
center(last.x,last.y,last.z);native_center(last.x,last.y,last.z)
assert(not native_target[p] and view_mode[p]=="manual")
expect_hint(Hint.ACTIVE);assert(arrow_count()==4);arm()
local boss_survey=camera.input_session
-- Ensure complete exit centers the boss even from a remote manual position.
assert(camera:moveTo(14,12,2,0));native_center(14,12,2)
before_full_exit,before_full_unlock=follow,camera_unlocks
press("Cancel");assert(root:is_current() and not camera.is_active and view_mode[p]=="self" and boss_survey.survey_user_exit)
assert(follow==before_full_exit+1 and camera_unlocks==before_full_unlock+1)
native_center(positions[p].x,positions[p].y,positions[p].z);no_menu();root:close();arm()
-- A second human boss can use the same roster without commander_id changing.
mission.boss_definitions={def1,def2}
p="boss2";camera=Interface.get_camera_controller(p)
root=assert(Interface.begin(p,{owner="commander",profile="minigame",camera="exclusive"}))
assert(Free.activate_survey(mission,p,{parent=root,start_position={x=5,y=6,z=0}}))
arm();press("Shoulder L");arm()
st=assert(Menu.get_state(p))
expected={"player:boss2","player:p1","player:p2","enemy:boss","enemy:other_virus","cancel"}
for i,id in ipairs(expected) do assert(st.rows[i].id==id,"second boss roster mismatch") end
assert(#st.rows==#expected)
press("Cancel");arm();press("Cancel");assert(root:is_current());root:close();arm()
p="p1";camera=Interface.get_camera_controller(p);ps=mission.player_sessions[p]
-- A moving actor receives bounded, non-overlapping slides, floor changes
-- snap after a short outstanding segment, and B during a slide pins the
-- newest sampled position before enabling the original D-pad controls.
Free.handle(mission,ps,p,1);arm();press("Shoulder L");arm()
assert(Menu.get_state(p) and not tracked[p])
press("UI Down")
native_center(positions.p2.x,positions.p2.y,positions.p2.z)
local prior_slides=slides
positions.p2={x=5.1,y=7,z=2};tick(.016)
assert(slides==prior_slides+1 and camera:hasPendingMove())
positions.p2={x=5.2,y=7,z=2};tick(.016)
assert(slides==prior_slides+1,"overlapping preview slide")
tick(.06);assert(slides==prior_slides+2)
positions.p2={x=5.2,y=7,z=3};tick(.016)
assert(camera:hasPendingMove(),"old segment should be bounded, not stacked")
tick(.06)
assert(not camera:hasPendingMove());center(5.2,7,3);native_center(5.2,7,3)
-- Rapid row change while a slide is pending: only most recent target is
-- sent after the segment, not multiple stale coordinates.
positions.p2={x=5.3,y=7,z=3};tick(.016)
assert(camera:hasPendingMove())
raw("UI Up",1);tick(.016);raw("UI Up",3);tick(.016)
tick(.065);native_center(positions[p].x,positions[p].y,positions[p].z)
arm();press("UI Down")
positions.p2={x=5.4,y=7,z=3};tick(.016)
assert(camera:hasPendingMove())
positions.p2={x=5.5,y=7,z=3}
raw("Cancel",1);tick(.016);raw("Cancel",3);tick(.016)
assert(camera.is_active and camera.input_session:is_current());no_menu()
center(5.5,7,3);native_center(5.5,7,3)
assert(not camera:hasPendingMove() and not native_target[p])
-- Move the former target independently; the camera must neither send new
-- follow packets nor snap a frame later.
positions.p2={x=7,y=9,z=3};arm();native_center(5.5,7,3)
raw("Move Left",1);tick(.05);raw("Move Left",3);tick(.05)
local frozen=camera:getPosition();assert(frozen.x<5.5);native_center(frozen.x,frozen.y,frozen.z)
arm();native_center(frozen.x,frozen.y,frozen.z)
press("Cancel");arm()
-- Disconnect while actually tracking, not only while freely moving.
mission.commander_id=nil
Free.handle(mission,ps,p,1);arm();press("Shoulder L");arm()
area[p]=nil;emit("player_disconnect",{player_id=p})
Free.remove_hint(mission,p)
assert(not Interface.get_active(p));no_menu();expect_hint(nil);assert(arrow_count()==0)
assert(track_requests==0,"liberation survey installed a native external tracker")
assert(ignored_moves==0,"issued manual movement while native tracking lock was active")
assert(overlapping_slides==0,"overlapping client preview slides")
print("PASS: one coordinate camera authority, sticky-lock avoidance, interpolated target previews, pending-slide handoff, continuous pan, full exit and cleanup")
