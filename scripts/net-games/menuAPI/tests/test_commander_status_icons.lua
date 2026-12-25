-- Real MenuAPI, PlayerInterface, UISafe and Commander; native engine mocked.
-- Run from server root: lua scripts/net-games/menuAPI/tests/test_commander_status_icons.lua
package.path = './?.lua;./?/init.lua;' .. package.path
local live, allocated, glyphs, sprites, listeners = {}, {}, {}, {}, {}
local draws = 0
local sprite_textures = {}
Net = {}
function Net:on(name, cb) listeners[name]=listeners[name] or {}; table.insert(listeners[name],cb) end
local function emit(name,event) for _,cb in ipairs(listeners[name] or {}) do cb(event or {}) end end
function Net.is_player() return true end
function Net.get_player_area() return 'default' end
function Net.get_player_position() return {x=1,y=1,z=0} end
function Net.lock_player_input() end
function Net.unlock_player_input() end
function Net.toggle_player_hud() end
function Net.track_with_player_camera() end
function Net.unlock_player_camera() end
function Net.provide_asset_for_player() end
function Net.player_alloc_sprite(_,id,opts) allocated[id]=opts end
function Net.player_draw_sprite(_,asset,opts) assert(allocated[asset]); live[opts.id]=opts; sprite_textures[opts.id]=allocated[asset].texture_path; draws=draws+1 end
function Net.player_erase_sprite(_,id) live[id]=nil;sprite_textures[id]=nil end
function Net.player_dealloc_sprite(_,id) allocated[id]=nil end
local function mock(name,value) package.loaded[name]=value end
local logger=setmetatable({},{__index=function() return function() end end})
logger.register_subsystem=function() return logger end
mock('scripts/logger/logger',{register=function() return logger end,register_subsystem=function() return logger end})
mock('scripts/displayer/logging',{get=function() return logger end})
mock('scripts/net-games/logging',{get=function() return logger end})
mock('scripts/net-games/main',{})
-- Use the production TextLayout with deterministic substitute font metrics.
mock('scripts/displayer/font-system',{
    getGlyphState=function() return 'A' end,
    getVirtualAdvance=function(_,_,char,scale) return (char==' ' and 3 or 5)*(scale or 2)/2 end,
})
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
    drawGlyph=function(_,_,char,_,_,opts) glyphs[opts.instance_id]=opts; return opts.instance_id end,
    updateGlyph=function(_,id,opts) glyphs[id]=opts end,
    eraseGlyph=function(_,id) glyphs[id]=nil end,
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

