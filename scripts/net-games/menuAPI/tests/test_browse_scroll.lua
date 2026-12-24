-- Actual input, MenuAPI, UISafe and sliced renderer; mock native engine.
-- Run from server root: lua scripts/net-games/menuAPI/tests/test_browse_scroll.lua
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

local p='browse-test'
Async=require('scripts/utils/async')
local Interface=require('scripts/player-interface/main')
local Menu=require('scripts/net-games/menuAPI/main')
local Rows=require('scripts/net-games/menuAPI/rows')
local Dynamic=require('scripts/net-games/menuAPI/layouts/dynamic')
emit('player_join',{player_id=p})
local function tick(dt) emit('tick',{delta_time=dt or .1}) end
local function raw(name,state) emit('virtual_input',{player_id=p,events={{name=name,state=state}}}) end
local function press(name) raw(name,1);tick();raw(name,3);tick() end
local function arm() for i=1,4 do tick() end end
local function open(spec)
    spec.silent=true
    local st=assert(Menu.open(p,spec));arm();return st
end
local function empty()
    assert(not next(glyphs) and not next(live),'orphaned menu draws')
    for id in pairs(allocated) do assert(not id:find('ngui_asset_',1,true),'orphaned UI allocation') end
end
local function close() Menu.close(p);tick();empty() end
local function thumb(st)
    local key='ngui_draw_'..st.prefix..'_scroll_'
    for id,v in pairs(live) do if id:sub(1,#key)==key then return v end end
end
local function rgb(a,b)
    assert(a and a.r==b.r and a.g==b.g and a.b==b.b,'wrong glyph highlight')
end
local function glyph(st,key)
    local pre=st.prefix..'_text_'..key..'_'
    for id,opts in pairs(glyphs) do if id:sub(1,#pre)==pre then return opts end end
end
local function cursor(st)
    return glyph(st,'cursor_text')
end
local function assert_thumb(st,t)
    local g=st.scroll_geometry
    local L=st.scroll_render_layout
    local opts=assert(thumb(st),'missing scrollbar thumb')
    if st.scrollbar_thumb=='fixed' then
        assert(opts.sx==opts.sy,'fixed thumb artwork was stretched')
    end
    local start=math.floor((g.track_y+g.hh)*2+.5)
    local finish=math.floor((g.track_y+g.track_h-2*7*g.scale/2)*2+.5)
    assert(opts.y>=start and opts.y+13*opts.sy<=finish+.0001,'thumb outside channel')
    local expected=(L.y+L.scroll_top_y+(L.scroll_bottom_y-L.scroll_h-L.scroll_top_y)*t)*2
    assert(math.abs(opts.y-expected)<=.50001,'incorrect thumb progress')
    return opts.sy
end

-- All-passive read-only list: every Down changes the visible page, no A
-- activation. Up/Down stop at endpoints; B still cancels.
local read={}
for i=1,12 do read[i]={id='read'..i,text='Rule '..i,selectable=false,on_select=function() error('inert row selected') end} end
local actions,scrolls,moves=0,0,0
local st=open({type='option_menu',title='Read rules',visible_rows=4,rows=read,
    scroll_navigation='browse',on_select=function() actions=actions+1 end,
    on_scroll=function(top,state) assert(state==Menu.get_state(p) and top==state.top_index);scrolls=scrolls+1 end,
    on_move=function() moves=moves+1 end})
assert(st.cursor==0 and st.top_index==1 and not cursor(st))
assert(st.scrollable and st.scrollbar_position=='viewport' and st.scrollbar_thumb=='fixed')
local sy=assert_thumb(st,0)
local width=st.scroll_geometry.total_w
press('Confirm');assert(Menu.get_state(p)==st and actions==0)
local before=draws;Menu.refresh(p);tick();assert(draws==before,'idle refresh sent unchanged native sprites')
for i=1,8 do
    press('UI Down');assert(st.top_index==i+1 and st.cursor==0 and not cursor(st))
    assert(assert_thumb(st,i/8)==sy)
end
assert(scrolls==8 and moves==0 and actions==0 and st.scroll_geometry.total_w==width)
press('UI Down');assert(st.top_index==9 and scrolls==8)
for i=8,1,-1 do press('UI Up');assert(st.top_index==i);assert_thumb(st,(i-1)/8) end
press('UI Up');assert(st.top_index==1 and not cursor(st))
-- Direct scrolling and live update preserve a stable top row even if an
-- item is inserted above it.
assert(Menu.scroll_rows(p,3));tick();assert(st.top_index==4)
local old_top=st.rows[st.top_index].id
table.insert(read,1,{id='new',text='New rule',selectable=false})
assert(Menu.set_rows(p,read,true));tick()
assert(st.rows[st.top_index].id==old_top and st.cursor==0)
assert(thumb(st).sy==sy,'changing the row count stretched the default thumb')
press('Cancel');assert(not Menu.is_open(p));empty()

-- Effective counted rows, independent of physical visibility and focus.
local mixed={}
for i=1,9 do mixed[i]={id=tostring(i),text='Row '..i,selectable=(i==2 or i==5 or i==9)} end
mixed[1].scrollbar_include=true -- opt a read-only row in
mixed[5].scrollbar_include=false -- opt a selectable row out
st=open({type='option_menu',title='Mixed',rows=mixed,visible_rows=3,scroll_navigation='browse',
    scrollbar_rows='selectable',scrollbar_position='viewport',scrollbar_thumb='proportional',layout={fixed_width=150}})
local metrics=Rows.scroll_metrics(st,3)
assert(metrics.count==3 and metrics.prefix[1]==1 and metrics.prefix[2]==2 and metrics.prefix[5]==2 and metrics.prefix[9]==3)
assert(metrics.max_window==2 and metrics.show and st.cursor==2)
local filtered_h=assert_thumb(st,0)
local previous=st.top_index
press('UI Down');assert(st.top_index==previous+1 and st.cursor==0)
press('Confirm');assert(Menu.get_state(p)==st and st.cursor==0)
press('UI Down');assert(st.top_index==3 and st.cursor==5)
-- Even the excluded selectable option can still be selected.
assert(Rows.selectable(st.rows[5]));rgb(glyph(st,'row_3'),Menu.config.highlight_tint)
local last=0
while st.top_index<7 do
    press('UI Down')
    local pos=Rows.scroll_progress(st,Rows.scroll_metrics(st,3))
    assert(pos>=last);last=pos;assert_thumb(st,pos)
end
assert(st.cursor==9 and last==1 and st.scroll_geometry.total_w==150)
close()
-- Include all: 3 / 9 produces a smaller proportional thumb.
st=open({type='option_menu',title='Mixed',rows=mixed,visible_rows=3,scroll_navigation='browse',
    scrollbar_rows='all',scrollbar_position='viewport',scrollbar_thumb='proportional',layout={fixed_width=150}})
assert(Rows.scroll_metrics(st,3).count==8)
assert(assert_thumb(st,0)<filtered_h)
close()
-- With zero counted rows, or counted rows that fit together, no track;
-- all passive rows remain browsable and the total width is retained.
for i,row in ipairs(mixed) do row.selectable=false;row.scrollbar_include=false end
st=open({type='option_menu',title='Mixed',rows=mixed,visible_rows=3,scroll_navigation='browse',
    scrollbar_rows='selectable',layout={fixed_width=150}})
assert(not st.scrollable and not thumb(st) and st.scroll_geometry.total_w==150)
press('UI Down');assert(st.top_index==2)
mixed[1].scrollbar_include=true;mixed[2].scrollbar_include=true
Menu.set_rows(p,mixed,false);tick()
assert(not st.scrollable and not thumb(st) and st.scroll_geometry.total_w==150)
mixed[9].scrollbar_include=true
Menu.set_rows(p,mixed,false);tick()
assert(st.scrollable and thumb(st) and st.scroll_geometry.total_w==150)
close()

-- Default cursor navigation still skips nonselectable rows and wraps;
-- filtered thumb movement follows rank, not physical row index.
local opts={}
for i=1,8 do opts[i]={id=tostring(i),text='Option '..i,selectable=i==1 or i==4 or i==8} end
st=open({type='option_menu',rows=opts,visible_rows=2,scrollbar_rows='selectable',scrollbar_thumb='fixed'})
assert(st.cursor==1 and st.scroll_navigation=='selectable');assert_thumb(st,0)
press('UI Down');assert(st.cursor==4);assert_thumb(st,.5)
press('UI Down');assert(st.cursor==8);assert_thumb(st,1)
press('UI Down');assert(st.cursor==1);assert_thumb(st,0)
close()

-- Actual screen-height limit is smaller than the requested row count.
-- A Back beyond the measured page must not jump the reader to the bottom.
local tall={}
for i=1,5 do tall[i]={id=tostring(i),text='Long read-only rule',selectable=i==5} end
st=open({type='option_menu',rows=tall,visible_rows=8,scroll_navigation='browse',layout={row_advance=40}})
assert(st.layout.visible_rows<5 and st.top_index==1 and st.cursor==0)
close()

-- Universal highlight: plain rows (including the exact commander labels),
-- right values and settings widgets. Per-row/menu overrides preserved.
local highlight=Menu.config.highlight_tint
local custom={r=20,g=140,b=44,color_mode=2}
st=open({type='option_menu',rows={{id='piece',text='BigBrute 240',right='200'},
    {id='camera',text='Free Camera'},{id='end',text='End enemy phase',highlight_tint=custom},
    {id='back',text='Back',highlight_tint=false},{id='disabled',text='Disabled',selectable=false}},visible_rows=5})
rgb(glyph(st,'row_1'),highlight);rgb(glyph(st,'right_1'),highlight);rgb(cursor(st),highlight)
press('UI Down');rgb(glyph(st,'row_2'),highlight);rgb(glyph(st,'row_1'),Menu.config.row_tint)
press('UI Down');rgb(glyph(st,'row_3'),custom)
press('UI Down');rgb(glyph(st,'row_4'),Menu.config.row_tint)
rgb(glyph(st,'row_5'),Menu.config.disabled_tint)
close()
st=open({type='option_menu',highlight_tint=false,rows={{id='one',text='No highlight'},{id='two',text='Override',highlight_tint=custom}}})
rgb(glyph(st,'row_1'),Menu.config.row_tint)
press('UI Down');rgb(glyph(st,'row_2'),custom)
close()

-- Adjustable right-side values use the same highlight unless explicitly
-- opted out, in which case their normal tint survives.
st=open({type='settings_menu',rows={
    {id='value',text='Value',value=5,adjust={kind='number',min=1,max=10}},
    {id='other',text='Other',value=6,adjust={kind='number',min=1,max=10},right_highlight_tint=false},
}})
rgb(glyph(st,'slice_row_1_value'),highlight)
press('UI Down');rgb(glyph(st,'row_2'),highlight)
rgb(glyph(st,'slice_row_2_value'),Menu.config.row_tint)
close()

-- The actual tournament settings builder + board wrapper: non-host sees
-- top rules initially, can scroll to Back, B cancels, A never changes rules.
local Host=require('scripts/net-game-tourney/host-settings')
local Board=require('scripts/net-game-tourney/board-menu')
local config=Host.resolve({board_type='hosted',match_format='best_of',best_of=5,pvp_hp=1200}, {})
local build=function() return Host.rows(config,false) end
local action_count=0
local promise=Board.select(p,build,function() return true end,function() action_count=action_count+1 end)
arm()
st=assert(Menu.get_state(p))
assert(st.title=='Tournament rules' and st.top_index==1 and st.cursor==0 and st.scrollable)
assert(st.scroll_render_layout.title_text=='Tournament rules')
assert(st.scrollbar_thumb=='fixed')
local rules_scale=assert_thumb(st,0)
press('Confirm');assert(promise.state=='pending' and action_count==0)
while st.top_index<#st.rows-st.layout.visible_rows+1 do
    press('UI Down')
end
assert(st.rows[st.cursor].id=='cancel')
assert(st.scroll_render_layout.title_text=='Tournament rules','scrolling changed authored rules title')
assert(assert_thumb(st,1)==rules_scale)
rgb(glyph(st,'row_'..(st.cursor-st.top_index+1)),highlight)
press('UI Up');assert(st.cursor==0 and st.top_index<#st.rows-st.layout.visible_rows+1)
config.pvp_hp=1400;tick(.3)
assert(st.top_index>=1 and st.cursor==0 and promise.state=='pending')
press('Cancel');assert(promise.state=='fulfilled' and action_count==0 and not Menu.is_open(p));empty()
print('PASS: read-only browse, mixed count policies and overrides, cursor and viewport progress, fixed default and proportional opt-in, screen fit, live refresh, highlights, tournament rules, input and cleanup')


-- Caller-owned bookmarks use stable row IDs, not visible positions. They
-- do not store callbacks or trigger actions during restoration.
do
    local memory={}
    local rows={}
    for i=1,12 do rows[i]={id="bookmark"..i,text="Row "..i} end
    local activated,moved=0,0
    local function reopen(list,visible,extra)
        local spec={type="option_menu",title="Restore",rows=list,visible_rows=visible,
            selection_memory=memory,silent=true,cursor=1,
            on_move=function() moved=moved+1 end,on_select=function() activated=activated+1 end}
        for k,v in pairs(extra or {}) do spec[k]=v end
        return open(spec)
    end
    local state=reopen(rows,4)
    for i=1,7 do press("UI Down") end
    assert(state.rows[state.cursor].id=="bookmark8" and state.top_index==5)
    close()
    local shifted={{id="insert",text="Inserted"}}
    for _,row in ipairs(rows) do shifted[#shifted+1]=row end
    local before=moved
    state=reopen(shifted,4)
    assert(state.cursor==9 and state.top_index==6 and moved==before and activated==0)
    -- A live update must preserve the same visible anchor, not jump to start.
    Menu.set_rows(p,rows,true);tick()
    assert(state.cursor==8 and state.top_index==5)
    close()
    -- Removed/disabled ID: nearest remaining selectable row, never disabled.
    rows[8].enabled=false
    state=reopen(rows,2)
    assert(state.cursor==9 and state.top_index==8)
    local bookmark=memory.bookmark
    Menu.close_all(p,{reason="area_changed"});tick();empty()
    assert(memory.bookmark==bookmark,"forced close overwrote the last normal bookmark")
    rows[8].enabled=nil
    state=reopen(rows,4)
    assert(state.cursor==8)
    close()
    local other=assert(Menu.open("other-player",{type="option_menu",rows=rows,selection_memory=memory,silent=true}))
    assert(other.cursor==1 and other.top_index==1,"bookmark leaked between players")
    Menu.close_all("other-player",{reason="disconnect"});tick();empty()
    -- Browse-only pages can be remembered even when no cursor exists.
    for _,row in ipairs(rows) do row.selectable=false end
    memory={}
    state=reopen(rows,4,{scroll_navigation="browse"})
    for i=1,5 do press("UI Down") end
    assert(state.cursor==0 and state.top_index==6)
    close()
    state=reopen(rows,4,{scroll_navigation="browse"})
    assert(state.cursor==0 and state.top_index==6)
    close()
end
print("PASS: selection memory handles reordered/disabled rows, live refresh, forced teardown, player isolation and passive browse")

-- Use real PlayerControl suspension and real MenuAPI input for live screens.
do
    local rows={{id='a',text='A'},{id='b',text='B'}}
    local valid,builds,submitted,cleaned=true,0,0,{}
    local state=assert(Menu.live(p,{type='option_menu',refresh_interval=0,
        build_rows=function() builds=builds+1;return rows,'Live '..#rows end,
        is_valid=function() return valid end,
        on_confirm=function() submitted=submitted+1;return true end}))
    local view=state.view
    assert(view:is_current() and state.title=='Live 2')
    view:defer(function() cleaned[#cleaned+1]='first' end)
    view:defer(function() cleaned[#cleaned+1]='second' end)
    arm();assert(builds==1)
    local released=0
    local handle={hide=function() released=released+1 end}
    assert(view:own(handle,'hide')==handle)
    local callbacks=0
    local function redraw() callbacks=callbacks+1 end
    local old=view:guard(redraw,"portrait")
    local current=view:guard(redraw,"portrait")
    assert(not old() and current() and not current() and callbacks==1)
    local delayed=view:guard(redraw)
    local stale=view:guard(redraw)
    local child=assert(Menu.open(p,{type='option_menu',rows={'Child'}}))
    assert(not delayed() and released==0)
    rows[1].text='Changed'
    assert(view:is_alive() and not view:is_current() and not view:close())
    assert(not view:update({},"Wrong target"))
    view:invalidate();view:invalidate();tick()
    assert(builds==1 and child.rows[1].text=='Child')
    child.view:close();tick()
    assert(builds==2 and state.rows[1].text=='Changed')
    arm()
    -- Remove the selected entry between frames. A must not hit its replacement.
    table.remove(rows,1)
    press('Confirm')
    assert(submitted==0 and state.rows[1].id=='b' and state.title=='Live 1')
    arm();press('Confirm');assert(submitted==1)
    valid=false
    view:invalidate();tick()
    assert(not view:is_alive() and table.concat(cleaned,',')=='second,first')
    local replacement=assert(Menu.open(p,{type='option_menu',rows={'New'}}))
    assert(not view:close() and not view:refresh() and not view:invalidate())
    assert(replacement.view:is_current() and #cleaned==2)
    assert(not delayed() and not stale() and callbacks==1 and released==1)
    assert(not view:dispose() and not view:own(handle,"hide") and released==1)
    close()
    local revision=1
    local n=0
    local next_state=assert(Menu.live(p,{type='option_menu',revision=function()return revision end,
        build_rows=function() n=n+1; return {{id='same',text=tostring(revision)}} end}))
    tick(.25);local stable=n;tick(.25);assert(n==stable)
    revision=2;tick(.25);assert(next_state.rows[1].text=='2')
    next_state.view:defer(function() cleaned[#cleaned+1]='transfer' end)
    emit('player_area_transfer',{player_id=p})
    assert(not next_state.view:is_alive() and #cleaned==3)
    print('PASS: live invalidation, suspension, input race, exact handles, revisions and cleanup')
end
