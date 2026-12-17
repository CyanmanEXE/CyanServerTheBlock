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
    equal(geo.w,180)
    assert(geo.x>=0 and geo.y>=0 and geo.x+geo.w<=240 and geo.y+geo.hh+geo.bh<=160)
    assert(st.scrollable and geo.layout.visible_rows<=6)
    return st,geo
end
local settings=Board.select(p,function() return Host.rows(config,true) end,function() return true end)
local st=check_board_geometry()
assert(st.rows[2].right=='3')
config.best_of=5; emit('tick',{delta_time=.25})
assert(st.rows[2].right=='5')
close(); assert(settings.state=='fulfilled')
local choices=Board.select(p,function() return Host.choice_rows('best_of',config,{best_of=5}) end,function() return true end)
st,g=check_board_geometry()
assert(#st.rows==7 and g.layout.visible_rows<#st.rows)
st.cursor=6; st.top_index=2; Menu.refresh(p); tick()
assert(Menu.get_state(p)==st)
st.on_confirm(st.rows[6]); tick()
assert(choices.state=='fulfilled' and not Menu.is_open(p))
assert(next(live)==nil and next(glyphs)==nil and next(sprites)==nil)
print('PASS: tournament settings live refresh, fixed width, scrollable best-of choices, confirm and cleanup')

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
    return true
end)
st,g=check_board_geometry()
assert(#st.rows==#npcids+4 and st.rows[4].right=='On' and st.title=='NPCs 19 (need 0 more)')
local party_menu=require('scripts/ezlibs-scripts/ezparty-menu')
-- Compare the NPC row with a real party-menu row configured with a 40px mug.
Net.get_player_mugshot=function()return {texture_path='party.png',animation_path='party.animation'}end
local party=party_menu.rows({{party={id='mock',leader_id=p,members={p},max_members=4}}})[1]
local constants=require('scripts/net-game-tourney/tournament-constants')
for i,npc in ipairs(npcpool.NPC_LIST) do
    local row=st.rows[i+3]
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
assert(toggles==1 and Menu.get_state(p)==st and st.cursor==10 and st.rows[10].right=='Off')
check_npc_mugs()
config.allowed_npc_ids={}; for i=1,6 do config.allowed_npc_ids[i]=npcids[i] end
emit('tick',{delta_time=.25})
assert(st.title=='NPCs 6 (need 1 more)' and st.cursor==10)
check_npc_mugs()
st.cursor=#st.rows; st.top_index=#st.rows-g.layout.visible_rows+1
Menu.refresh(p); tick(); check_npc_mugs()
close(); assert(npcpromise.state=='fulfilled')
print('PASS: NPC mugshot scale/alignment, sprite replacement, live toggle, retained scroll, action rows and cleanup')