local p='commander-icons'
Async=require('scripts/utils/async')
-- Native engine sleep is simulated; attack sequencing is not timing-tested here.
Async.sleep=function() return Async.create_promise(function(resolve) resolve(true) end) end
local Interface=require('scripts/player-interface/main')
local Menu=require('scripts/net-games/menuAPI/main')
local Rows=require('scripts/net-games/menuAPI/rows')
local Dynamic=require('scripts/net-games/menuAPI/layouts/dynamic')
emit('player_join',{player_id=p})
local function near(a,b) return math.abs(a-b)<1.1 end
local function icon(st,slot,index)
    local key='ngui_draw_'..st.prefix..'_row_status_'..slot..'_'..index..'_'
    for id,opts in pairs(live) do if id:sub(1,#key)==key then return opts,sprite_textures[id] end end
end
local function no_menu_allocations()
    -- Nine-slice allocations are intentionally cached for the player.
    for id in pairs(allocated) do if id:find("ngui_asset_",1,true)==1 then return false end end
    return true
end
local function tint(opts,enabled)
    local c=enabled and Menu.config.highlight_tint or Menu.config.disabled_tint
    assert(opts and opts.r==c.r and opts.g==c.g and opts.b==c.b and opts.opacity==(c.opacity or 255) and opts.color_mode==2,'wrong status icon tint')
    assert(opts.anim_state=='ui')
end
local function verify(st)
    local L=st.scroll_render_layout
    local column1,column2
    for slot=1,L.visible_rows do
        local row=st.rows[st.top_index+slot-1]
        local a,at=icon(st,slot,1);local b,bt=icon(st,slot,2)
        if row and row.trailing_icons then
            assert(a and b and at:match('/move%.png$') and bt:match('/attack%.png$'))
            tint(a,row.trailing_icons[1].enabled);tint(b,row.trailing_icons[2].enabled)
            assert(near(a.y,b.y) and near(a.sx,b.sx))
            assert(a.x+16*a.sx<b.x and b.x+16*b.sx<=(L.x+L._panel_width)*2)
            local text_right=(L.x+Dynamic.row_x(L,row)+Dynamic.measure(row.text,L.row_font,L.row_scale))*2
            assert(a.x>=text_right,'status icons overlap row text')
            local y=L.y+L.row_y+(slot-1)*L.row_advance
            assert(near(a.y+8*a.sy,(y+Dynamic.text_height(L.row_font,L.row_scale)/2)*2),'icon not centered with text')
            column1=column1 or a.x;column2=column2 or b.x
            assert(a.x==column1 and b.x==column2,'status columns not aligned')
        else assert(not a and not b,'stale icons on non-enemy row') end
    end
end
local prefix='scripts/ezlibs-custom/nebulous-liberations/liberations/'
local bots,objects,sequence={},{},0
local viewer='liberator'
local commander={id=p,x=2.5,y=2.5,z=0}
local viewer_player={id=viewer,x=6.5,y=6.5,z=0}
local m={area_id='default',commander_player=commander,commander_id=p,players={viewer_player},player_sessions={
    [viewer]={player=viewer_player,health=100}
},boss_definitions={{object_id=1}},enemies={}}
local function piece(i,name,stationary,can_attack)
    local e={id='piece'..i,x=i%4+1,y=2+math.floor(i/4),z=0,health=100,instance=m,
        display_name=name,can_attack=can_attack,is_boss=i==0,
        source_dark_hole={custom_properties={}},attack_profile={movement={mode=stationary and 'stationary' or 'walk',tiles=2}}}
    m.enemies[#m.enemies+1]=e;bots[e.id]=e;return e
end
local boss=piece(0,'BigBrute',false,true)
local stationary=piece(1,'Stationary',true,true)
local active=piece(2,'Mettaur',false,false)
for i=3,6 do piece(i,'Virus '..i,false,true) end
m.boss=boss
function Net.get_tileset(_,path) return {first_gid=path:find('attack indicator',1,true) and 20 or 10} end
function Net.get_tile(_,x,y,z) return {gid=(x>=0 and x<8 and y>=0 and y<8 and z==0) and 1 or 0} end
function Net.is_bot(id) return bots[id]~=nil end
function Net.create_object(_,obj) sequence=sequence+1;objects[sequence]=obj;return sequence end
function Net.remove_object(_,id) objects[id]=nil end
function Net.exclude_object_for_player(id,obj) assert(id==viewer and objects[obj]) end
function Net.create_bot(obj) sequence=sequence+1;bots[sequence]=obj;return sequence end
function Net.remove_bot(id) bots[id]=nil end
function Net.transfer_bot(id,_,_,x,y,z) local b=assert(bots[id]);b.x,b.y,b.z=x,y,z;return true end
function Net.animate_bot() end
function Net.exclude_actor_for_player(id,bot) assert(id==viewer and bots[bot]) end
function Net.slide_player_camera() end
function Net.move_player_camera() end
function Net.get_player_name(id) return id end
mock(prefix..'preloader',{ensure_paths=function() return true end})
local blocked=false
mock(prefix..'enemy_helpers',{
    can_move_to=function() return not blocked end,
    reposition=function(_,e,x,y,z,d)
        e.x,e.y,e.z=x,y,z
        return Async.create_promise(function(resolve) resolve(true) end)
    end,
})
local attacks=0
mock(prefix..'enemy_templates',{
    command_attack_kind=function() return 'test' end,
    command_attack=function() attacks=attacks+1;return Async.create_promise(function(resolve) resolve(true) end) end,
    ai={test_can_target=function(e) return e.can_attack end}
})
mock(prefix..'ai/patterned_attack',{})
local C=require(prefix..'commander')
assert(C.prepare(m))
local function frame(dt)
    C.tick(m,dt or .10);emit('tick',{delta_time=dt or .10})
end
local function raw(name,state) emit('virtual_input',{player_id=p,events={{name=name,state=state}}}) end
local function press(name) raw(name,1);frame();raw(name,3);frame() end
local function arm() for i=1,4 do frame() end end
local function menu(title)
    local st=assert(Menu.get_state(p),'missing '..title)
    assert(st.title==title,st.title..' ~= '..title)
    return st
end
local function select_id(id)
    local st=assert(Menu.get_state(p))
    local found=false
    for i,row in ipairs(st.rows) do if row.id==id then
        assert(Rows.selectable(row));st.cursor=i;Rows.ensure_visible(st);found=true;break
    end end
    assert(found,id)
    if st.on_move then st.on_move(st.cursor,st.rows[st.cursor],st) end
    Menu.refresh(p);arm();press('Confirm')
end
local D=require(prefix..'darkloid')
m.phase=1
D.init(m,{})
m.darkloid.equipped="step"
for _,e in ipairs(m.enemies) do D.enemy(m,e,true) end
m.combat:register(m.player_sessions[viewer],{team="liberators"})
local phase=Async.promisify(coroutine.create(function() return C.run(m) end))
assert(phase.state=='pending')
local st=menu('Choose Piece')
assert(st.scrollable and st.layout.visible_rows==4)
verify(st)
assert(st.rows[1].trailing_icons[1].enabled and st.rows[1].trailing_icons[2].enabled)
assert(not st.rows[2].trailing_icons[1].enabled and st.rows[2].trailing_icons[2].enabled)
assert(st.rows[3].trailing_icons[1].enabled and not st.rows[3].trailing_icons[2].enabled)
local count=draws;frame(.40);assert(draws==count,'unchanged roster redrew native sprites')
-- Live changes while the same roster is open; preserve selection and width.
local width=st.scroll_geometry.total_w
blocked=true;active.can_attack=true
frame(.40);verify(st)
assert(not st.rows[1].trailing_icons[1].enabled and st.rows[3].trailing_icons[2].enabled)
assert(st.scroll_geometry.total_w==width)
blocked=false;frame(.40);verify(st)
-- Scroll through the enemy list into the plain action rows, without stale icons.
arm()
for i=1,8 do press('UI Down');verify(st) end
assert(st.rows[st.cursor].id=='end' and st.top_index>1)
assert(not icon(st,st.layout.visible_rows,1))
-- Select a row, then remove an earlier piece while it remains visible.
st.cursor=3;Rows.ensure_visible(st);st.on_move(st.cursor,st.rows[st.cursor],st);Menu.refresh(p);frame()
local chosen=st.rows[st.cursor].id
stationary.health=0;active.health=77;frame(.40);verify(st)
assert(st.rows[st.cursor].id==chosen and st.rows[st.cursor].text=='Mettaur 77')
-- Actual action menu uses the same rule as the roster.
select_id('1');st=menu('BigBrute')
assert(st.rows[1].enabled and st.rows[2].enabled)
select_id('move');assert(m.commander.selector and not Menu.get_state(p))
arm();press('Confirm');menu('Move BigBrute')
select_id('move');st=menu('BigBrute')
assert(not st.rows[1].enabled and st.rows[2].enabled)
assert(m.darkloid.team.points==1)
assert(st.rows[3].text=="Dark Step" and st.rows[3].right==nil and st.rows[3].enabled)
select_id("darkloid");st=menu("Use Dark Step?")
assert(st.type==4 and st.choice==1 and st.lines[2]=="Cost: 1 Darkloid Point")
arm();press("UI Right");assert(st.choice==2);press("Confirm")
st=menu("BigBrute");assert(m.darkloid.team.points==1 and not st.rows[1].enabled)
select_id("darkloid");arm();press("Cancel")
st=menu("BigBrute");assert(m.darkloid.team.points==1 and st.rows[3].enabled)
select_id("darkloid");arm();press("Confirm")
st=menu("BigBrute");assert(st.rows[1].enabled and m.darkloid.team.points==0 and not st.rows[3].enabled)
select_id('move');arm();press('Confirm');menu('Move BigBrute');select_id('move');menu('BigBrute')
select_id('back');st=menu('Choose Piece');verify(st)
assert(not st.rows[1].trailing_icons[1].enabled and st.rows[1].trailing_icons[2].enabled)
select_id('1');menu('BigBrute');select_id('attack');menu('Aim BigBrute');select_id('1')
for i=1,8 do frame(.1) end
st=menu('BigBrute')
assert(attacks==1 and not st.rows[1].enabled and not st.rows[2].enabled)
select_id('back');st=menu('Choose Piece');verify(st)
assert(not st.rows[1].trailing_icons[1].enabled and not st.rows[1].trailing_icons[2].enabled and Rows.selectable(st.rows[1]))
select_id('end')
assert(phase.state=='fulfilled' and not Menu.get_state(p) and not next(live) and no_menu_allocations() and not next(glyphs))
-- New phase resets spent commands, and removal can switch to a plain panel.
for i=4,#m.enemies do m.enemies[i].health=0 end
phase=Async.promisify(coroutine.create(function() return C.run(m) end))
st=menu('Choose Piece');verify(st)
assert(not st.scrollable and st.rows[1].trailing_icons[1].enabled and st.rows[1].trailing_icons[2].enabled)
m.darkloid.equipped="munition";m.dark_panel_style={};D.earn(m,3)
select_id("1");st=menu("BigBrute")
assert(st.rows[3].text=="Dark Munition" and st.rows[3].enabled)
select_id("darkloid");st=menu("Use Dark Munition?")
assert(st.type==4 and st.lines[2]=="Cost: 3 Darkloid Points")
arm();press("Cancel");assert(not m.darkloid.munition and m.darkloid.team.points==3)
select_id("darkloid");arm();press("Confirm")
st=menu("BigBrute")
assert(m.darkloid.munition==boss and m.darkloid.team.points==0 and not st.rows[3].enabled)
select_id("attack");menu("Aim BigBrute");select_id("1")
for i=1,8 do frame(.1) end
assert(attacks==2 and not m.darkloid.munition)
select_id("back");select_id("end")
m.phase=m.phase+1
m.darkloid.equipped="repair";boss.max_health=200;D.earn(m,1)
phase=Async.promisify(coroutine.create(function() return C.run(m) end))
select_id("1");st=menu("BigBrute")
assert(st.rows[3].text=="Dark Repair" and not st.rows[3].right)
select_id("darkloid");st=menu("Use Dark Repair?")
assert(st.type==4 and st.lines[2]=="Cost: 2 Darkloid Points")
C.tick(m,100);frame();frame()
assert(m.darkloid.team.points==2)
assert(phase.state=='fulfilled' and not next(live) and no_menu_allocations() and not next(glyphs) and not m.commander.roster_refresh)
C.stop(m)
assert(not next(objects) and not Interface.get_controller(p):get_input_owner())
print('PASS: real commander roster, native icon colors, aligned columns, scroll & cleanup, live availability/HP, stable IDs, move/attack spend, new phase and timeout')
