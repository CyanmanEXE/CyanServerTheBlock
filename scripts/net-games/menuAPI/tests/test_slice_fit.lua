-- Run at server root: lua scripts/net-games/menuAPI/tests/test_slice_fit.lua
-- Tests the real nine-slice and MenuAPI layout/renderer. Mock native engine
-- calls and font/animation dimensions, so no live server or assets are needed.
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
function Net.player_alloc_sprite(_,id) allocated[id]=true end
function Net.player_draw_sprite(_,asset,opts) assert(allocated[asset]); live[opts.id]=opts; draws=draws+1 end
function Net.player_erase_sprite(_,id) live[id]=nil end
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
mock('scripts/net-games/ui-safe',{
    draw=function(_,id,texture,opts) sprites[id]=opts; sprite_textures[id]=texture; return true end,
    erase=function(_,id) sprites[id]=nil; sprite_textures[id]=nil; return true end,
    safe_provide=function() return true end,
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

local p='fit-test'
local style=D.Builder.sliceStyle9('test.png','test.animation')
local function get(id,name) return assert(live['sliced_'..id..'_'..name],name) end
local function equal(a,b) assert(math.abs(a-b)<1e-7,tostring(a)..' ~= '..tostring(b)) end
local function assert_coverage(id,x,y,w,h)
    -- All nine pieces have positive dimensions; no holes or out-of-bounds
    -- pixels. Seam overlap is allowed but only inside the rectangle.
    local cover={}
    for name in pairs(states) do
        local r=get(id,name)
        local rw,rh=math.floor(r.sx*7+.5),math.floor(r.sy*7+.5)
        assert(rw>=1 and rh>=1)
        assert(r.x>=x and r.y>=y and r.x+rw<=x+w and r.y+rh<=y+h)
        for yy=r.y,r.y+rh-1 do
            for xx=r.x,r.x+rw-1 do cover[yy*w+xx]=true end
        end
    end
    local count=0; for _ in pairs(cover) do count=count+1 end
    assert(count==w*h,'gap in 9-slice grid')
end
assert(S.draw9(p,'normal',0,0,60,60,style,{scale=2}))
equal(get('normal','top_left').sx,2); equal(get('normal','top_left').sy,2)
assert_coverage('normal',0,0,60,60)
assert(not S.draw9(p,'too_small',0,0,20,20,style,{scale=2}))
assert(not S.draw9(p,'too_small',0,0,20,20,style,{scale=2,fit_x=true}))
assert(not S.draw9(p,'too_small',0,0,20,20,style,{scale=2,fit_y=true}))
assert(S.draw9(p,'x',0,0,20,40,style,{scale=2,fit_x=true,min_inner_width=8}))
equal(get('x','top_left').sy,2); equal(get('x','top_left').sx*7,6)
assert_coverage('x',0,0,20,40)
assert(S.draw9(p,'y',0,0,40,20,style,{scale=2,fit_y=true,min_inner_height=8}))
equal(get('y','top_left').sx,2); equal(get('y','top_left').sy*7,6)
assert_coverage('y',0,0,40,20)
assert(S.draw9(p,'both',.5,1.5,20,20,style,{scale=1.5,fit_x=true,fit_y=true,min_inner_width=12,min_inner_height=10}))
assert_coverage('both',1,2,20,20)
assert(S.draw9(p,'tiny',0,0,3,3,style,{scale=2,fit_x=true,fit_y=true}))
assert_coverage('tiny',0,0,3,3)
assert(not S.draw9(p,'tiny',0,0,2,3,style,{scale=2,fit_x=true,fit_y=true}))
assert_coverage('tiny',0,0,3,3) -- failed resize retains existing instance
assert(S.draw9(p,'anisotropic',0,0,60,60,style,{scale=2,scale_x=1,scale_y=.5}))
equal(get('anisotropic','top_left').sx,1); equal(get('anisotropic','top_left').sy*7,4)
assert_coverage('anisotropic',0,0,60,60)
local uneven={texture_path='uneven.png',parts={}}
local widths={top_left=3,left=3,bottom_left=3,top_right=9,right=9,bottom_right=9}
local heights={top_left=4,top=4,top_right=4,bottom_left=8,bottom=8,bottom_right=8}
for name in pairs(states) do
    uneven.parts[name]={width=widths[name] or 7,height=heights[name] or 7}
end
assert(S.draw9(p,'uneven',0,0,20,20,uneven,{scale=2,fit_x=true,fit_y=true,min_inner_width=8,min_inner_height=8}))
equal(get('uneven','top_left').sx*3,3) -- ratio 1:3 across the 12px border budget
equal(get('uneven','top_left').sy*4,4) -- ratio 1:2 across the 12px border budget
for _,id in ipairs({'normal','x','y','both','tiny','anisotropic','uneven'}) do assert(S.erase(p,id)) end
assert(next(live)==nil)
print('PASS: default borders, X/Y/both, exact coverage, fractional scaling, tiny bounds, failed resize, explicit scales')

Async=require('scripts/utils/async')
local Interface=require('scripts/player-interface/main')
local Menu=require('scripts/net-games/menuAPI/main')
emit('player_join',{player_id=p})
local function tick() emit('tick',{delta_time=.1}) end
local function close()
    Menu.close(p); tick()
    assert(next(live)==nil,'orphaned panel'); assert(next(glyphs)==nil); assert(next(sprites)==nil)
end
local function open(spec) spec.silent=true; return assert(Menu.open(p,spec)) end
local function menu_spec(kind,layout)
    return {type=kind,title='Panel interaction',rows={'Liberation','Pass','Cancel'},lines={'Proceed?'},layout=layout or {},visible_rows=3,
        profile={title='Info',lines={'Data','More information'}}}
end
local old=open(menu_spec('option_menu',{slice_fit_x=false,slice_fit_y=false}))
local old_h,old_w,old_bh=old.scroll_geometry.hh,old.scroll_geometry.w,old.scroll_geometry.bh
local old_right=old.scroll_geometry.x+old_w
local old_bottom=old.scroll_geometry.y+old_h+old_bh
local old_title_scale=old.scroll_geometry.layout.title_scale
close()
local compact=open(menu_spec('option_menu'))
local g=compact.scroll_geometry
assert(g.hh<old_h and g.w==old_w and g.bh==old_bh)
equal(g.x+g.w,old_right); equal(g.y+g.hh+g.bh,old_bottom)
equal(g.layout.title_scale,old_title_scale)
assert(g.panel_fit.header.fit_y and not g.panel_fit.header.fit_x and not g.panel_fit.body.fit_y)
assert(g.layout.title_y==g.panel_fit.header.pad_y)
assert(get(compact.scroll_panels.header,'top_left').sy<g.scale)
equal(get(compact.scroll_panels.header,'top_left').sx,g.scale)
equal(get(compact.scroll_panels.body,'top_left').sy,g.scale)
local before=draws; Menu.refresh(p); tick(); assert(draws==before,'unchanged menu redrew slices')
print(('PASS: stock option header %.1fpx -> %.1fpx (physical), width/body unchanged'):format(old_h*2,g.hh*2))
close()

-- All public configuration entry points, including explicit false and
-- per-panel overrides of the generic options.
local spec=menu_spec('option_menu',{slice_fit_x=true,slice_fit_y=true})
spec.slice_config={header_slice_fit_y=false}; spec.body_slice_fit_y=false
local one=open(spec); g=one.scroll_geometry
assert(g.panel_fit.header.fit_x and not g.panel_fit.header.fit_y and g.panel_fit.body.fit_x and not g.panel_fit.body.fit_y)
assert(g.hh==old_h)
assert(g.w<old_w)
close()
local promise=require('scripts/net-games/menuAPI/option_menu').select(p,{'One','Two'},'Choice',
    {slice_fit_x=true,slice_fit_y=true,header_slice_fit_x=false,body_slice_fit_padding=2})
local opt=assert(Menu.get_state(p)); g=opt.scroll_geometry
assert(not g.panel_fit.header.fit_x and g.panel_fit.header.fit_y and g.panel_fit.body.fit_x and g.panel_fit.body.fit_y)
equal(g.panel_fit.body.pad_x,2)
close()
assert(promise.state=='fulfilled')
print('PASS: per-panel, global, top-level, layout, slice_config and OptionMenu passthrough')

-- Fit and track layout must share the exact header/body and bottom seams.
for _,kind in ipairs({'scroll_list','compact_menu','info_window','confirm_prompt','profile_list','settings_menu'}) do
    local st=open(menu_spec(kind,{slice_fit_x=true,slice_fit_y=true,slice_fit_padding=2}))
    g=st.scroll_geometry
    assert(g.x>=0 and g.y>=0 and g.x+g.w<=240 and g.y+g.hh+g.bh<=160)
    for _,name in ipairs({'header','body'}) do
        local y=(name=='header' and g.y or g.y+g.hh)*2
        local h=(name=='header' and g.hh or g.bh)*2
        assert_coverage(st.scroll_panels[name],g.x*2,y,g.w*2,h)
    end
    local function check_track(s,g)
        if not s.scrollable then return end
        local id=s.scroll_panels.track
        local a,b,c,e=get(id,'1'),get(id,'2'),get(id,'3'),get(id,'5')
        equal(a.y,g.y*2); equal(a.y+a.sy*7,b.y)
        equal(c.y,(g.y+g.hh)*2); equal(b.y+b.sy*7,c.y)
        equal(e.y+e.sy*7,(g.y+g.hh+g.bh)*2)
    end
    check_track(st,g)
    if kind=='profile_list' then
        local pg=st.profile_geometry; assert(pg and pg.panel_fit.header.fit_y and pg.panel_fit.body.fit_x)
        check_track(st.profile_panels_state,pg)
    end
    close()
end
print('PASS: all stock dynamic types, profile panel, fixed-track seam alignment, cleanup')

-- Tournament settings use the real board menu adapter and real dynamic renderer.
local Host=require('scripts/net-game-tourney/host-settings')
local Board=require('scripts/net-game-tourney/board-menu')
local config=Host.resolve({board_type='hosted',best_of=3,theme='red_orange_bn4'}, {})
local function check_board_geometry()
    local st=assert(Menu.get_state(p))
    local geo=assert(st.scroll_geometry)
    equal(geo.total_w,180)
    assert(geo.x>=0 and geo.y>=0 and geo.x+geo.total_w<=240 and geo.y+geo.hh+geo.bh<=160)
    assert(st.scrollable==(#st.rows>geo.layout.visible_rows) and geo.layout.visible_rows<=6)
    return st,geo
end
local function field(st,id)
    for i,row in ipairs(st.rows) do if row.id==id then return row,i end end
    error("missing "..id)
end
local function focus_field(st,id)
    local _,index=field(st,id)
    st.cursor=index; Menu.refresh(p); tick()
end
local function raw(name,state)
    emit('virtual_input',{player_id=p,events={{name=name,state=state}}})
end
local function press(name)
    raw(name,1);tick();raw(name,3);tick()
end
local function arm() tick();tick();tick() end
do
    local a={id='a',text='Twin',icon_texture='face.png',icon_tint={r=73}}
    local b={id='b',text='Twin',right='2',trailing_icons={{texture_path='move.png',enabled=false}}}
    local c={id='c',text='Off',enabled=false}
    local d={id='d',text='Last'}
    local items={a,b,c,d}
    local function build()
        return Menu.cell_rows(items,{columns=2,interactive=true})
    end
    local chosen,moved
    local grid=assert(Menu.live(p,{type='option_menu',title='Grid',visible_rows=2,auto_cancel=false,
        layout={fixed_width=190},close_on_select=false,build_rows=build,refresh_interval=10,
        on_move=function(_,cell) moved=cell.id end,
        on_confirm=function(cell) chosen=cell.id;return true end}))
    arm()
    local function at(id)
        local item,col=Menu.focused_cell(grid)
        assert(item.id==id and col,'expected '..id..' got '..tostring(item.id))
    end
    at('a')
    local function sprite(key) return assert(sprites[grid.prefix..'_'..key],key) end
    assert(sprite('roster_1_1').r==73 and sprite('roster_1_2_status_1').color_mode==2)
    raw('UI Right',1);raw('Confirm',1);tick();raw('UI Right',3);raw('Confirm',3);tick()
    at('b');assert(moved=='b' and not chosen)
    assert(grid.text_slots.roster_1_2.style.b==grid.highlight_tint.b)
    assert(sprite('roster_1_1').r==73,'selection recolored portrait')
    press('UI Down');at('d')
    press('UI Left');at('d')
    press('UI Up');at('b')
    items={d,c,b,a};grid.view:refresh();tick();at('b')
    press('Confirm');assert(chosen=='b')
    chosen=nil
    items={d,c,a};press('Confirm');assert(not chosen,'removed target redirected Confirm')
    arm();at('a');press('Confirm');assert(chosen=='a')
    close()
    local memory={}
    local function reopen()
        return open({type='option_menu',title='Cells',auto_cancel=false,visible_rows=2,
            rows=Menu.cell_rows(items,{interactive=true,columns=3}),
            layout={fixed_width=210},selection_memory=memory})
    end
    items={a,c,b,d}
    grid=reopen();arm();at('a')
    press('UI Right');at('b')
    press('UI Down');at('d')
    press('UI Up');at('b')
    close()
    items={a,b,c,d}
    grid=reopen();arm();at('b')
    assert(select(2,Menu.focused_cell(grid))==2)
    close()
    assert(not pcall(Menu.cell_rows,{a,a}))
    assert(not Menu.cell_rows({a,b})[1].selectable)
    print('PASS: cell focus, duplicate names, disabled cells, live reorder, stale Confirm and cleanup')
end
-- Exact choice boundaries, false/Current HP sentinel, authored values,
-- categorical wrap, and unsupported/hidden field rejection.
do
    local cfg=Host.resolve({board_type="hosted",best_of=3,force_pvp_hp=false},{})
    local changed,v=Host.step(cfg,"pvp_hp",-1);assert(not changed and v==false)
    changed,v=Host.step(cfg,"pvp_hp",1);assert(changed and v==100)
    cfg.force_pvp_hp=true;cfg.pvp_hp=100
    changed,v=Host.step(cfg,"pvp_hp",-1);assert(changed and v==false)
    cfg.pvp_hp=3000;changed,v=Host.step(cfg,"pvp_hp",1);assert(not changed and v==3000)
    cfg.battle_timeout_seconds=420
    changed,v=Host.step(cfg,"battle_timeout_seconds",1);assert(changed and v==600)
    changed,v=Host.step(cfg,"battle_timeout_seconds",-1);assert(changed and v==300)
    cfg.series_best_of=1;cfg.best_of=1
    changed,v=Host.step(cfg,"best_of",-1);assert(not changed and v==1)
    changed,v=Host.step(cfg,"best_of",1);assert(changed and v==3)
    assert(not Host.step(cfg,"first_to",1) and not Host.step(cfg,"allowed_npc_ids",1))
end
local changes=0
local queue_defaults={board_type='hosted',best_of=3,theme='red_orange_bn4'}
local overrides={}
local function update(key,value)
    if key=="pvp_hp" then
        overrides.pvp_hp=type(value)=="number" and value or nil
        if value==nil then overrides.force_pvp_hp=nil else overrides.force_pvp_hp=value~=false end
    else overrides[key]=value end
    config=Host.resolve(queue_defaults,overrides); changes=changes+1
end
local valid=true
local settings=Board.select(p,function() return Host.rows(config,true,"battle") end,function() return valid end,
    function(row,parent)
        if row.id=="allowed_npc_ids" then
            Board.select(p,function() return Host.npc_rows(config,1) end,function() return valid end,
                function(npc)
                    if npc.id=="npc_none" then update("allowed_npc_ids",{}); return true end
                    return false
                end,{parent=parent})
            return true
        elseif row.adjust then update(row.id,nil); return true end
    end,
    {on_horizontal=function(row,delta)
        local changed,value=Host.step(config,row.id,delta)
        if changed then update(row.id,value) end
    end})
local st,g=check_board_geometry()
assert(st.input_policy=="settings" and st.title=="Battle Settings")
assert(st.rows[1].id=="match_format" and st.rows[st.cursor].id=="match_format" and st.top_index==1)
for _,r in ipairs(st.rows) do assert(r.id~="field_help") end
assert(field(st,"best_of").value=="3")
assert(g.layout.adjust_fields and g.layout.adjust_fields.right<g.w)
local function style()
    local L=st.scroll_render_layout
    return L.adjust_fields.left,L.adjust_fields.right,L.row_scale
end
local left,right,scale=style()
arm();press('UI Down');assert(st.rows[st.cursor].id=="best_of")
press('UI Right');assert(config.best_of==5 and field(st,"best_of").value=="5" and Menu.get_state(p)==st)
local l,r,sc=style(); equal(l,left);equal(r,right);equal(sc,scale)
-- A diagonal navigates, never changes the newly selected row; the
-- lingering horizontal direction must not act after Down is released.
raw('UI Down',1);raw('UI Right',1);tick()
assert(st.rows[st.cursor].id=="pvp_hp")
local old_hp=config.pvp_hp; local old_changes=changes
raw('UI Down',3);for i=1,8 do tick() end
assert(config.pvp_hp==old_hp and changes==old_changes)
raw('UI Right',3);tick();press('UI Right')
assert(config.pvp_hp==old_hp+100 and config.force_pvp_hp)
-- Field defaults don't leave the menu.
press('Confirm');assert(config.pvp_hp==1000 and Menu.get_state(p)==st)
focus_field(st,"battle_timeout_seconds");press('UI Left')
assert(config.battle_timeout_seconds==300)
for _,r in ipairs(st.rows) do assert(r.id~="title_banner_key" and r.id~="theme") end
focus_field(st,"match_format");press('UI Right')
assert(config.match_format=="first_to" and field(st,"first_to").value=="3 wins")
l,r,sc=style(); equal(l,left);equal(r,right);equal(sc,scale)
focus_field(st,"allowed_npc_ids");local old_cursor,old_top=st.cursor,st.top_index
raw('Confirm',1);tick();local child=assert(Menu.get_state(p));assert(child~=st and child.title:match("^NPCs"))
raw('Confirm',2);tick();assert(#config.allowed_npc_ids==19)
raw('Confirm',3);tick();arm()
focus_field(child,"npc_none");press('Confirm')
assert(#config.allowed_npc_ids==0 and child.title=="NPCs 0 (need 7 more)")
press('Cancel');tick()
assert(Menu.get_state(p)==st and st.cursor==old_cursor and st.top_index==old_top)
assert(field(st,"allowed_npc_ids").right=="0/19")
-- Parent remains the same session, even when the child closes.
assert(settings.state=="pending")
arm();press('Cancel');assert(settings.state=="fulfilled" and not Menu.is_open(p))
assert(next(live)==nil and next(glyphs)==nil and next(sprites)==nil)
-- Loss of scope inside a nested NPC menu must close both screens and
-- release the board adapter, so the next interaction can still open.
valid=true
settings=Board.select(p,function() return Host.rows(config,true,"battle") end,function() return valid end,
    function(row,parent)
        if row.id=="allowed_npc_ids" then
            Board.select(p,function() return Host.npc_rows(config,1) end,function() return valid end,nil,{parent=parent})
            return true
        end
    end)
st=assert(Menu.get_state(p));focus_field(st,"allowed_npc_ids");arm();press("Confirm")
assert(Menu.get_state(p)~=st and Menu.get_state(p))
valid=false;emit('tick',{delta_time=.25});tick()
assert(settings.state=="fulfilled" and not Menu.is_open(p) and next(live)==nil and next(glyphs)==nil and next(sprites)==nil)
valid=true
local retry=Board.select(p,function() return Host.rows(config,true,"battle") end,function() return valid end)
assert(Menu.get_state(p));close();assert(retry.state=="fulfilled")
config=Host.resolve(queue_defaults,{})
print('PASS: tournament inline settings, font/arrow alignment, axis isolation, live values, per-field default, NPC child + focus restoration, and cleanup')

-- Visual fields belong to a separate live board.
do
    local visual=Host.resolve(queue_defaults,{title_banner_key="free-tourney"})
    Board.select(p,function() return Host.rows(visual,true,"visual") end,
        function() return true end,nil,{on_horizontal=function(row,delta)
            local changed,value=Host.step(visual,row.id,delta)
            if changed then visual[row.id]=value end
        end})
    local state=assert(Menu.get_state(p))
    for _,row in ipairs(state.rows) do assert(row.id~="match_format") end
    arm()
    for _,key in ipairs({"theme","title_banner_key"}) do
        focus_field(state,key)
        local initial=visual[key]
        press("UI Left")
        assert(initial~=visual[key] and not visual[key]:match("^jp%-"))
        press("UI Right")
        assert(initial==visual[key])
    end
    close()
end
-- Real board adapter, real input and renderer: a native text prompt closes
-- the menu completely; a new root must restore the exact field + viewport.
do
    local memory={}
    local custom=Host.resolve(queue_defaults,{title_banner_key="custom"})
    local function reopen()
        return Board.select(p,function() return Host.rows(custom,true,"visual") end,
            function() return true end,nil,{selection_memory=memory})
    end
    local pending=reopen()
    local original=assert(Menu.get_state(p))
    assert(original.title=="Board Visuals")
    focus_field(original,"title")
    local old_top=original.top_index
    assert(old_top>1)
    arm();raw("Confirm",1);tick()
    assert(pending.state=="fulfilled" and not Menu.is_open(p))
    assert(memory.bookmark.row_id=="title" and memory.bookmark.top_index==old_top)
    custom.title="New title"
    pending=reopen()
    local restored=assert(Menu.get_state(p))
    assert(restored~=original and restored.rows[restored.cursor].id=="title")
    assert(restored.top_index==old_top and field(restored,"title").right=="New title")
    raw("Confirm",2);arm()
    assert(pending.state=="pending","held confirm reopened prompt")
    raw("Confirm",3);tick();arm()
    press("Confirm")
    assert(pending.state=="fulfilled" and not Menu.is_open(p))
    -- Canceled native input is the same continuation, with unchanged values.
    pending=reopen()
    restored=assert(Menu.get_state(p))
    assert(restored.rows[restored.cursor].id=="title" and restored.top_index==old_top)
    focus_field(restored,"banner_color");arm();press("Confirm")
    assert(pending.state=="fulfilled" and memory.bookmark.row_id=="banner_color")
    pending=reopen();restored=assert(Menu.get_state(p))
    assert(restored.rows[restored.cursor].id=="banner_color")
    close()
    pending=Board.select(p,function() return Host.rows(custom,true) end,function() return true end)
    restored=assert(Menu.get_state(p))
    assert(restored.rows[restored.cursor].id=="match_format" and restored.top_index==1)
    close()
end
-- Promise wrapper and zero-based facade must forward the SAME table.
do
    local memory={}
    local spec={type="option_menu",title="Select",rows={{id="a",text="A"},{id="b",text="B"}},
        selection_memory=memory,silent=true,auto_cancel=false}
    local pending=Menu.select(p,spec)
    arm();press("UI Down");press("Confirm")
    assert(pending.state=="fulfilled" and memory.bookmark.row_id=="b")
    pending=Menu.select(p,spec)
    assert(Menu.get_state(p).cursor==2)
    close()
    local legacy=require("scripts/net-games/menuAPI/option_menu")
    memory={}
    local opts={selection_memory=memory,max_visible=2}
    pending=legacy.select(p,{"One","Two","Three"},"Legacy",opts)
    arm();press("UI Down");press("Confirm")
    assert(pending.state=="fulfilled" and memory.bookmark.row_id=="2")
    pending=legacy.select(p,{"One","Two","Three"},"Legacy",opts)
    assert(Menu.get_state(p).cursor==2)
    close()
end
print("PASS: settings reopen restores title/color, viewport and input guard; fresh visits reset")

-- Real board-menu inline action does not close or reset the NPC list.
local npcpool=require('scripts/net-game-tourney/tournament-npcs')
local npcids=npcpool.get_all_ids()
local toggles=0
local function npc_title(count,humans)
    local ids={}; for i=1,count do ids[i]=npcids[i] end
    return Host.npc_rows({allowed_npc_ids=ids},humans).title
end
assert(npc_title(0,1)=="NPCs 0 (need 7 more)")
assert(npc_title(6,1)=="NPCs 6 (need 1 more)")
assert(npc_title(7,1)=="NPCs 7 (need 0 more)")
assert(npc_title(19,1)=="NPCs 19 (need 0 more)")
assert(npc_title(0,8)=="NPCs 0 (need 0 more)")
local npcpromise=Board.select(p,function() return Host.npc_rows(config,1) end,function() return true end,function(row)
    if row.id:sub(1,4)~='npc:' then return false end
    local id=row.id:sub(5)
    for i,v in ipairs(config.allowed_npc_ids) do if v==id then table.remove(config.allowed_npc_ids,i); break end end
    toggles=toggles+1
    config.npc_versions=config.allowed_npc_ids
    return true
end)
st,g=check_board_geometry()
assert(#st.rows==#npcids+5 and st.rows[5].right=='V1 V2 V3 SP' and st.rows[5].right_parts[1].tint.g==83 and st.title=='NPCs 19 (need 0 more)')
assert(st.scroll_render_layout.title_text=='NPCs 19 (need 0 more)','NPC title gained a scroll-only suffix')
local party_menu=require('scripts/ezlibs-scripts/ezparty-menu')
-- Compare the NPC row with a real party-menu row configured with a 40px mug.
Net.get_player_mugshot=function()return {texture_path='party.png',animation_path='party.animation'}end
local party=party_menu.rows({{party={id='mock',leader_id=p,members={p},max_members=4}}})[1]
local constants=require('scripts/net-game-tourney/tournament-constants')
for i,npc in ipairs(npcpool.NPC_LIST) do
    local row=st.rows[i+4]
    assert(row.icon_texture==npc.mugshot and row.icon_anim==constants.default_mug_anim and row.icon_state=='UI')
    for _,key in ipairs({'icon_scale','icon_width','icon_height','icon_y_offset','text_x'}) do
        assert(row[key]==party[key],key..' differs from party mugshot')
    end
end
local function check_npc_mugs()
    local L=st.scroll_render_layout
    for slot=1,L.visible_rows do
        local row=st.rows[st.top_index+slot-1]
        local key=st.prefix..'_row_icon_'..slot
        if row and row.icon_texture then
            local icon=assert(sprites[key], 'missing visible portrait')
            assert(sprite_textures[key]==row.icon_texture, 'stale portrait')
            assert(icon.scale==0.5 and icon.anim_state=='UI')
            local text=assert(st.text_slots['row_'..slot])
            equal(icon.y,text.y-2)
            assert(text.x>=icon.x+10+2,'portrait overlaps name')
        else
            assert(not sprites[key],'action row retained an NPC portrait')
        end
    end
end
check_npc_mugs()
st.cursor=10; st.top_index=6; Menu.refresh(p); tick()
check_npc_mugs()
st.on_confirm(st.rows[10]); tick()
assert(toggles==1 and Menu.get_state(p)==st and st.cursor==10 and st.rows[10].right_parts[1].tint.r==132)
check_npc_mugs()
config.allowed_npc_ids={}; for i=1,6 do config.allowed_npc_ids[i]=npcids[i] end
emit('tick',{delta_time=.25})
assert(st.title=='NPCs 6 (need 1 more)' and st.cursor==10)
tick()
assert(st.scroll_render_layout.title_text=='NPCs 6 (need 1 more)','live NPC shortage title was altered')
check_npc_mugs()
st.cursor=#st.rows; st.top_index=#st.rows-g.layout.visible_rows+1
Menu.refresh(p); tick(); check_npc_mugs()
close(); assert(npcpromise.state=='fulfilled')
print('PASS: NPC mugshot scale/alignment, sprite replacement, live toggle, retained scroll, action rows and cleanup')

-- Liberation team selection must exercise the real MenuAPI renderer: a
-- mocked Menu.open cannot detect malformed dynamic layout configurations.
do
    local Lobby=require('scripts/activityAPI/lobby')
    local Party=require('scripts/activityAPI/party')
    local Teams=require('scripts/ezlibs-custom/nebulous-liberations/liberations/team_selection')
    local Settings=require('scripts/ezlibs-custom/nebulous-liberations/liberations/host_settings')
    for _,held in ipairs({false,'UI Right','UI Up','UI Down','UI Left'}) do
        local solo=assert(Lobby.open('nebulous-liberations',{p},{area_id='default',
            min_players=1,max_players=8,settings={mode='cooperative'}},{switch_activity=true}))
        local starts=0
        -- The opening Confirm must not ready the player, even after settling.
        emit('virtual_input',{player_id=p,events={{name='Confirm',state=1}}})
        if held then emit('virtual_input',{player_id=p,events={{name=held,state=1}}}) end
        assert(Teams.open(solo,function()
            assert(Lobby.begin(solo.id,p))
            starts=starts+1
            return true
        end))
        tick();tick();tick();tick()
        assert(starts==0,'opening press leaked into Ready')
        emit('virtual_input',{player_id=p,events={{name='Confirm',state=3}}})
        tick()
        local check=assert(Menu.get_state(p))
        assert(check.rows[check.cursor].id=='ready')
        emit('virtual_input',{player_id=p,events={{name='Confirm',state=1}}})
        tick();tick()
        assert(starts==1,'solo launches '..starts..' held='..tostring(held))
        emit('virtual_input',{player_id=p,events={{name='Confirm',state=3}}})
        if held then emit('virtual_input',{player_id=p,events={{name=held,state=3}}}) end
        tick()
        assert(Lobby.finish(solo.id,'test_done'))
    end
    print('PASS: solo PvE Ready ignores opener, accepts fresh Confirm with inherited movement, starts once')
    local q='versus-recruit'
    emit('player_join',{player_id=q})
    Net.get_player_name=function(id) return id==q and 'Second Player' or 'Host' end
    local party=assert(Party.create(p,{activity='nebulous-liberations',max_members=9,visibility='public'}))
    assert(Party.join(q,party.id))
    local function reserve(settings)
        local state=assert(Party.get(party.id))
        return assert(Lobby.open('nebulous-liberations',{p,q},{
            party_id=state.id,party_revision=state.revision,area_id='default',
            max_players=9,min_players=2,cancel_on_leave=true,timeout_seconds=120,
            settings=settings or {mode='versus'},
        },{check_widget=true,widget_exempt_player=p}))
    end
    local function raw(id,name,state)
        emit('virtual_input',{player_id=id,events={{name=name,state=state}}})
    end
    local function press(id,name)
        raw(id,name,1);tick();raw(id,name,3);tick()
    end
    local function row(id,choice)
        for i,r in ipairs(assert(Menu.get_state(id)).rows) do
            if r.id==choice then return r,i end
        end
        error('missing row: '..choice)
    end
    local function assert_empty()
        assert(not Menu.get_state(p) and not Menu.get_state(q))
        assert(next(live)==nil,'orphaned team panels')
        assert(next(glyphs)==nil,'orphaned team labels')
        assert(next(sprites)==nil,'orphaned team sprites')
    end

    local function focus(id,choice)
        local _,target=row(id,choice)
        for _=1,25 do
            local st=assert(Menu.get_state(id))
            if st.cursor==target then return end
            local at=st.cursor>0 and st.cursor or st.top_index
            press(id,target<at and 'UI Up' or 'UI Down')
        end
        error("could not focus "..choice)
    end
    -- The actual host setup closes, then opens all participant menus from
    -- its on_close callback without requiring an extra delayed tick.
    local lobby,launched,opened,open_err
    local setup=assert(Settings.open(p,{mission="fixture",allow_pvp=true,
        defaults={boss_hp=2000,liberator_hp=800},
        initial={mode="versus",boss_hp=2000,liberator_hp=800}},function(result)
        assert(result and result.boss_hp==2000 and result.liberator_hp==800)
        lobby=reserve(result)
        opened,open_err=Teams.open(lobby,function()
            launched=assert(Lobby.begin(lobby.id,p))
            return true
        end)
    end))
    tick();tick();tick()
    focus(p,"continue")
    raw(p,'Confirm',1);tick()
    assert(opened,tostring(open_err or 'team menu could not open'))
    local host_menu,guest_menu=assert(Menu.get_state(p)),assert(Menu.get_state(q))
    for _,state in ipairs({host_menu,guest_menu}) do
        local geo=assert(state.scroll_geometry,'team menu failed real layout')
        assert(state.title=='Choose Your Team' and #state.rows==(state.player_id==p and 10 or 8))
        assert(state.scroll_render_layout.title_text=='Choose Your Team')
        assert(state.scrollbar_thumb=='fixed' and state.scroll_render_layout.scroll_sy==nil,
            'team viewport must retain the native thumb proportions')
        assert(geo.x>=0 and geo.y>=0 and geo.x+geo.w<=240 and geo.y+geo.hh+geo.bh<=160)
        assert(state.control_session:is_current())
    end
    assert(row(p,"boss_hp").right=="2000" and row(q,"liberator_hp").right=="800")
    assert(row(p,"boss_hp").selectable==false and host_menu.scroll_navigation=="browse")
    local width=host_menu.scroll_geometry.w
    -- A still held from the HP selector may not choose a team.
    raw(p,'Confirm',2);tick()
    assert(row(p,'your_team').text=='Your team: None')
    raw(p,'Confirm',3);tick()
    tick();tick()
    press(p,'Confirm')
    assert(row(p,'your_team').text=='Your team: Liberator')
    assert(row(q,'liberator').right=='1/8')
    press(q,'UI Down')
    assert(guest_menu.rows[guest_menu.cursor].id=='boss')
    press(q,'Confirm')
    assert(row(p,'boss').right=='1/1' and row(p,'boss').enabled==false)
    assert(row(p,'boss_name').text=='Boss: Second Player')
    equal(host_menu.scroll_geometry.w,width)
    focus(p,"ready")
    press(p,'Confirm')
    assert(Lobby.get(lobby.id).ready[p] and not launched)
    assert(row(q,'ready').right=='1/2')
    -- Real child menu, live guest summary, published readiness revision.
    focus(p,"edit_rules");press(p,"Confirm")
    assert(Menu.get_state(p)~=host_menu and Menu.get_state(p).title=="Versus Rules")
    assert(row(q,"ready").enabled==false)
    tick();tick();tick()
    focus(p,"boss_hp");press(p,"UI Right")
    focus(p,"continue");press(p,"Confirm")
    assert(Menu.get_state(p)==host_menu)
    assert(not Lobby.get(lobby.id).ready[p] and row(q,"boss_hp").right=="2100")
    tick();tick();tick()
    focus(q,"ready");press(q,"Confirm")
    assert(not launched)
    focus(p,"ready");press(p,"Confirm")
    assert(launched and launched.settings.commander_id==q and #launched.player_ids==2 and launched.settings.boss_hp==2100)
    assert_empty()
    assert(Lobby.finish(lobby.id,'test_done'))
    print('PASS: actual Liberation team menu render, host HP handoff, guarded confirm, live rows, exclusive boss and launch')

    -- Inject a real renderer rejection on the second player. The first
    -- player's already-drawn menu and both lobby reservations must unwind.
    local original_draw9=S.draw9
    local close_reasons={}
    Lobby.events:on('closed',function(_,_,reason) close_reasons[#close_reasons+1]=reason end)
    S.draw9=function(id,...)
        if id==q then return false,'injected team menu panel failure' end
        return original_draw9(id,...)
    end
    lobby=reserve()
    opened,open_err=Teams.open(lobby,function() error('must not launch') end)
    S.draw9=original_draw9
    assert(not opened and tostring(open_err):find('injected team menu panel failure',1,true))
    assert(#close_reasons==1 and close_reasons[1]=='team_selection_failed')
    assert(not Lobby.get_for_player(p) and not Lobby.get_for_player(q))
    assert_empty()
    assert(not Interface.get_controller(p):get_input_owner())
    assert(not Interface.get_controller(q):get_input_owner())
    lobby=reserve()
    assert(Teams.open(lobby,function() error('must not launch') end),'cannot retry after failed draw')
    assert(Menu.get_state(p) and Menu.get_state(q))
    -- An actual refresh failure after both menus are visible follows the
    -- later-cancellation route, rather than generating an opening failure.
    S.draw9=function(id,...)
        if id==q then return false,'injected late refresh failure' end
        return original_draw9(id,...)
    end
    -- Force a geometry change rather than relying on an oversized title
    -- (the header no longer reserves extra space for a scroll counter).
    Menu.get_state(q).layout.fixed_width=Menu.get_state(q).scroll_geometry.w-16
    Menu.refresh(q)
    tick()
    S.draw9=original_draw9
    assert(#close_reasons==2 and close_reasons[2]=='team_selection_render_failed')
    assert(not Lobby.get_for_player(p) and not Lobby.get_for_player(q))
    assert_empty()
    lobby=reserve()
    assert(Teams.open(lobby,function() error('must not launch') end))
    tick();tick();tick();press(q,'Cancel')
    assert(#close_reasons==3 and close_reasons[3]=='team_selection_cancelled')
    assert_empty()
    assert(not Lobby.get_for_player(p) and not Lobby.get_for_player(q))
    print('PASS: real team renderer partial-open failure, original error, refresh failure, retry and cancellation cleanup')

    -- Verify the full-capacity version uses the identical real renderer and
    -- independent input owners, rather than assuming two seats generalize.
    local roster={p,q}
    for i=3,9 do
        local id='versus-recruit-'..i
        emit('player_join',{player_id=id})
        assert(Party.join(id,party.id))
        roster[#roster+1]=id
    end
    local party_state=assert(Party.get(party.id))
    lobby=assert(Lobby.open('nebulous-liberations',roster,{
        party_id=party.id,party_revision=party_state.revision,area_id='default',
        min_players=9,max_players=9,timeout_seconds=120,cancel_on_leave=true,
        settings={mode='versus'},
    },{check_widget=true}))
    launched=nil
    assert(Teams.open(lobby,function()
        launched=assert(Lobby.begin(lobby.id,p))
        return true
    end))
    for _,id in ipairs(roster) do
        local state=assert(Menu.get_state(id))
        assert(state.scroll_geometry and state.control_session:is_current())
    end
    tick();tick();tick()
    press(q,'UI Down');press(q,'Confirm')
    for _,id in ipairs(roster) do if id~=q then press(id,'Confirm') end end
    assert(row(q,'liberator').right=='8/8' and row(q,'liberator').enabled==false)
    for _,id in ipairs(roster) do
        press(id,'UI Down')
        press(id,'Confirm')
    end
    assert(launched and #launched.player_ids==9 and launched.settings.commander_id==q)
    for _,id in ipairs(roster) do
        assert(not Menu.get_state(id) and not Interface.get_controller(id):get_input_owner())
    end
    assert_empty()
    assert(Lobby.finish(lobby.id,'test_done'))
    print('PASS: full nine-player team lobby, actual rendered menus, inputs, readiness and teardown')

    -- The real shared party browser keeps its passive two-column overview.
    -- A third MenuAPI screen selects an exact member, then confirms safely.
    local Browser=require('scripts/ezlibs-scripts/ezparty-menu')
    local function party_rows()
        return {{party=assert(Party.get(party.id)),is_own=true}}
    end
    local names=Browser.roster_rows(Party.get(party.id),q)
    assert(names[1].text=='Host' and names[1].tint.g==112)
    assert(names[1].second_cell.text=='Second Player' and names[1].second_cell.tint.b==180)
    assert(not Browser.can_kick(q,{id=party.id}))
    local valid=true
    local function open_browser()
        return Browser.select(p,party_rows(),{candidates=party_rows,
            valid=function() return valid end,
            options_for=function() return {{id='leave',text='Leave party'}} end})
    end
    -- Opt-in two-column management still confirms the exact member and defaults to Back.
    local picker=Browser.kick_menu(p,{id=party.id,kick_columns=2})
    arm()
    local screen=assert(Menu.get_state(p))
    assert(#screen.rows==5)
    press(p,'UI Right')
    local selected,column=Menu.focused_cell(screen)
    assert(column==2 and selected.id:find('kick:'..roster[3]..':',1,true)==1)
    press(p,'Confirm');arm()
    assert(screen.rows[1].id=='member:'..roster[3] and screen.rows[screen.cursor].id=='back')
    press(p,'Cancel');arm();press(p,'Cancel');arm()
    assert_empty()
    assert(picker.state=='fulfilled' and #Party.get(party.id).members==9)
    local browser=open_browser()
    tick();tick();tick()
    local browser_root=assert(Menu.get_state(p))
    local function visible_menu_layers(...)
        local expected={...}
        local seen={}
        for _,registry in ipairs({glyphs,live,sprites}) do
            for key in pairs(registry) do
                local matched
                for _,menu in ipairs(expected) do
                    if tostring(key):find(menu.prefix..'_',1,true) then
                        matched=menu;seen[menu]=true;break
                    end
                end
                assert(matched,'Unexpected visible menu layer: '..tostring(key))
            end
        end
        for _,menu in ipairs(expected) do assert(seen[menu],'Missing restored menu layer: '..menu.prefix) end
    end
    press(p,'Confirm')
    local popup=assert(Menu.get_state(p));assert(popup.title=='Your party')
    visible_menu_layers(browser_root,popup)
    focus(p,'__kick_member');press(p,'Confirm')
    tick();tick();tick()
    local kick=assert(Menu.get_state(p))
    assert(kick.title=='Kick member' and kick~=popup)
    visible_menu_layers(kick)
    assert(#kick.rows==9 and kick.rows[1].text=='Second Player')
    press(p,'Confirm');assert(kick.title=='Kick this member?')
    visible_menu_layers(kick)
    assert(kick.rows[kick.cursor].id=='back','Destructive action must not have default focus')
    tick();tick();tick();press(p,'Cancel')
    assert(Menu.get_state(p)==kick and kick.title=='Kick member')
    visible_menu_layers(kick)
    tick();tick();tick();press(p,'Cancel')
    tick();tick();tick()
    assert(Menu.get_state(p)==popup and popup.rows[popup.cursor].id=='__kick_member')
    visible_menu_layers(browser_root,popup)
    assert(#Party.get(party.id).members==9)
    press(p,'Confirm');tick();tick();tick()
    kick=assert(Menu.get_state(p));assert(kick.title=='Kick member')
    visible_menu_layers(kick)
    press(p,'Confirm');assert(kick.title=='Kick this member?')
    visible_menu_layers(kick)
    -- Stale target: rejoining gives the same player a new party slot.
    assert(Party.leave(q));assert(Party.join(q,party.id))
    kick.on_confirm({id='confirm_kick'})
    assert(Party.same_party(p,q) and kick.title=='Kick member')
    tick();tick();tick();visible_menu_layers(kick)
    local target='kick:'..q..':'..Party.get(party.id).members[#Party.get(party.id).members].slot
    focus(p,target);press(p,'Confirm')
    tick();tick();tick()
    focus(p,'confirm_kick');press(p,'Confirm')
    assert(not Party.get_for_player(q) and Menu.get_state(p)==popup)
    assert(#Party.get(party.id).members==8)
    tick();tick();tick()
    visible_menu_layers(browser_root,popup)
    press(p,'Cancel');tick();tick();tick()
    assert(Menu.get_state(p)==browser_root and browser_root.rows[1].right=='8/9')
    visible_menu_layers(browser_root)
    press(p,'Cancel')
    assert(browser.state=='fulfilled');assert_empty()

    -- A scope change during the third-level screen must release the entire
    -- interaction, including the suspended root and its input lock.
    for _,reason in ipairs({'invalid_scope','area_transfer'}) do
        valid=true
        browser=open_browser();tick();tick();tick()
        press(p,'Confirm');tick();tick();tick()
        focus(p,'__kick_member');press(p,'Confirm');tick();tick();tick()
        visible_menu_layers(assert(Menu.get_state(p)))
        if reason=='invalid_scope' then valid=false;emit('tick',{delta_time=.25})
        else emit('player_area_transfer',{player_id=p,area_id='other'}) end
        tick();tick();tick()
        assert(browser.state=='fulfilled')
        assert(not Interface.get_controller(p):get_input_owner())
        assert_empty()
    end
    valid=true
    print('PASS: roster colors, no self/leader prefix, host-only management, default Back, stale slot, actual kick and menu cleanup')

    -- A linked team setup is deliberately cancelled when the host removes a
    -- member. Party and lobby indexes are already consistent at event time.
    assert(Party.join(q,party.id))
    lobby=reserve()
    assert(Teams.open(lobby,function() error('must not launch a kicked roster') end))
    tick();tick();tick()
    focus(p,'kick_member');press(p,'Confirm')
    tick();tick();tick()
    assert(Menu.get_state(p).title=='Kick member')
    press(p,'Cancel');tick();tick();tick()
    assert(Menu.get_state(p).title=='Choose Your Team')
    focus(p,'liberator');press(p,'Confirm')
    assert(row(p,'ready').enabled==true,'canceling member management must restore Ready')
    focus(p,'kick_member');press(p,'Confirm')
    tick();tick();tick()
    assert(Menu.get_state(p).title=='Kick member')
    press(p,'Confirm');tick();tick();tick()
    focus(p,'confirm_kick');press(p,'Confirm')
    assert(not Party.get_for_player(q) and not Lobby.get(lobby.id))
    assert(not Lobby.get_for_player(p) and not Lobby.get_for_player(q))
    assert_empty()
    print('PASS: real team-selection member kick, linked party removal and cancellation cleanup')

    -- Independent lobby: both participants and spectators can be selected.
    local l=assert(Lobby.open('tournament',{p,q},{area_id='default',
        max_players=8,allow_spectators=true}))
    local spectator=roster[3]
    assert(Lobby.spectate(l.id,spectator))
    assert(not Browser.can_kick(q,{kind='lobby',id=l.id}))
    local prompt=Browser.kick_menu(p,{kind='lobby',id=l.id})
    tick();tick();tick()
    local current=assert(Lobby.get(l.id))
    local spec_key='kick:'..spectator..':'..current.member_tokens[spectator]
    focus(p,spec_key);press(p,'Confirm')
    local spec_menu=assert(Menu.get_state(p))
    assert(Lobby.leave(l.id,spectator));assert(Lobby.spectate(l.id,spectator))
    spec_menu.on_confirm({id='confirm_kick'})
    assert(Lobby.get_for_player(spectator) and spec_menu.title=='Kick member')
    tick();tick();tick()
    current=Lobby.get(l.id)
    focus(p,'kick:'..spectator..':'..current.member_tokens[spectator]);press(p,'Confirm')
    tick();tick();tick()
    focus(p,'confirm_kick');press(p,'Confirm')
    assert(prompt.state=='fulfilled' and not Lobby.get_for_player(spectator))
    assert(Lobby.get_for_player(q));assert_empty()
    prompt=Browser.kick_menu(p,{kind='lobby',id=l.id})
    tick();tick();tick();press(p,'Confirm')
    assert(Lobby.set_host(l.id,p,q))
    emit('tick',{delta_time=.25});tick()
    assert(prompt.state=='fulfilled' and not Menu.get_state(p) and Lobby.get_for_player(p))
    assert(Lobby.finish(l.id,'test_done'));assert_empty()
    print('PASS: real waiting-lobby guest/spectator management, stale reservation and host-transfer cleanup')
end

do
    local selected,lost,closed,canceled,previews=nil,0,0,0,0
    local who={id="A"}
    local spec={candidates=function()
        return {{id="first",text="Twin"},{id="cancel",text="Cancel"}},{first=who}
    end,on_preview=function() previews=previews+1 end,
    on_confirm=function(actor) selected=actor end,
    on_lost=function() lost=lost+1 end,
    on_cancel=function() canceled=canceled+1 end,
    on_close=function() closed=closed+1 end}
    assert(Menu.open_targets(p,spec));arm();arm()
    assert(previews==1)
    who={id="A"};press("Confirm")
    assert(not selected and lost==1 and closed==1 and not Menu.get_state(p))
    assert(Menu.open_targets(p,spec));arm();press("Confirm")
    assert(selected==who and closed==2)
    assert(Menu.open_targets(p,spec));arm();press("Cancel")
    assert(canceled==1 and closed==3)
    print("PASS: target identity, confirm, cancel, exact cleanup and preview deduplication")
end

-- Real managed camera, picker, input and menu stack. Native actor motion is mocked.
do
    local Free=require('scripts/ezlibs-custom/nebulous-liberations/liberations/free_camera')
    local q="survey-friend"
    local m={area_id="default",player_sessions={[p]={}},players={{id=p},{id=q}}}
    local x=7
    local old=Net.get_player_position
    Net.get_player_position=function(id) return {x=id==p and 1 or x,y=1,z=0} end
    Net.move_player_camera=function() end
    Net.slide_player_camera=function() end
    local camera=Interface.get_camera_controller(p)
    local function join() m.player_sessions[q]={is_active=function()return true end} end
    local function picker()
        arm();press("Shoulder L");arm()
        local screen=assert(Menu.get_state(p),"picker missing")
        assert(screen.title=="Track target" and screen.rows[1].id=="player:"..p)
        assert(camera:ownsView(m.free_camera_sessions[p]))
        press("UI Down")
        assert(camera:getPosition().x==x,"target preview failed")
    end
    assert(Free.activate_survey(m,p))
    arm();press("Shoulder L");assert(not Menu.get_state(p))
    join();picker()
    x=7.5;arm();assert(camera:getPosition().x==x)
    press("Cancel");arm()
    assert(not Menu.get_state(p) and camera.is_active and camera:getPosition().x==7.5)
    x=10;arm();assert(camera:getPosition().x==7.5,"follow leaked into manual mode")
    press("Move Right");arm()
    local pan=camera:getPosition()
    assert(pan.x~=7.5 or pan.y~=1,"manual pan did not resume")
    picker()
    press("UI Down");assert(camera:getPosition().x==1,"Cancel did not preview viewer")
    press("Confirm");arm();assert(not Menu.get_state(p) and camera.is_active)
    picker()
    m.player_sessions[q]=nil;arm();tick()
    assert(camera.is_active and not Menu.get_state(p) and camera:getPosition().x==x)
    join();picker()
    join();press("Confirm");arm()
    assert(camera.is_active and not Menu.get_state(p),"replaced session retained stale picker")
    local boss={id="boss",player_id=p,is_boss=true,health=50}
    local bot={id="virus",source_dark_hole={custom_properties={}},health=60,display_name="Test"}
    local other={id="unrelated",health=90}
    Net.is_bot=function() return true end
    Net.get_bot_position=function() return {x=21,y=11,z=1} end
    m.enemies={boss,bot,other}
    m.boss_definitions={{enemy=boss}}
    picker()
    local screen=Menu.get_state(p)
    assert(#screen.rows==4 and screen.rows[3].id=="enemy:virus")
    press("UI Down");assert(camera:getPosition().x==21)
    bot.health=0;arm();tick()
    assert(camera.is_active and not Menu.get_state(p) and camera:getPosition().x==21)
    picker()
    assert(Interface.acquire_capture(p,"cutscene"))
    tick();tick()
    assert(not camera.is_active and not Menu.get_state(p) and not next(sprites))
    assert(Interface.UISuppression.input_lock_count(p)==1)
    Interface.release_capture(p,"cutscene")
    assert(Interface.UISuppression.input_lock_count(p)==0)
    local count=0
    assert(Interface.acquire_capture(p,"base"))
    assert(Interface.activate_free_camera(p,Interface.CameraMode.PlayerControlled,true,{
        interrupt_on_capture=true,on_interrupt=function(reason)
            assert(reason=="preempted");count=count+1
        end}))
    Interface.release_capture(p,"base")
    assert(Interface.acquire_capture(p,"replacement"))
    arm();assert(count==1 and not camera.is_active,"same-count capture takeover")
    Interface.release_capture(p,"replacement")
    Net.get_player_position=old
    print("PASS: survey self, moving preview, B handoff, Cancel, loss, replaced session and takeover")
end

-- Commander movement is a world selector using the real PlayerControl and
-- MenuAPI input pipeline. Native map drawing/actors are replaced by fixtures.
do
    local prefix='scripts/ezlibs-custom/nebulous-liberations/liberations/'
    local bots,objects,sequence,warps,slides={},{},0,0,0
    local viewer='liberator'
    local commander={id=p,x=2.5,y=2.5,z=0}
    local viewer_player={id=viewer,x=3.5,y=2.5,z=0}
    local m={area_id='default',commander_player=commander,players={viewer_player},player_sessions={
        [viewer]={player=viewer_player,health=100}
    },boss_definitions={{object_id=1}},enemies={}}
    local piece={id='piece',x=2,y=2,z=0,health=100,instance=m,is_boss=true,movement_style='warp',display_name='BigBrute'}
    m.boss=piece;m.enemies={piece};bots.piece=piece
    local blocked={}
    function Net.get_tileset(_,path) return {first_gid=path:find('attack indicator',1,true) and 20 or 10} end
    function Net.get_tile(_,x,y,z) return {gid=(x>=0 and x<=5 and y>=0 and y<=5 and z==0) and 1 or 0} end
    function Net.is_bot(id) return bots[id]~=nil end
    function Net.create_object(_,obj) sequence=sequence+1;objects[sequence]=obj;return sequence end
    function Net.remove_object(_,id) objects[id]=nil end
    function Net.exclude_object_for_player(id,obj) assert(id==viewer and objects[obj]) end
    function Net.create_bot(obj) sequence=sequence+1;bots[sequence]=obj;return sequence end
    function Net.remove_bot(id) bots[id]=nil end
    function Net.transfer_bot(id,_,_,x,y,z) local b=assert(bots[id]);b.x,b.y,b.z=x,y,z;return true end
    function Net.animate_bot() end
    function Net.exclude_actor_for_player(id,bot) assert(id==viewer and bots[bot]) end
    local views={}
    function Net.slide_player_camera(pid,x,y,z)
        assert(pid==p,"private preview moved another camera")
        views[#views+1]={x=x,y=y,z=z}
    end
    local function centered(actor)
        local v=assert(views[#views])
        assert(v.x==math.floor(actor.x)+.5 and v.y==math.floor(actor.y)+.5 and v.z==actor.z,
            "incorrect camera focus")
    end
    function Net.move_player_camera() end
    mock(prefix..'preloader',{ensure_paths=function() return true end})
    mock(prefix..'enemy_helpers',{
        can_move_to=function(_,x,y,z) return not blocked[x..':'..y] end,
        movement_style=function(e) return e.movement_style end,
        reposition=function(_,e,x,y,z,d)
            if e.movement_style=='warp' then warps=warps+1 else slides=slides+1 end
            e.x,e.y,e.z=x,y,z
            return Async.create_promise(function(resolve) resolve(true) end)
        end,
    })
    local templates={command_attack_kind=function(e) return e.ai_type end,ai={}}
    mock(prefix..'enemy_templates',templates)
    mock(prefix..'ai/patterned_attack',{})
    local Rules=require(prefix..'commander_rules')
    local C=require(prefix..'commander')
    assert(C.prepare(m))
    local function frame(dt) emit('tick',{delta_time=dt or .10});C.tick(m,dt or .10) end
    local function raw(name,state) emit('virtual_input',{player_id=p,events={{name=name,state=state}}}) end
    local function press(name) raw(name,1);frame();raw(name,3);frame() end
    local function arm() frame();frame();frame() end
    local function menu(title)
        local st=assert(Menu.get_state(p),'missing '..title)
        assert(st.title==title,st.title..' ~= '..title)
        return st
    end
    local function pick_state()
        assert(not Menu.get_state(p),'world picker must hide the menu')
        local st=assert(m.commander.selector)
        local yellow,red=0,0
        for _,obj in pairs(objects) do
            if obj.data.gid==10 then
                yellow=yellow+1
                assert(Rules.find_move(st.moves,{x=math.floor(obj.x),y=math.floor(obj.y),z=obj.z}))
            elseif obj.data.gid==20 then
                red=red+1;assert(math.floor(obj.x)==st.dest.x and math.floor(obj.y)==st.dest.y)
            else error('wrong movement indicator gid') end
        end
        assert(yellow==#st.moves and red==1)
        local cursor=assert(bots[m.commander.cursor])
        assert(cursor.animation=='CURSOR_DOWN' and cursor.x==st.dest.x+1.25 and cursor.y==st.dest.y+1.25)
        return st
    end
    local function begin()
        local phase=Async.promisify(coroutine.create(function() return C.run(m) end))
        assert(phase.state=='pending')
        menu('Choose Piece');arm();press('Confirm');menu('BigBrute');arm()
        -- Keep the A from the piece menu held while the world picker opens.
        raw('Confirm',1);frame()
        pick_state()
        raw('Confirm',2);frame();pick_state()
        raw('Confirm',3);frame();arm()
        return phase
    end
    local phase=begin()
    local st=pick_state()
    local start=st.dest
    local cursor_id=m.commander.cursor
    local old_yellow={}
    for id,obj in pairs(objects) do if obj.data.gid==10 then old_yellow[id]=true end end
    -- Pick a real two-step destination using D-pad navigation. One press
    -- must not repeatedly redraw yellow tiles or spawn another arrow.
    press('UI Right')
    st=pick_state();assert(st.dest~=start)
    for id in pairs(old_yellow) do assert(objects[id],'yellow tile recreated on cursor move') end
    assert(m.commander.cursor==cursor_id,'cursor bot recreated')
    local selected=st.dest
    press('Confirm');menu('Move BigBrute')
    -- Change returns to the same tile, still without executing movement.
    arm();press('UI Down');press('Confirm')
    st=pick_state();assert(st.dest.x==selected.x and st.dest.y==selected.y and warps==0)
    arm();press('Confirm');menu('Move BigBrute')
    -- Back goes all the way to the enemy roster (not BigBrute action menu).
    arm();press('UI Down');press('UI Down');press('Confirm')
    menu('Choose Piece');assert(not m.commander.selector and not m.commander.move_red and warps==0)
    arm();press('Confirm');menu('BigBrute');arm();press('Confirm');arm()
    st=pick_state()
    -- From (1,2), move up/right to (1,1), a two-step path from (2,2).
    press('UI Up Right')
    st=pick_state()
    -- Some clients encode diagonal as simultaneous cardinal inputs; use
    -- actual physical events for that direction in the fixture.
    if #st.dest.path~=2 then
        raw('UI Up',1);raw('UI Right',1);frame();raw('UI Up',3);raw('UI Right',3);frame()
    end
    st=pick_state();assert(#st.dest.path==2,'expected a two-tile destination')
    selected=st.dest
    press('Confirm');menu('Move BigBrute');arm();press('Confirm')
    menu('BigBrute');assert(warps==1 and slides==0 and piece.x==selected.x and piece.y==selected.y)
    assert(menu('BigBrute').rows[1].enabled==false,'movement action not spent')
    -- Free Camera remains selectable after the move. Explicitly choose Back.
    arm();press('UI Down');press('Confirm')
    -- The roster also includes Free Camera before End enemy phase.
    menu('Choose Piece');arm();press('UI Down');press('UI Down');press('Confirm')
    assert(phase.state=='fulfilled' and not next(objects) and not m.commander.cursor)

    -- Next phase: cancel/timeout while on the map, no stale selected tile.
    phase=begin()
    press('Cancel');menu('Choose Piece')
    arm();press('Confirm');menu('BigBrute');arm();press('Confirm')
    pick_state()
    C.tick(m,100)
    assert(phase.state=='fulfilled' and not next(objects) and not m.commander.cursor)
    piece.ai_type='direct'
    templates.ai.direct_can_target=function() return true end
    local other={id='second',x=.5,y=4.5,z=0}
    m.player_sessions.second={player=other,health=100}
    viewer_player.x,viewer_player.y=5.5,.5
    phase=Async.promisify(coroutine.create(function() return C.run(m) end))
    menu('Choose Piece');arm();press('Confirm');menu('BigBrute');arm()
    press('UI Down');press('Confirm');menu('Aim BigBrute');centered(viewer_player)
    local count=#views
    arm();frame(.4);assert(#views==count,'stationary preview restarted')
    press('UI Down');centered(other)
    other.y=3.5;frame(.4);centered(other)
    press('UI Down');centered(piece)
    press('UI Up');centered(other)
    press('Cancel');menu('BigBrute');centered(piece)
    arm();press('UI Down');press('Confirm');menu('Aim BigBrute')
    arm();m.player_sessions[viewer].health=0;frame(.4);centered(piece)
    press('Confirm');menu('BigBrute');centered(piece)
    assert(menu('BigBrute').rows[2].enabled~=false)
    arm();press("UI Down");press("Confirm");menu("Aim BigBrute");centered(other)
    C.tick(m,100);frame();frame() -- MenuAPI delivers external close on tick
    assert(phase.state=='fulfilled' and not next(objects) and not m.commander.cursor)
    print('PASS: private Aim preview, navigation, movement, Back, cancel and stale target')
    C.stop(m)
    assert(not Menu.get_state(p) and not Interface.get_controller(p):get_input_owner())
    print('PASS: commander real world selection, private yellow/red/arrow, guarded transitions, Change/Back, warp and timeout')
end
