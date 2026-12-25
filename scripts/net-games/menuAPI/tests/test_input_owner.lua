-- Regression: MenuAPI must preserve BOTH return values of Session:input().
-- Run from the server root: lua scripts/net-games/menuAPI/tests/test_input_owner.lua
-- Uses the real PlayerInterface + MenuAPI. Network rendering and storage are mocked.
package.path = './?.lua;./?/init.lua;' .. package.path

local listeners = {}
local lock_count, unlock_count = 0, 0
Net = {}
function Net:on(name, callback)
    listeners[name] = listeners[name] or {}
    listeners[name][#listeners[name] + 1] = callback
end
local function emit(name, event)
    for _, callback in ipairs(listeners[name] or {}) do callback(event or {}) end
end
function Net.lock_player_input() lock_count = lock_count + 1 end
function Net.unlock_player_input() unlock_count = unlock_count + 1 end
function Net.toggle_player_hud() end
function Net.get_player_area() return 'default' end
function Net.is_player() return true end
function Net.get_player_position() return {x=1, y=1, z=0} end
function Net.track_with_player_camera() end
function Net.unlock_player_camera() end

local draw_calls = 0
local sprite_options = {}
local glyphs, sprites = {}, {}
local erased = 0
package.loaded['scripts/net-games/main'] = {}
package.loaded['scripts/displayer/displayer'] = {
    Text = {
        drawStatic = function() draw_calls = draw_calls + 1 end,
        removeStatic = function() end,
    },
    Font = {allocateAllFontsForPlayer = function() end,
        drawGlyph = function(_, _, char, _, _, opts) draw_calls = draw_calls + 1; glyphs[opts.instance_id] = char; return opts.instance_id end,
        updateGlyph = function(_, id, opts) assert(glyphs[id]); draw_calls = draw_calls + 1; glyphs[id] = opts.char or glyphs[id] end,
        eraseGlyph = function(_, id) if glyphs[id] then erased = erased + 1 end; glyphs[id] = nil end},
}
package.loaded['scripts/net-games/ui-safe'] = {
    draw = function(_, id, texture, opts) sprites[id] = texture; sprite_options[id]=opts; return true end,
    erase = function(_, id) sprites[id] = nil; sprite_options[id]=nil; return true end,
    safe_provide = function() return true end,
}
-- The dynamic scroll backdrop uses the same production slice builder contract.
local d=package.loaded['scripts/displayer/displayer']
local panels, panel_creates, panel_removes = {},0,0
function d:getScreenDimensions() return 480,320 end
d.Builder={panelTextChild=function(text,opts) return {text=text,opts=opts} end,
    columnPanelOptions=function(opts) return opts end,
    sliceStyle9=function(texture,anim) return {texture=texture,anim=anim} end,
    sliceStyle5=function(texture,anim,states,orientation)
        assert(orientation=='vertical')
        local parts={}; for i=1,5 do parts[i]={stretch=i==2 or i==4} end
        return {texture=texture,anim=anim,parts=parts}
    end}
local function draw_panel(_,id,x,y,w,h,style,opts)
    assert(x>=0 and y>=0 and x+w<=480 and y+h<=320,'panel outside screen')
    panels[id]={x=x,y=y,w=w,h=h,style=style,opts={z=opts.z}}; panel_creates=panel_creates+1; return true
end
d.SlicedSprite={draw9=draw_panel,draw5=draw_panel,erase=function(_,id) if panels[id] then panel_removes=panel_removes+1 end; panels[id]=nil end}
local log = {}
function log:register_subsystem() return self end
function log:info_data() end
function log:warn_data() end
function log:error_data() end
function log:debug_data() end
function log:info() end
package.loaded['scripts/logger/logger'] = {
    register = function() return log end,
    register_subsystem = function() return log end,
}

local items = {HeroSwrd = 1}
local money = 1000
local memory = {}
package.loaded['scripts/ezlibs-scripts/helpers'] = {get_safe_player_secret=function(id) return id end}
package.loaded['scripts/ezlibs-scripts/ezmemory'] = {
    get_player_memory = function() return memory end,
    save_player_memory = function() end,
    get_item_id_by_name = function(name) return name end,
    create_or_update_item = function(name) return name end,
    count_player_item = function(_, name) return items[name] or 0 end,
    remove_player_item = function(_, name) items[name] = nil; return 0 end,
    give_player_item = function(_, name, count) items[name] = count; return count end,
    get_player_money = function() return money end,
    spend_player_money = function(_, amount)
        if amount > money then return false end
        money = money - amount
        return true
    end,
    add_player_money = function(_, amount) money = money + amount end,
}

Async = require('scripts/utils/async')
local Interface = require('scripts/player-interface/main')
local MenuAPI = require('scripts/net-games/menuAPI/main')
local Shop = require('scripts/ezlibs-custom/nebulous-liberations/liberations/ability_shop')
local player_id = 'gold_shop_input_test'
emit('player_join', {player_id = player_id})
local ctrl = assert(Interface.get_controller(player_id))

local function tick(delta_time)
    emit('tick', {delta_time = delta_time or 0.08})
end
local function press(raw_name)
    emit('virtual_input', {
        player_id = player_id,
        events = {{name = raw_name, state = 1}},
    })
    tick()
    emit('virtual_input', {
        player_id = player_id,
        events = {{name = raw_name, state = 3}},
    })
    tick()
end

-- eznpcs applies a native movement lock before calling its dialogue handler.
-- MenuAPI must still be able to claim logical input inside that named scope.
assert(Interface.acquire_capture(player_id, 'eznpcs'))
local props = {['Enable Costs'] = false}
for index, ability in ipairs(Shop.catalog) do
    props['Ability ' .. index] = ability.id
end
local promise = Shop.open({placeholder_custom_properties = props}, player_id)
assert(promise and promise.state == 'pending', 'Gold shop promise did not stay pending')
local st = assert(MenuAPI.get_state(player_id), 'Gold shop did not open')
assert(#st.rows==13 and st.rows[1].id=="WideSwrd")
do
local font=require("scripts/displayer/font-system")
local prev_draw,prev_update,prev_erase=font.drawGlyph,font.updateGlyph,font.eraseGlyph
local hint_ids,updates={},0
function font:drawGlyph(pid,name,char,x,y,opt)
    assert(pid==player_id and x>=4 and y>st.scroll_geometry.y+st.scroll_geometry.hh+st.scroll_geometry.bh)
    hint_ids[opt.instance_id]=true
    return opt.instance_id
end
function font:updateGlyph(pid,id,opt)
    assert(hint_ids[id] and opt.r)
    updates=updates+1
end
function font:eraseGlyph(pid,id) hint_ids[id]=nil end
local header=st.layout.list_header
assert(header.value=="Hero Sword" and st.text_slots.summary_divider and st.text_slots.tab_2)
local choose_count=0
local previous_sound=Net.play_sound_for_player
Net.play_sound_for_player=function(_,path)
    if path==MenuAPI.config.choose_sfx then choose_count=choose_count+1 end
end
assert(st.text_slots.summary_detail.text=="2 Order Points" and not st.text_slots.tab_split)
assert(st.text_slots.middle_1.text=="1 Order Point" and not st.text_slots.middle_3)
local function aligned(slot)
    local v=st.text_slots[slot]
    local width=require("scripts/net-games/menuAPI/layouts/dynamic").measure(v.text,v.font,v.style.scale)
    local layout=st.scroll_render_layout
    assert(math.abs(v.x+width-layout.x-layout.trailing_right)<.01)
end
local shop_panel_count=panel_creates
local shop_width=st.scroll_geometry.w
assert(st.cursor == 1, 'First unowned ability should be selected')
assert(st.control_session:is_current(), 'Menu did not own PlayerInterface focus')
assert(ctrl:get_input_owner() ~= nil, 'Controller was not claimed')
tick(0.2) -- clear the post-open stale-input guard
tick(); tick() -- ordinary idle updates after entry

-- Verify real Up/Down events reach MenuAPI with its owner token.
press('UI Down')
assert(st.cursor == 2, 'Down input did not reach Gold Prog menu')
press('UI Up')
assert(st.cursor == 1, 'Up input did not reach Gold Prog menu')
press('Confirm')
assert(items.WideSwrd == 1 and not items.HeroSwrd,
    'Confirm did not purchase/activate the selected Liberation ability')
assert(MenuAPI.get_state(player_id) == st, 'Purchase unexpectedly closed the menu')
assert(header.value=='Wide Sword' and choose_count==1)
aligned("right_1")
assert(st.text_slots.right_1.text=="Unlocked" and st.text_slots.middle_1.text=="2 Order Points")
assert(st.rows[1].right == 'Unlocked', 'The previous ability did not retain its unlock')
assert(st.scroll_geometry.w==shop_width and panel_creates==shop_panel_count,'purchase changed backdrop')
for i=1,9 do press("UI Down") end
assert(st.top_index>1 and st.text_slots.summary_value.text=="Wide Sword")
assert(st.shoulder_hint.text=="Press L For Description" and next(hint_ids) and updates>0)
local function check_description(exit)
    local cursor,top=st.cursor,st.top_index
    local row=st.rows[cursor]
    local before=choose_count
    press("Shoulder L")
    local child=assert(MenuAPI.get_state(player_id))
    assert(child~=st and child.title==row.text and child.rows[child.cursor].id=="back")
    assert(not child.scrollable and child.top_index==1 and not next(hint_ids))
    assert(child.bg_tint.r==st.bg_tint.r and child.bg_tint.b==st.bg_tint.b)
    assert(child.rows[1].selectable==false and child.rows[1].text~="")
    assert(choose_count==before and promise.state=="pending")
    tick(.3);tick()
    press(exit)
    tick(.3);tick()
    assert(MenuAPI.get_state(player_id)==st and st.cursor==cursor and st.top_index==top)
    assert(next(hint_ids) and promise.state=="pending" and items.WideSwrd==1)
end
check_description("Cancel")
local width=st.scroll_geometry.total_w
press("UI Right")
assert(header.index==2 and st.rows[1].id=="repair" and st.cursor==1 and not st.scrollable)
assert(st.text_slots.summary_value.text=="Dark Step" and st.scroll_geometry.total_w==width)
assert(st.bg_tint.b>st.bg_tint.r and st.text_slots.right_1.text=="2 Darkloid Points")
assert(st.text_slots.summary_detail.text=="1 Darkloid Point" and not st.text_slots.middle_1)
aligned("right_1")
check_description("Confirm")
assert(not memory.liberation_abilities.darkloid)
press("UI Down")
assert(st.rows[st.cursor].id=="munition" and st.rows[st.cursor].right=="3 Darkloid Points")
check_description("Cancel")
press("UI Down")
assert(st.rows[st.cursor].id=="cancel" and not next(hint_ids))
press("Shoulder L")
assert(MenuAPI.get_state(player_id)==st and promise.state=="pending")
press("UI Up")
press("UI Up")
assert(next(hint_ids))
press("Confirm")
assert(header.value=="Dark Repair" and memory.liberation_abilities.darkloid=="repair" and choose_count==3)
assert(items.WideSwrd==1 and st.rows[1].id=="step" and promise.state=="pending")
press("UI Left")
assert(header.index==1 and header.value=="Wide Sword" and st.scrollable and st.bg_tint.r>st.bg_tint.b)
assert(st.control_session:is_current() and MenuAPI.get_state(player_id)==st)
Net.play_sound_for_player=previous_sound
press("Cancel")
assert(not next(hint_ids))
font.drawGlyph,font.updateGlyph,font.eraseGlyph=prev_draw,prev_update,prev_erase
print("PASS: Gold Prog pulsing L prompt, descriptions on both tabs, scroll restore and cleanup")
end
assert(not MenuAPI.is_open(player_id), 'Cancel did not close the menu')
assert(promise.state == 'fulfilled', 'Closing the menu did not resolve the conversation')
assert(Interface.has_capture(player_id, 'eznpcs'),
    'Closing a shop released the enclosing NPC conversation lock')
assert(Interface.release_capture(player_id, 'eznpcs'))
assert(lock_count == 1 and unlock_count == 1,
    'Overlapping locks caused an extra lock/unlock transition')
assert(draw_calls > 0, 'Menu never rendered')

-- The two Gold Progs with Welcome Text must hand input from the textbox
-- session to a fresh shop session AFTER the textbox finishes and closes.
local welcome_session, complete_welcome
package.loaded['scripts/net-games/bn-textbox'] = {
    show = function(pid, _text, options)
        welcome_session = assert(Interface.begin(pid, {
            owner = 'net-games:dialogue', profile = 'menu',
        }))
        complete_welcome = function()
            welcome_session:close()
            options.on_finish()
        end
        return 'simulated-welcome'
    end,
}
assert(Interface.acquire_capture(player_id, 'eznpcs'))
local greeting_props = {['Welcome Text'] = 'Choose your ability!'}
for index, ability in ipairs(Shop.catalog) do
    greeting_props['Ability ' .. index] = ability.id
end
local greeting_promise = Shop.open({
    placeholder_custom_properties = greeting_props,
}, player_id)
assert(greeting_promise.state == 'pending')
assert(welcome_session and welcome_session:is_current())
assert(not MenuAPI.is_open(player_id),
    'Gold shop opened before the Welcome Text was dismissed')
complete_welcome()
local greeting_menu = assert(MenuAPI.get_state(player_id),
    'Gold shop did not open after welcome textbox closed')
assert(greeting_menu.control_session:is_current(),
    'Gold shop did not regain control after greeting')
tick(0.2)
tick(); tick()
press('UI Down')
assert(greeting_menu.cursor == 2, 'Input did not navigate after welcome textbox')
press('Cancel')
assert(greeting_promise.state == 'fulfilled',
    'Greeting shop conversation did not complete on Cancel')
assert(Interface.release_capture(player_id, 'eznpcs'))
assert(lock_count == 2 and unlock_count == 2,
    'Welcome-to-shop transition leaked a PlayerInterface capture')
print('PASS: Gold Prog 13-ability Up/Down/Confirm/Cancel, named capture and welcome handoff')

-- Every type can be refreshed without recreating text; removing content
-- retires its glyphs and icons. The same-ID updates are coalesced per tick.
local function empty() assert(next(glyphs)==nil, 'orphan glyph'); assert(next(sprites)==nil, 'orphan sprite'); assert(next(panels)==nil,'orphan backdrop') end
empty()
for _, kind in ipairs({'scroll_list','info_window','compact_menu','confirm_prompt','profile_list'}) do
    local menu = assert(MenuAPI.open(player_id, {type=kind, title='Original',
        rows={{id='a',text='Long row',right='123',icon_texture='icon'},{id='b',text='Second'}},
        profile={title='Profile',lines={'Line'},mug_texture='mug'},lines={'Question'}}))
    if kind=='info_window' or kind=='compact_menu' or kind=='confirm_prompt' then
        assert(menu.plain_panels and not menu.scrollable)
        local h,b=panels[menu.scroll_panels.header],panels[menu.scroll_panels.body]
        assert(h.w==b.w and h.y+h.h==b.y and not menu.scroll_panels.track)
        assert(h.style.texture:match('/options%-header.png$') and b.style.texture:match('/options%-body.png$'))
        assert(not sprites[menu.prefix..'_bg'])
    end
    local before, before_erase = draw_calls, erased
    MenuAPI.refresh(player_id); MenuAPI.refresh(player_id); tick()
    assert(draw_calls==before and erased==before_erase, 'unchanged refresh redrew text: '..kind)
    MenuAPI.set_title(player_id,'Temporary'); MenuAPI.set_title(player_id,'Original'); tick()
    assert(draw_calls==before, 'intermediate title was sent')
    MenuAPI.set_title(player_id,'New'); MenuAPI.set_rows(player_id,{{id='a',text='A'}},true)
    if kind=='profile_list' then MenuAPI.set_profile(player_id,{}) end
    tick()
    assert(not sprites[menu.prefix..'_row_icon_1'])
    assert(not sprites[menu.prefix..'_profile_mug'])
    MenuAPI.close(player_id); empty()
end
-- Plain dynamic menu geometry and confirmation controls.
local plain=assert(MenuAPI.open(player_id,{type='compact_menu',title='Plain',rows={'One','Two','Three','Four','Longest offscreen option for measurement'}}))
local w=plain.scroll_geometry.w
MenuAPI.set_rows(player_id,{'One','Two'},true); tick(); assert(plain.scroll_geometry.w<w)
MenuAPI.close(player_id); empty()
local answer
local prompt=assert(MenuAPI.open(player_id,{type='confirm_prompt',title='Confirmation',lines={'One','Two','Three','Fourth line'},yes_text='Definitely yes',no_text='Definitely no',on_result=function(v) answer=v end}))
assert(prompt.text_slots.line_4)
local pL=prompt.scroll_render_layout
assert(pL.choice_y>pL.line_y+3*pL.line_advance)
local nplain=panel_creates
tick(0.3); tick(); tick(); press('UI Right'); assert(prompt.choice==2 and panel_creates==nplain)
press('Confirm'); assert(answer==false and not MenuAPI.is_open(player_id)); empty()
local legacy=assert(MenuAPI.open(player_id,{type='compact_menu',layout={texture='custom.png'},rows={'One'}}))
assert(not legacy.plain_panels and sprites[legacy.prefix..'_bg']=='custom.png'); MenuAPI.close(player_id); empty()
print('PASS: plain dynamic panels, measured offscreen width, confirmation layout and fixed override')
-- New scrollbar backdrop: equal widths, exact track height, z-order, thumb
-- endpoints, stable refreshes, profile isolation and resource teardown.
local list_rows={}
for i=1,12 do list_rows[i]={id=tostring(i),text=i==12 and 'Longest option outside the viewport' or 'Row '..i,right='123 Z'} end
local scroll=assert(MenuAPI.open(player_id,{type='scroll_list',title='Scroll',rows=list_rows,visible_rows=4}))
local g=assert(scroll.scroll_geometry)
local track=assert(panels[scroll.scroll_panels.track]); local header=panels[scroll.scroll_panels.header]; local body=panels[scroll.scroll_panels.body]
assert(header.w==body.w and track.h==header.h+body.h)
assert(track.y==header.y,'track must align with header top')
assert(track.y+track.h==body.y+body.h,'track must align with body bottom')
assert(track.opts.z<header.opts.z and track.opts.z<body.opts.z)
assert(track.style.texture:match('scrollbar%-track.png$'))
for i,part in ipairs(track.style.parts) do assert(part.stretch==(i==2 or i==3),'wrong scrollbar stretch slice') end
assert(not sprites[scroll.prefix..'_bg'])
local function assert_thumb(st, at_end, center_y, center_h, track_x, track_w)
    local opts=assert(sprite_options[st.prefix..'_scroll'])
    local x,y=math.floor(opts.x*2+0.5),math.floor(opts.y*2+0.5)
    local tw,th=8*opts.scale,13*opts.scale
    local channel_center=track_x+track_w*5.5/13
    assert(math.abs(x+tw/2-channel_center)<=0.500001,'thumb not centered on artwork channel')
    assert(y>=center_y-0.000001 and y+th<=center_y+center_h+0.000001,'thumb overlaps fixed track slice')
    if at_end==false then assert(math.abs(y-center_y)<0.000001,'thumb misses center start') end
    if at_end==true then assert(center_y+center_h-y-th<1.000001,'thumb misses center end') end
    assert(opts.z>(st.layout.z or 220),'thumb behind panel')
    return y,opts
end
local thumb=scroll.prefix..'_scroll'; local first_y=assert(sprite_options[thumb]).y
local center_start,center_height=header.y+header.h,body.h-28
local _,first_opts=assert_thumb(scroll,false,center_start,center_height,track.x,track.w)
assert(first_opts.scale==2 and first_opts.x*2+8==track.x+11,'default thumb scale or center is wrong')
local n=panel_creates
MenuAPI.refresh(player_id); tick(); assert(panel_creates==n)
tick(0.3); tick(); tick()
local last_y=first_y*2
for i=1,11 do
    press('UI Down')
    local y=assert_thumb(scroll,nil,center_start,center_height,track.x,track.w)
    local expected=center_start+(center_height-26)*i/11
    assert(math.abs(y-expected)<=0.500001,'thumb not proportional to selected option')
    assert(y>last_y,'thumb failed to move per option'); last_y=y
    if i<4 then assert(scroll.top_index==1,'viewport moved too early') end
end
assert(scroll.cursor==12 and scroll.top_index==9)
assert_thumb(scroll,true,center_start,center_height,track.x,track.w)
local last=assert(sprite_options[thumb]); assert(last.y>first_y and last.y*2+26<=track.y+track.h)
assert(panel_creates==n,'scrolling rebuilt unchanged backdrop')
press('UI Down'); assert(scroll.cursor==1 and sprite_options[thumb].y==first_y)
press('UI Up'); assert(scroll.cursor==12); assert_thumb(scroll,true,center_start,center_height,track.x,track.w)
press('UI Down'); assert(scroll.cursor==1)
-- Disabled rows are skipped by the cursor; progress uses actual row index.
list_rows[2].enabled=false
MenuAPI.set_rows(player_id,list_rows,true); tick(); press('UI Down'); assert(scroll.cursor==3)
local yy=assert_thumb(scroll,nil,center_start,center_height,track.x,track.w)
assert(math.abs(yy-(center_start+(center_height-26)*2/11))<=0.500001)
list_rows[2].enabled=nil
MenuAPI.set_rows(player_id,{{id='1',text='Short'}},true); tick()
assert(not sprites[thumb] and scroll.scroll_geometry.w<g.w)
assert(not scroll.scroll_panels.track)
assert(scroll.plain_panels and not scroll.scrollable)
assert(panels[scroll.scroll_panels.header].style.texture:match('/options%-header.png$'))
assert(scroll.scroll_geometry.w==scroll.scroll_geometry.total_w)
MenuAPI.set_rows(player_id,list_rows,true); tick(); assert(sprites[thumb])
MenuAPI.close(player_id); empty()
-- Width parity includes the actual track extension (not just the body).
do
local function repeated(count)
    local rows={}
    for i=1,count do rows[i]={id=tostring(i),text='Same option'} end
    return rows
end
local function outer(menu)
    local g=menu.scroll_geometry
    local right=menu.scrollable and g.track_x+g.track_w or g.x+g.w
    assert(math.abs(right-g.x-g.total_w)<0.00001)
    return right-g.x
end
for _,kind in ipairs({'scroll_list','compact_menu','option_menu','settings_menu','profile_list'}) do
    for _,scale in ipairs({1.5,2}) do
        local spec={type=kind,title='Same width',counter=false,anchor='center',visible_rows=3,
            rows=repeated(3),layout={slice_scale=scale,fixed_width=kind~='profile_list' and 130 or nil}}
        if kind=='profile_list' then spec.profile_layout='inline';spec.profile={mug_texture='mug'} end
        local menu=assert(MenuAPI.open(player_id,spec))
        assert(menu.plain_panels and not menu.scroll_panels.track and not sprites[menu.prefix..'_scroll'])
        local width,x,content=outer(menu),menu.scroll_geometry.x,menu.scroll_render_layout._panel_width
        if spec.layout.fixed_width then assert(width==130) end
        MenuAPI.set_rows(player_id,repeated(4),true);tick()
        assert(menu.scrollable and menu.scroll_panels.track and sprites[menu.prefix..'_scroll'])
        assert(outer(menu)==width and menu.scroll_geometry.x==x and menu.scroll_render_layout._panel_width==content)
        local track_id=menu.scroll_panels.track
        MenuAPI.set_rows(player_id,repeated(3),true);tick()
        assert(not menu.scrollable and not menu.scroll_panels.track and not panels[track_id]
            and not sprites[menu.prefix..'_scroll'] and outer(menu)==width and menu.scroll_geometry.x==x)
        MenuAPI.close(player_id);empty()
        spec.scrollbar=false;spec.rows=repeated(4)
        menu=assert(MenuAPI.open(player_id,spec))
        assert(outer(menu)==width and menu.scroll_geometry.x==x and not menu.scrollable)
        assert(not menu.scroll_panels.track and not sprites[menu.prefix..'_scroll'])
        MenuAPI.close(player_id);empty()
    end
end
-- A requested row limit cannot override the actual screen-height capacity.
local tall=assert(MenuAPI.open(player_id,{type='option_menu',visible_rows=20,rows=repeated(5),
    layout={fixed_width=130,row_advance=40}}))
assert(tall.scroll_render_layout.visible_rows<#tall.rows and tall.scrollable)
MenuAPI.close(player_id);empty()
-- Custom panel art must survive both states.
local custom_art=assert(MenuAPI.open(player_id,{type='compact_menu',visible_rows=2,rows=repeated(3),
    layout={header_texture='custom-header.png',header_animation='custom-header.animation',
        body_texture='custom-body.png',body_animation='custom-body.animation'}}))
assert(custom_art.scrollable and custom_art.scroll_geometry.layout.header_texture=='custom-header.png')
MenuAPI.set_rows(player_id,repeated(2),true);tick()
assert(not custom_art.scrollable and custom_art.scroll_geometry.layout.header_texture=='custom-header.png')
MenuAPI.close(player_id);empty()
print('PASS: overflow-only tracks, matching outer widths and anchors at both scales, live swaps, actual screen limits, custom assets and explicit opt-out')
end
local profile=assert(MenuAPI.open(player_id,{type='profile_list',title='Profile',rows=list_rows,profile={title='Details'}}))
assert(profile.scroll_geometry.track_x+profile.scroll_geometry.track_w<profile.layout.profile_x)
local pt,pb=panels[profile.scroll_panels.track],panels[profile.scroll_panels.body]
assert(pt.y+pt.h==pb.y+pb.h,'profile track lost bottom alignment')
local ph=panels[profile.scroll_panels.header]
assert(pt.y==ph.y and pt.h==ph.h+pb.h,'profile track lost full-height alignment')
assert_thumb(profile,false,ph.y+ph.h,pb.h-28,pt.x,pt.w)
assert(profile.profile_panels_state.scroll_panels.body); MenuAPI.close(player_id); empty()
local custom=assert(MenuAPI.open(player_id,{type='scroll_list',texture='custom.png',rows={'A'}}))
assert(not custom.scrollable and sprites[custom.prefix..'_bg']=='custom.png'); MenuAPI.close(player_id); empty()
-- Interrupted and failed scroll draws must erase the track as well as rows.
local suspended_list=assert(MenuAPI.open(player_id,{type='scroll_list',rows=list_rows}))
local resume=assert(suspended_list.control_session:begin_native_handoff({swallow_seconds=0}))
empty(); assert(resume:resume()); tick(0.3); tick(); tick()
assert(next(panels)~=nil); emit('player_area_transfer',{player_id=player_id}); empty()
local draw9=d.SlicedSprite.draw9
d.SlicedSprite.draw9=function(pid,id,...) if id:match('_body$') then return nil,'injected scroll failure' end return draw9(pid,id,...) end
assert(not MenuAPI.open(player_id,{type='scroll_list',rows=list_rows})); empty()
d.SlicedSprite.draw9=draw9
print('PASS: dynamic scroll backdrop, thumb endpoints, profile layout, short lists, fixed texture override, suspension, failure rollback and stable navigation')
-- Callback pushes child; automatic close must not accidentally close it.
local child
local parent = assert(MenuAPI.open(player_id,{type='confirm_prompt',on_result=function()
    child=assert(MenuAPI.open(player_id,{type='compact_menu',rows={'Child'}}))
end}))
tick(0.3); tick(); tick(); press('Confirm')
assert(MenuAPI.get_state(player_id)==child,'parent auto-close closed its child')
for id in pairs(glyphs) do assert(not id:find(parent.prefix..'_',1,true)) end
-- Held confirm/cancel cannot select/dismiss the child while settling.
local function raw(name,state) emit('virtual_input',{player_id=player_id,events={{name=name,state=state}}}) end
raw('Cancel',1); tick(0.05); tick(0.3); assert(MenuAPI.get_state(player_id)==child)
raw('Cancel',3); tick(); tick(); press('Cancel')
assert(MenuAPI.get_state(player_id)==parent,'fresh cancel did not restore parent')
tick(0.3); tick(); tick(); assert(next(glyphs)~=nil,'parent was not restored')
emit('player_area_transfer',{player_id=player_id}); empty(); assert(not MenuAPI.is_open(player_id))
print('PASS: all menu types, coalesced refresh, glyph/icon cleanup, child handoff, held input and area transfer')

-- Shared sliced renderer, compatibility facade and actual FootBomb configuration.
local positions={}
local old_draw,old_update=d.Font.drawGlyph,d.Font.updateGlyph
d.Font.drawGlyph=function(pid,font,char,x,y,opts) positions[opts.instance_id]={x=x,y=y}; return old_draw(pid,font,char,x,y,opts) end
d.Font.updateGlyph=function(pid,id,opts) local pos=positions[id]; pos.x=opts.x or pos.x; pos.y=opts.y or pos.y; return old_update(pid,id,opts) end
local function arm() tick(0.25); tick(); tick() end
local OptionMenu=require('scripts/net-games/menuAPI/option_menu')
assert(require('scripts/ezlibs-custom/nebulous-liberations/liberations/option_menu')==OptionMenu)
local first=OptionMenu.select(player_id,{'Liberate','Pass Turn'},'Panel Interaction')
local sliced=assert(MenuAPI.get_state(player_id)); assert(sliced.type==6 and #sliced.rows==3)
local next_promise
first:and_then(function(index) assert(index==0); next_promise=OptionMenu.select(player_id,{'Second'},'Follow-up') end)
arm(); press('Confirm')
assert(first.state=='fulfilled' and next_promise and next_promise.state=='pending','immediate promise handoff lost to closing control session')
arm(); press('Cancel'); assert(next_promise.value[1]==1,'legacy cancel index wrong')
assert(next(panels)==nil); empty()
-- Shared A/B edge-based arming. All cases exercise the real controller,
-- not simulated UI-edge flags. Deliberate taps must not need a neutral tick.
do
    local function one()
        return MenuAPI.select(player_id,{type='option_menu',rows={{id='yes',text='Yes'}},auto_cancel=false})
    end
    -- Late opening interaction A, delivered after the menu is already open:
    -- discard this first ambiguous press even if it goes up before polling.
    local result=one()
    raw('Confirm',1); raw('Confirm',3); tick(.01)
    assert(result.state=='pending','opening A confirmed the menu')
    -- The real release above is sufficient evidence of a new gesture.
    raw('Confirm',1); tick(.01)
    assert(result.state=='fulfilled' and result.value[1]=='yes','genuine re-press during settle was lost')
    raw('Confirm',3); tick(.02); empty()
    -- Existing held A across entry, genuine release and new press arrive
    -- between polls. Do not require another release/tap to accept.
    raw('Confirm',1)
    result=one(); tick(.02); assert(result.state=='pending')
    raw('Confirm',3); raw('Confirm',1); raw('Confirm',3); tick(.01)
    assert(result.state=='fulfilled' and result.value[1]=='yes','release/re-press between polls was lost')
    empty()
    -- First fresh press at the boundary, before any neutral samples.
    result=one(); tick(.25)
    raw('Confirm',1); tick(.01)
    assert(result.state=='fulfilled' and result.value[1]=='yes','first fresh A after settle was dropped')
    raw('Confirm',3); tick(.02); empty()
    -- B must also work at the boundary (including a quick tap).
    result=one(); tick(.25)
    raw('Cancel',1); raw('Cancel',3); tick(.01)
    assert(result.state=='fulfilled' and result.value[1]==nil,'first fresh B after settle was dropped')
    empty()
    -- Synthetic non-direction releases cannot manufacture a new A press
    -- from state=2 or repeat=4 packets, even on ordinary non-settings menus.
    raw('Confirm',1)
    result=one()
    for _=1,8 do
        tick(.09); raw('Confirm',2); tick(.09); raw('Confirm',4); tick(.09)
        assert(result.state=='pending','held or repeat packet selected an ordinary menu')
    end
    -- State 1 is an intentional press even if the most recent packet was
    -- Held and a client release packet was omitted. No synthetic edge alone.
    raw('Confirm',2); raw('Confirm',1); tick(.01)
    assert(result.state=='fulfilled' and result.value[1]=='yes','explicit press after late held packet lost')
    raw('Confirm',3); tick(.02); empty()
    -- Settings row changes must not require a neutral poll after navigation.
    local p=MenuAPI.select(player_id,{type='option_menu',input_policy='settings',
        rows={{id='toggle',text='Toggle',value=true,adjust={kind='toggle'}},{id='finish',text='Finish'}},
        auto_cancel=false})
    local st=assert(MenuAPI.get_state(player_id)); tick(.25)
    raw('Confirm',1); tick(.01)
    assert(st.rows[1].value==false,'first fresh A did not toggle settings')
    raw('Confirm',3); raw('UI Down',1); tick(.02); assert(st.cursor==2)
    raw('UI Down',3); raw('Confirm',1); tick(.01)
    assert(p.state=='fulfilled' and p.value[1]=='finish','fresh A after row navigation was lost')
    raw('Confirm',3); tick(.02); empty()
    -- Re-arm at actual focus return. Parent receives no input from child,
    -- but a new release/press before the first resumed tick is valid.
    local parent=one(); tick(.25)
    local child=one(); tick(.25)
    raw('Cancel',1); tick(.01)
    assert(child.state=='fulfilled' and parent.state=='pending')
    raw('Cancel',3); tick(.25)
    raw('Confirm',1); tick(.01)
    assert(parent.state=='fulfilled' and parent.value[1]=='yes','parent did not rearm after child closed')
    raw('Confirm',3); tick(.02); empty()
    -- Same-button release/re-press across a child closing in the A handler.
    parent=one(); tick(.25); child=one(); tick(.25)
    raw('Confirm',1); tick(.01)
    assert(child.state=='fulfilled' and parent.state=='pending')
    raw('Confirm',3); raw('Confirm',1); tick(.01)
    assert(parent.state=='fulfilled' and parent.value[1]=='yes','same-tick focus-return A was lost')
    raw('Confirm',3); tick(.02); empty()
    -- Duplicate release packets are not evidence of another gesture.
    raw('Confirm',1); raw('Confirm',3); tick(.01)
    result=one(); raw('Confirm',3); raw('Confirm',1); tick(.01)
    assert(result.state=='pending','duplicate release allowed late opener through guard')
    raw('Confirm',3); raw('Confirm',1); tick(.01)
    assert(result.state=='fulfilled','actual new release/press did not rearm')
    raw('Confirm',3); tick(.02); empty()
    -- A longer owner-imposed swallow must still take precedence.
    result=one()
    local ctrl,owner=MenuAPI.get_state(player_id).control_session:input()
    assert(ctrl:get_physical_input_snapshot({})==nil,'foreign owner read button history')
    ctrl:swallow(.5,owner)
    raw('Confirm',1); raw('Confirm',3); raw('Confirm',1); tick(.01)
    assert(result.state=='pending','menu bypassed independent longer swallow')
    raw('Confirm',3); tick(.25); tick(.25)
    raw('Confirm',1); tick(.01)
    assert(result.state=='fulfilled','menu failed to recover after longer swallow')
    raw('Confirm',3); tick(.02); empty()
    print('PASS: responsive physical A/B, late opening press, quick re-press, first post-settle tap, held packet rejection, row and focus handoff')
end
local referee=require('scripts/ezlibs-custom/footbomb/referee_menu')
raw("UI Right",1)
local mode=referee.select_mode(player_id)
arm(); press('Confirm'); assert(mode.state=='fulfilled' and mode.value[1]==0)
raw("UI Right",3);tick()
local waiting=referee.select_waiting(player_id)
assert(#MenuAPI.get_state(player_id).rows==2,'waiting menu must not append a third Cancel row')
arm(); press('Cancel'); assert(waiting.state=='fulfilled' and waiting.value[1]==nil,'B must not cancel waiting match')
waiting=referee.select_waiting(player_id)
arm(); press('Confirm'); assert(waiting.state=='fulfilled' and waiting.value[1]==0)
local join=referee.select_join(player_id)
arm(); press('Cancel'); assert(join.state=='fulfilled' and join.value[1]==nil)
assert(next(panels)==nil); empty()
local match=referee.configure(player_id,{points_to_win=999,grace_enabled=true})
assert(match.state=='pending',tostring(match.error))
local setup=assert(MenuAPI.get_state(player_id)); arm()
local count=panel_creates
local arrow_id=setup.prefix..'_text_slice_row_1_right_1'
local arrow=assert(positions[arrow_id]); local ax,ay=arrow.x,arrow.y
press('UI Right'); assert(setup.rows[1].value==1)
assert(panel_creates==count,'score adjustment recreated background')
assert(arrow.x==ax and arrow.y==ay,'score adjustment moved right arrow')
press('UI Down'); arm(); press('Confirm'); assert(setup.rows[2].value==false)
assert(panel_creates==count,'grace toggle recreated background')
press('UI Down'); arm(); press('Confirm'); assert(setup.rows[3].value==false)
press('UI Down'); arm(); press('UI Right'); assert(setup.rows[4].value==2)
press('UI Down'); arm(); press('UI Right'); assert(setup.rows[5].value==4)
press('UI Down'); arm(); press('Confirm')
assert(match.state=='fulfilled' and match.value[1].points_to_win==1 and match.value[1].grace_enabled==false)
assert(match.value[1].powerups_enabled==false and match.value[1].small_bomb_points==2 and match.value[1].big_bomb_points==4)
assert(next(panels)==nil); empty()
-- Referee's opt-in settings policy: actual raw packets and physical axes.
-- Verify the cases that logical direction-release guards alone miss.
do
    local guarded=referee.configure(player_id,{points_to_win=10,grace_enabled=true})
    local st=assert(MenuAPI.get_state(player_id)); arm()
    assert(st.input_policy=="settings")
    -- Hold horizontal, press Down, then release Down while horizontal stays
    -- down. A synthesized Right edge must not touch the next row.
    raw('UI Right',1); tick(.02); assert(st.rows[1].value==11)
    raw('UI Down',1); tick(.02); assert(st.cursor==2 and st.rows[2].value==true)
    raw('UI Down',3); tick(.02)
    for _=1,20 do raw('UI Right',4); tick(.05) end
    assert(st.cursor==2 and st.rows[2].value==true,'held horizontal crossed a row')
    raw('UI Right',3); tick()
    -- A new deliberate horizontal tap toggles exactly once, even with client
    -- scroll packets and the controller's own generated repeat packets.
    raw('UI Right',1); tick(.02); assert(st.rows[2].value==false)
    for _=1,40 do raw('UI Right',4); tick(.05) end
    assert(st.rows[2].value==false,'toggle repeated while held')
    raw('UI Right',3); tick()
    press('UI Left'); assert(st.rows[2].value==true,'fresh toggle did not work')
    -- A diagonal vertical button changing shape must not double-navigate.
    raw('UI Down',1); tick(.02); assert(st.cursor==3)
    raw('UI Right',1); tick(.02); assert(st.cursor==3)
    raw('UI Right',3); tick(.02); assert(st.cursor==3)
    raw('UI Down',3); tick(); arm()
    -- A Confirm packet can synthesize release after 60ms. Late held packets
    -- are not new intentional presses and cannot oscillate Power-Ups.
    raw('Confirm',1); tick(.04); assert(st.rows[3].value==false)
    for _=1,8 do tick(.08); tick(.08); tick(.08); raw('Confirm',2); tick(.08) end
    assert(st.rows[3].value==false,'late held A toggled power-ups')
    raw('Confirm',3); arm(); press('Confirm'); assert(st.rows[3].value==true)
    press('UI Down'); assert(st.cursor==4); arm()
    -- Numeric hold: immediate single step, 0.42s initial delay, paced
    -- repeats, at most one per late tick even with many scroll packets.
    raw('UI Right',1); tick(.02); assert(st.rows[4].value==2)
    for _=1,7 do raw('UI Right',4); tick(.05) end
    assert(st.rows[4].value==2,'value repeated before initial delay')
    raw('UI Right',4); tick(.08); assert(st.rows[4].value==3)
    for _=1,3 do raw('UI Right',4); tick(.04) end
    assert(st.rows[4].value==3,'value repeated before paced interval')
    raw('UI Right',4); tick(.04); assert(st.rows[4].value==4)
    for _=1,10 do raw('UI Right',4) end; tick(1)
    assert(st.rows[4].value==5,'a slow tick replayed repeat backlog')
    -- Pressing A mid-axis cannot toggle/confirm anything. After scrolling
    -- down, held Right must not leak onto Big Bomb Pts.
    raw('Confirm',1); raw('UI Down',1); tick(.02)
    assert(st.cursor==5 and st.rows[5].value==3)
    raw('UI Down',3); raw('Confirm',3); tick(.02)
    for _=1,10 do tick(.1) end
    assert(st.rows[5].value==3)
    raw('UI Right',3); tick(); press('UI Right'); assert(st.rows[5].value==4)
    -- Opposite directions cancel physically: releasing just one must not
    -- reinterpret the other previously held key as an intentional press.
    raw('UI Left',1); raw('UI Right',1); tick(.02)
    raw('UI Left',3); tick(.02); tick(.25)
    assert(st.rows[5].value==4,'opposite-axis release changed value')
    raw('UI Right',3); tick(); press('UI Right'); assert(st.rows[5].value==5)
    -- Carryover across focus changes: still-held Right after a child closes
    -- must wait for neutral, then the next tap remains responsive.
    raw('UI Right',1); tick(.02); assert(st.rows[5].value==6)
    local overlay=assert(MenuAPI.open(player_id,{type='option_menu',rows={'Child'}}))
    assert(overlay and MenuAPI.close(player_id)); arm()
    for _=1,5 do tick(.2) end
    assert(st.rows[5].value==6,'resume leaked a held direction')
    raw('UI Right',3); tick(); press('UI Right'); assert(st.rows[5].value==7)
    press('UI Down'); arm(); press('Confirm')
    assert(guarded.state=='fulfilled' and guarded.value[1].big_bomb_points==7)
    empty()
    -- Carryover across fresh menus, even after synthetic non-direction
    -- release of the A press used to open the next menu.
    local mode=referee.select_mode(player_id); arm()
    raw('Confirm',1); tick(.02); assert(mode.state=='fulfilled')
    local next_mode=referee.select_mode(player_id); arm()
    for _=1,8 do raw('Confirm',2); tick(.08); tick(.08); tick(.08) end
    assert(next_mode.state=='pending','held A selected a newly opened referee menu')
    raw('Confirm',3); arm(); press('Cancel')
    assert(next_mode.state=='fulfilled' and next_mode.value[1]==nil)
    empty()
    print('PASS: referee physical-axis isolation, single-toggle presses, paced repeats, late held A, opposite directions, focus and menu handoff')
end
-- Native adjustable rows, auto-cancel, scrolling, and mug ownership.
local selected=MenuAPI.select(player_id,{type='settings_menu',title='Settings',visible_rows=3,anchor='center',mugshot={texture_path='mug',animation_path='mug.animation'},rows={
    {id='score',text='Score',value=5,adjust={kind='number',min=1,max=999,wrap=true}},
    {id='grace',text='Grace',value=true,adjust={kind='toggle'}},
    {id='choice',text='Mode',value='Easy',adjust={kind='choice',choices={'Easy','Hard'}}},
    {id='start',text='Start'},
}})
local settings=assert(MenuAPI.get_state(player_id)); arm(); count=panel_creates
press('UI Right'); assert(settings.rows[1].value==6)
press('UI Down'); press('Confirm'); assert(settings.rows[2].value==false)
press('UI Down'); press('UI Right'); assert(settings.rows[3].value=='Hard')
press('UI Down'); assert(settings.top_index==2)
assert(panel_creates==count,'navigation or native adjustment recreated background')
press('Confirm'); assert(selected.state=='fulfilled' and selected.value[1]=='start')
assert(next(panels)==nil); empty()
-- All rendered resources are removed during suspension and restored on resume.
local suspended=OptionMenu.select(player_id,{'A','B'},'Suspend')
local suspended_state=assert(MenuAPI.get_state(player_id)); arm()
local handoff=assert(suspended_state.control_session:begin_native_handoff({swallow_seconds=0}))
assert(next(panels)==nil); empty(); assert(handoff:resume()); arm()
assert(next(panels)~=nil and MenuAPI.get_state(player_id)==suspended_state)
emit('player_area_transfer',{player_id=player_id}); assert(suspended.state=='fulfilled' and suspended.value[1]==nil)
assert(next(panels)==nil); empty()
-- Failed panel creation rolls back the whole session, including partial panels.
local create=d.SlicedSprite.draw9
d.SlicedSprite.draw9=function(pid,id,...) if id:match('_body$') then return nil,'injected failure' end return create(pid,id,...) end
local failed=OptionMenu.select(player_id,{'A'},'Failed panel'); assert(failed.state=='fulfilled' and failed.value[1]==nil)
assert(not MenuAPI.is_open(player_id) and next(panels)==nil); empty()
d.SlicedSprite.draw9=create
print('PASS: shared 9-slice layout, zero-based facade, immediate handoff, actual FootBomb adjustments, native settings, scrolling, suspension and failed draw rollback')

-- Cross-type parity: all dynamic menus use one module and shared assets.
local dynamic=require('scripts/net-games/menuAPI/layouts/dynamic')
assert(dynamic==require('scripts/net-games/menuAPI/layouts/scrollable'))
assert(dynamic==require('scripts/net-games/menuAPI/layouts/sliced'))
local root='/server/assets/ui/menuAPI/'
local function assert_assets(st,track)
    local suffix=track and '-with-scrollbar' or ''
    assert(st.layout.header_texture==root..'options-header'..suffix..'.png')
    assert(st.layout.body_texture==root..'options-body'..suffix..'.png')
    assert(st.layout.header_animation==root..'options-header'..suffix..'.animation')
    assert(st.layout.body_animation==root..'options-body'..suffix..'.animation')
    assert(st.scroll_panels.track~=nil and track or not st.scroll_panels.track and not track)
end
local legacy_choice=OptionMenu.select(player_id,{'One','Two'},'Liberation')
local lib=assert(MenuAPI.get_state(player_id)); assert_assets(lib,false)
local lg=lib.scroll_geometry
assert(math.abs(lg.x+lg.w-234)<=0.5 and math.abs(lg.y+lg.hh+lg.bh-154)<=0.5,'Liberation lost bottom-right anchoring')
local header_id,body_id=lib.scroll_panels.header,lib.scroll_panels.body
local erases=panel_removes
MenuAPI.set_title(player_id,'A much longer Liberation title'); tick()
assert(lib.scroll_panels.header==header_id and lib.scroll_panels.body==body_id and panel_removes==erases,'Liberation resize erased panels')
arm(); press('Cancel'); assert(legacy_choice.value[1]==2); empty()

for _,kind in ipairs({'compact_menu','scroll_list','profile_list','option_menu','settings_menu'}) do
    local track=kind~='scroll_list' and kind~='profile_list'
    local st=assert(MenuAPI.open(player_id,{type=kind,title='Shared',anchor='center',counter=true,scrollbar=track,visible_rows=2,
        mugshot={texture_path='mug',animation_path='mug.animation',width=16,height=20,scale=1},
        rows={{id='score',text='Score',icon_texture='icon',icon_width=8,icon_height=8,value=999,adjust={kind='number',min=1,max=999,wrap=true}},
              {id='grace',text='Grace',value=true,adjust={kind='toggle'}},{id='leave',text='Leave'}},
        profile={title='Profile'}}))
    assert_assets(st,track)
    assert(st.scroll_render_layout.title_text=='Shared 1/3')
    assert(sprites[st.prefix..'_slice_mug'] and sprites[st.prefix..'_row_icon_1'])
    local g=st.scroll_geometry
    local mug=sprite_options[st.prefix..'_slice_mug']
    local group_left=mug.x
    local group_right=g.x+g.w
    if track then group_right=g.track_x+g.track_w end
    local right_edge=kind=='profile_list' and st.layout.profile_x-2 or 234
    assert(math.abs((group_left+group_right)/2-(6+right_edge)/2)<=1,'group anchor incorrect')
    assert(mug.x+8<g.x,'mug overlaps main panel')
    local id=st.prefix..'_text_slice_row_1_right_1'
    local x,y=assert(positions[id]).x,positions[id].y
    local pc,pe=panel_creates,panel_removes
    arm(); press('UI Right'); assert(st.rows[1].value==1)
    assert(positions[id].x==x and positions[id].y==y,'adjustment arrow moved')
    assert(panel_creates==pc and panel_removes==pe,'adjustment redrew backdrop')
    press('UI Down'); assert(st.scroll_render_layout.title_text=='Shared 2/3')
    press('Confirm'); assert(st.rows[2].value==false)
    assert(panel_creates==pc and panel_removes==pe,'counter or toggle redrew backdrop')
    if track then assert(sprites[st.prefix..'_scroll']) else assert(not sprites[st.prefix..'_scroll']) end
    MenuAPI.close(player_id); empty()
end
for _,kind in ipairs({'info_window','confirm_prompt'}) do
    local st=assert(MenuAPI.open(player_id,{type=kind,title='Shared',anchor='top_left',rows={'A'},lines={'Question'},
        mugshot={texture_path='mug',width=16,height=20,scale=1}}))
    assert_assets(st,false); assert(sprite_options[st.prefix..'_slice_mug'].x==6)
    MenuAPI.close(player_id); empty()
end
print('PASS: shared asset paths, unified imports, cross-type adjustable rows, counters, icons, mugshots, anchoring, optional track and stable resize')

-- Default headers carry only the authored title, even when scrolling.
-- Explicit opt-in remains tested in the cross-type fixture above.
for _,kind in ipairs({'compact_menu','scroll_list','profile_list','option_menu','settings_menu'}) do
    local st=assert(MenuAPI.open(player_id,{type=kind,theme='liberation',title='Choose Piece',visible_rows=2,
        rows={'One','Two','Three','Four'},profile={title='Profile'}}))
    assert(st.scrollable and st.scroll_render_layout.title_text=='Choose Piece')
    local width=st.scroll_geometry.total_w
    arm();press('UI Down');press('UI Down')
    assert(st.scroll_render_layout.title_text=='Choose Piece' and st.scroll_geometry.total_w==width)
    MenuAPI.set_title(player_id,'Your party 2/9');tick()
    assert(st.scroll_render_layout.title_text=='Your party 2/9','meaningful count changed')
    MenuAPI.close(player_id);empty()
end
local legacy=OptionMenu.select(player_id,{'A','B','C'},'Select option',{max_visible=2})
local legacy_state=assert(MenuAPI.get_state(player_id))
assert(legacy_state.scrollable and legacy_state.scroll_render_layout.title_text=='Select option')
arm();press('UI Down');assert(legacy_state.scroll_render_layout.title_text=='Select option')
arm();press('Cancel');assert(legacy.state=='fulfilled');empty()
legacy=OptionMenu.select(player_id,{'A','B','C'},'Diagnostic',{max_visible=2,counter=true})
legacy_state=assert(MenuAPI.get_state(player_id))
assert(legacy_state.scroll_render_layout.title_text=='Diagnostic 1/4')
arm();press('Cancel');assert(legacy.state=='fulfilled');empty()
print('PASS: all vertical menu defaults and OptionMenu omit scroll counters, explicit opt-in and authored counts retained')

-- Verify the production 9-slice implementation against the supplied animation
-- files and engine mocks (not just the high-level panel mock above).
local live,allocated,erase_fail={}, {}, nil
function Net.provide_asset_for_player() end
function Net.player_alloc_sprite(_,id) allocated[id]=true end
function Net.player_draw_sprite(_,asset,opts) assert(allocated[asset]); live[opts.id]=opts end
function Net.player_erase_sprite(_,id)
    if id==erase_fail then erase_fail=nil; error('injected transient erase failure') end
    live[id]=nil
end
function Net.player_dealloc_sprite(_,id) allocated[id]=nil end
-- Exercise real slicing with deterministic metrics when game assets are absent.
do
local boom=require('scripts/boom/main')
local original_load=boom.load
local states={top_left='CORNER_UL',top='EDGE_UC',top_right='CORNER_UR',left='EDGE_CL',center='CENTER',right='EDGE_RC',bottom_left='CORNER_LL',bottom='EDGE_LC',bottom_right='CORNER_LR'}
boom.load=function(path)
    local file=io.open(path,"rb")
    if file then file:close();return original_load(path) end
    assert(path:find("assets/ui/menuAPI/",1,true),path)
    local out={states={}}
    local function add(state,w,h) out.states[state]={framelist={{w=w,h=h,originx=0,originy=0}}} end
    if path:find('scrollbar-track',1,true) then
        for _,state in ipairs({'TOP','EDGE_1','CENTER','EDGE_2','BOTTOM'}) do add(state,13,7) end
    else
        local size=path:find('mugshot-backdrop',1,true) and 4 or 7
        for _,state in pairs(states) do add(state,size,size) end
    end
    return out
end
end
local real_slices=require('scripts/displayer/sliced-sprite')
d.Builder.sliceStyle9=function(texture,anim)
    local parts={}; for key,state in pairs({top_left='CORNER_UL',top='EDGE_UC',top_right='CORNER_UR',left='EDGE_CL',center='CENTER',right='EDGE_RC',bottom_left='CORNER_LL',bottom='EDGE_LC',bottom_right='CORNER_LR'}) do parts[key]={anim_state=state} end
    return {kind='9',orientation='horizontal',texture_path=texture,anim_path=anim,parts=parts}
end
d.Builder.sliceStyle5=function(texture,anim,states,orientation)
    local parts={}
    for i,state in ipairs({'TOP','EDGE_1','CENTER','EDGE_2','BOTTOM'}) do parts[i]={anim_state=state,stretch=i==2 or i==4} end
    return {kind='5',orientation=orientation,texture_path=texture,anim_path=anim,parts=parts}
end
d.SlicedSprite=real_slices
local real=assert(MenuAPI.open(player_id,{type='option_menu',title='Actual slices',rows={'One','Two'}}))
local n=0; for _ in pairs(live) do n=n+1 end; assert(n==18,'expected two actual 9-slice backgrounds')
local real_before=next(live); erase_fail=real_before
MenuAPI.close(player_id); assert(live[real_before],'failure injection did not retain slice')
tick(); assert(next(live)==nil,'slice retry left an object'); empty()
for _,kind in ipairs({'info_window','compact_menu','confirm_prompt'}) do
    local plain=assert(MenuAPI.open(player_id,{type=kind,rows={'One','Two'},lines={'Confirm this?'}}))
    local n=0; for id in pairs(live) do n=n+1; assert(not id:find('_track_',1,true)) end
    assert(n==18,'plain menu must render exactly 18 slices')
    MenuAPI.close(player_id); assert(next(live)==nil); empty()
end
local actual_scroll=assert(MenuAPI.open(player_id,{type='scroll_list',title='Actual track',rows=list_rows,visible_rows=4}))
local n5,n9=0,0
for id,opts in pairs(live) do
    if id:find('_track_',1,true) then n5=n5+1; assert(opts.z==219)
    else n9=n9+1; assert(opts.z==220) end
end
assert(n5==5 and n9==18,'expected five track and eighteen panel pieces')
local real_track=actual_scroll.scroll_panels.track
local prev=live['sliced_'..real_track..'_1']; assert(prev)
MenuAPI.refresh(player_id); tick(); assert(live['sliced_'..real_track..'_1']==prev,'unchanged track redrew')
-- The actual renderer must preserve fixed slices 1, 4 and 5 at
-- different heights, with no gaps or overlaps at their boundaries.
local function assert_track_geometry(st)
    local g=st.scroll_geometry
    local prefix='sliced_'..st.scroll_panels.track..'_'
    local fixed_height=7*g.scale
    local y=math.floor(g.track_y*2+0.5)
    local center_height
    for i=1,5 do
        local piece=assert(live[prefix..i])
        local h=piece.sy*7
        assert(math.abs(piece.y-y)<0.00001,'track seam at slice '..i)
        if i==2 then
            assert(math.abs(h-(g.hh*2-fixed_height))<0.00001,'slice 2 did not fill header remainder')
        elseif i==3 then
            center_height=h
            assert(math.abs(h-(g.bh*2-2*fixed_height))<0.00001,'center did not fill body remainder')
            local header_bottom=assert(live['sliced_'..st.scroll_panels.header..'_bottom_right'])
            local body_top=assert(live['sliced_'..st.scroll_panels.body..'_top_right'])
            assert(math.abs(piece.y-body_top.y)<0.00001,'center start differs from rendered body top')
            assert(math.abs(piece.y-(header_bottom.y+header_bottom.sy*7))<0.00001,'slice 2 end differs from rendered header bottom')
        else
            assert(math.abs(h-fixed_height)<0.00001,'fixed slice changed height: '..i)
        end
        assert(math.abs(piece.sx*13-math.floor(g.track_x*2+g.track_w*2+0.5)+math.floor(g.track_x*2+0.5))<0.00001,'track width changed')
        y=y+h
    end
    assert(math.abs(y-math.floor((g.track_y+g.track_h)*2+0.5))<0.00001,'track endpoint mismatch')
    local body_bottom=assert(live['sliced_'..st.scroll_panels.body..'_bottom_right'])
    assert(math.abs(y-(body_bottom.y+body_bottom.sy*7))<0.00001,'rendered track and body bottom edges differ')
    local header_top=assert(live['sliced_'..st.scroll_panels.header..'_top_right'])
    assert(math.abs(live[prefix..'1'].y-header_top.y)<0.00001,'rendered track and header top edges differ')
    assert(g.track_y==g.y and g.track_h==g.hh+g.bh,'track must span full header and body height')
    if #st.rows>1 then
        local center=assert(live[prefix..'3'])
        local at_end
        if st.cursor==1 then at_end=false
        elseif st.cursor==#st.rows then at_end=true end
        assert_thumb(st,at_end,center.y,center.sy*7,center.x,center.sx*13)
    else assert(not sprites[st.prefix..'_scroll'],'thumb must hide with one or zero options') end
    return center_height
end
local tall_center=assert_track_geometry(actual_scroll)
local previous_header_h=actual_scroll.scroll_geometry.hh
local previous_track_erase=0
local original_erase=Net.player_erase_sprite
Net.player_erase_sprite=function(pid,id)
    if id:find('_track_',1,true) then previous_track_erase=previous_track_erase+1 end
    return original_erase(pid,id)
end
MenuAPI.set_title(player_id,string.rep('W',50)); tick()
assert(actual_scroll.scroll_geometry.hh~=previous_header_h,'test did not change header height')
assert_track_geometry(actual_scroll)
MenuAPI.set_title(player_id,'Actual track'); tick()
assert(assert_track_geometry(actual_scroll)==tall_center,'center did not restore after title change')
assert(previous_track_erase==0,'track weights caused sprite erasure during resize')
MenuAPI.set_rows(player_id,{'One','Two'},true); tick()
assert(not actual_scroll.scroll_panels.track and not sprites[actual_scroll.prefix..'_scroll'])
assert(previous_track_erase==5,'removed track did not erase all five sprites')
tick(0.3); tick(); tick(); press('UI Down'); assert(actual_scroll.cursor==2)
press('UI Up'); assert(actual_scroll.cursor==1)
MenuAPI.set_rows(player_id,list_rows,true); tick()
assert(assert_track_geometry(actual_scroll)==tall_center,'center did not restore with menu')
assert(previous_track_erase==5,'restoring the scrollbar erased unexpected sprites')
Net.player_erase_sprite=original_erase
MenuAPI.close(player_id); assert(next(live)==nil); empty()
local fractional=assert(MenuAPI.open(player_id,{type='scroll_list',title='Scaled track',rows=list_rows,visible_rows=4,layout={slice_scale=1.5}}))
assert_track_geometry(fractional)
tick(0.3); tick(); tick()
for i=1,11 do press('UI Down'); assert_track_geometry(fractional) end
assert(fractional.cursor==12)
MenuAPI.set_rows(player_id,{'One'},true); tick()
assert(not fractional.scroll_panels.track and not sprites[fractional.prefix..'_scroll'])
MenuAPI.close(player_id); assert(next(live)==nil); empty()
local short=assert(MenuAPI.open(player_id,{type='scroll_list',title='Short track',rows=list_rows,visible_rows=1,layout={slice_scale=3,scroll_scale=4.5}}))
assert_track_geometry(short)
assert(sprite_options[short.prefix..'_scroll'].scale<4.5,'short center did not scale thumb down')
tick(0.3); tick(); tick()
for i=1,11 do press('UI Down'); assert_track_geometry(short) end
assert(short.cursor==12)
MenuAPI.close(player_id); assert(next(live)==nil); empty()
print('PASS: actual 5-slice and 9-slice geometry, thumb channel alignment and center-only travel at normal, fractional and short heights, full-height and header-seam alignment and cleanup')
-- Real slice renderer: optional track on a context menu uses identical geometry;
-- resizing a Liberation context menu preserves all 18 rendered slice IDs.
local cross=assert(MenuAPI.open(player_id,{type='settings_menu',scrollbar=true,rows=list_rows,visible_rows=4}))
assert_track_geometry(cross)
arm(); press('UI Down'); assert_track_geometry(cross)
MenuAPI.close(player_id); assert(next(live)==nil); empty()
local lib_real=assert(MenuAPI.open(player_id,{type='option_menu',title='Short',rows={'One','Two'}}))
local ids={}; for id in pairs(live) do ids[id]=true end
local real_erases=0
local erase_original=Net.player_erase_sprite
Net.player_erase_sprite=function(...) real_erases=real_erases+1; return erase_original(...) end
MenuAPI.set_title(player_id,'A much wider title'); tick()
assert(real_erases==0,'actual Liberation resize erased slice sprites')
for id in pairs(ids) do assert(live[id],'actual Liberation resize lost original slice ID') end
Net.player_erase_sprite=erase_original
MenuAPI.close(player_id); assert(next(live)==nil); empty()
print('PASS: actual context-menu track geometry and stable Liberation panel resize')
-- Profile uses the actual 7px panel and 4px backdrop animation assets.
local details={title='MegaMan',mug_texture='mug',mug_width=40,mug_height=48,mug_scale=2,
    scrollbar=true,visible_lines=3,lines={'HP: 100','Attack: 1','Speed: 1','Charge: 1','An especially long description which must wrap beside the portrait.'}}
local card=assert(MenuAPI.open(player_id,{type='profile_list',rows={'One','Two'},profile=details}))
local g=card.profile_geometry
local pg=card.profile_panels_state
assert(g.visible==3 and g.max_offset>1)
assert(g.mug.sx==2 and g.mug.sy==2,'requested mug size unnecessarily reduced')
assert(g.back_w>=g.mug.w and g.back_h>=g.mug.h)
assert(math.abs(g.mug.x+g.mug.w/2-g.back_x-g.back_w/2)<=0.25)
assert(math.abs(g.mug.y+g.mug.h/2-g.back_y-g.back_h/2)<=0.25)
assert(g.text_x>=g.back_x+g.back_w and g.back_y+g.back_h<=g.y+g.hh+g.bh)
assert(card.scroll_geometry.track_x+card.scroll_geometry.track_w<g.x)
assert(live['sliced_'..pg.mug_backdrop..'_top_left'].sx*4==8)
local prefix='sliced_'..pg.scroll_panels.track..'_'
local third=assert(live[prefix..'3']); local fourth=assert(live[prefix..'4'])
assert(third.y==(g.y+g.hh)*2 and fourth.y==(g.y+g.hh+g.bh-14)*2)
local thumb=assert(sprite_options[card.prefix..'_profile_scroll']); assert(thumb.y*2==third.y)
local header=live['sliced_'..pg.scroll_panels.header..'_top_left']
arm(); press('UI Right'); assert(card.profile_offset==2 and card.cursor==1)
assert(sprite_options[card.prefix..'_profile_scroll'].y>thumb.y)
assert(live['sliced_'..pg.scroll_panels.header..'_top_left']==header,'profile scrolling redrew panels')
assert(MenuAPI.scroll_profile(player_id,999)); tick()
thumb=sprite_options[card.prefix..'_profile_scroll']; assert(card.profile_offset==g.max_offset)
assert(thumb.y*2+thumb.scale*13<=fourth.y+1e-7)
assert(not MenuAPI.scroll_profile(player_id,1))
press('UI Down'); assert(card.profile_offset==1 and card.cursor==2)
local stable_id=pg.scroll_panels.body
local original_erase=Net.player_erase_sprite; local profile_erases=0
Net.player_erase_sprite=function(...) profile_erases=profile_erases+1; return original_erase(...) end
details.mug_height=60; MenuAPI.set_profile(player_id,details); tick()
assert(card.profile_panels_state.scroll_panels.body==stable_id and profile_erases==0,'resizing profile erased panel slices')
Net.player_erase_sprite=original_erase
MenuAPI.set_profile(player_id,{title='No mugshot',lines={'Only one line'}}); tick()
assert(not sprites[card.prefix..'_profile_mug'] and not sprites[card.prefix..'_profile_scroll'])
assert(not card.profile_panels_state.mug_backdrop and not card.profile_panels_state.scroll_panels.track)
MenuAPI.close(player_id); assert(next(live)==nil); empty()
do
local detail=assert(MenuAPI.open(player_id,{type='profile_list',rows={'One'},profile={title='Text',
    scrollbar=true,visible_lines=2,lines={'Same line','Same line','Same line'}}}))
local dg=detail.profile_geometry
assert(dg.track and detail.profile_panels_state.scroll_panels.track and sprites[detail.prefix..'_profile_scroll'])
local dw,dx=dg.total_w,dg.x
MenuAPI.set_profile(player_id,{title='Text',scrollbar=true,visible_lines=2,lines={'Same line','Same line'}});tick()
dg=detail.profile_geometry
assert(not dg.track and dg.w==dw and dg.x==dx and not detail.profile_panels_state.scroll_panels.track
    and not sprites[detail.prefix..'_profile_scroll'])
MenuAPI.set_profile(player_id,{title='Text',scrollbar=true,visible_lines=2,lines={'Same line','Same line','Same line'}});tick()
dg=detail.profile_geometry
assert(dg.track and dg.total_w==dw and dg.x==dx and detail.profile_panels_state.scroll_panels.track)
MenuAPI.close(player_id);assert(next(live)==nil);empty()
end
local no_track=assert(MenuAPI.open(player_id,{type='profile_list',rows={'One'},profile={title='Text',visible_lines=1,lines={'First','Second','Third'}}}))
assert(not no_track.profile_geometry.track and no_track.profile_geometry.max_offset==3)
arm(); press('UI Right'); assert(no_track.profile_offset==2)
MenuAPI.close(player_id); assert(next(live)==nil); empty()
print('PASS: actual dynamic profile panels and mugshot backdrop, centering, independent scrolling, track limits, stable resize and teardown')
-- Exercise the real Gold Prog selector through the shared MenuAPI and actual
-- slice geometry (network sprite calls remain mocked).
local selector_event
package.loaded['scripts/ezlibs-scripts/eznpcs/eznpcs']={add_event=function(event) selector_event=event end}
local Selector=require('scripts/ezlibs-custom/nebulous-liberations/liberations/mission_selector')
local mission_areas={'LiberationNormalMode','DEBUGLIB','LiberationEasyMode','LiberationHardMode','NewLiberation1','testlib','liberation_clone','default'}
Net.list_areas=function() return mission_areas end
Net.get_area_name=function(area) return area end
Net.list_objects=function(area) return area=='default' and {} or {'config','spawn','boss','hole'} end
Net.get_object_by_id=function(area,id)
    if id=='config' then return {type='Liberation Config',custom_properties={['Liberation Tileset']='test.tsx',['Target Phase Count']=area=='LiberationEasyMode' and '10' or '13',['Target Player Count']='3',['Minimum Target Phase Count']='1',['Max Order Points']='40'}} end
    if id=='spawn' then return {name='Spawn',type='Spawn Point'} end
    if id=='boss' then return {type='Boss Dark Panel'} end
    if id=='hole' then return {type='Dark Hole'} end
end
async=function(fn) return Async.promisify(coroutine.create(fn)) end
await=Async.await
local launched={}
Selector.register({start_game_for_player=function(pid,area,dest)
    assert(not MenuAPI.is_open(pid),'mission launched before menu teardown')
    launched[#launched+1]=area
end})
selector_event.action({},player_id)
local selector=assert(MenuAPI.get_state(player_id),'selector failed to open')
assert(selector.type==5 and selector.inline_profile and #selector.rows==8)
assert(selector.rows[1].text=='Easy Liberation' and selector.rows[8]._auto_cancel)
assert(selector.scroll_render_layout.title_text==selector.title,'mission selection header has an automatic count')
assert(not selector.profile_geometry and not selector.profile_panels_state,'unexpected separate detail panel')
assert(not selector.profile.lines and not selector.text_slots.profile_title and not selector.text_slots.profile_line_1)
local g=selector.scroll_geometry
assert(g.mug and selector.inline_mug_state.mug_backdrop)
assert(g.layout.header_texture:match('/profile%-header%.png$') and g.layout.body_texture:match('/profile%-body%.png$'))
assert(g.back_x>=g.x and g.back_x+g.back_w<=g.x+g.w and g.back_y>=g.y+g.hh and g.back_y+g.back_h<=g.y+g.hh+g.bh)
assert(math.abs(g.mug.x+g.mug.w/2-g.back_x-g.back_w/2)<=0.25)
assert(math.abs(g.mug.y+g.mug.h/2-g.back_y-g.back_h/2)<=0.25)
assert(selector.text_slots.row_1.x>g.back_x+g.back_w)
assert(sprite_options[selector.prefix..'_cursor'].x>=g.back_x+g.back_w)
local n=0; for _ in pairs(live) do n=n+1 end; assert(n==32,'expected 18 panel, 5 track and 9 mug backdrop slices')
assert_track_geometry(selector)
local body_id=selector.scroll_panels.body
local mug_id=selector.inline_mug_state.mug_backdrop
local old_body=live['sliced_'..body_id..'_top_left']
local old_mug=live['sliced_'..mug_id..'_top_left']
local thumb_y=sprite_options[selector.prefix..'_scroll'].y
arm(); press('UI Right'); assert(selector.cursor==1 and not MenuAPI.scroll_profile(player_id,1))
press('UI Down'); assert(selector.rows[selector.cursor].id=='mission:LiberationNormalMode')
assert(sprite_options[selector.prefix..'_scroll'].y>thumb_y,'thumb did not follow selection')
assert(selector.scroll_panels.body==body_id and selector.inline_mug_state.mug_backdrop==mug_id)
assert(live['sliced_'..body_id..'_top_left']==old_body and live['sliced_'..mug_id..'_top_left']==old_mug,'selection redrew backdrop')
press('Confirm'); assert(#launched==1 and launched[1]=='LiberationNormalMode'); assert(next(live)==nil); empty()
selector_event.action({},player_id); arm(); press('UI Up')
local cancel=MenuAPI.get_state(player_id); assert(cancel.rows[cancel.cursor]._auto_cancel)
assert_track_geometry(cancel); press('Confirm')
assert(#launched==1); assert(next(live)==nil); empty()
selector_event.action({},player_id); arm(); press('Cancel'); assert(#launched==1 and next(live)==nil); empty()
mission_areas={'default'}; selector_event.action({},player_id)
assert(MenuAPI.get_state(player_id).rows[1].enabled==false); arm(); press('Cancel')
assert(#launched==1); assert(next(live)==nil); empty()
-- Generic inline profile can be used without a scrollbar and resize a mugshot
-- without leaving resources or opening a second panel.
local inline=assert(MenuAPI.open(player_id,{type='profile_list',profile_layout='inline',anchor='center',scrollbar=false,rows={'One','Two'},profile={mug_texture='mug',mug_width=40,mug_height=48,mug_scale=2}}))
assert(not inline.scroll_panels.track and not inline.profile_panels_state)
assert(inline.scroll_geometry.mug.sx==2 and inline.scroll_geometry.bh>=inline.scroll_geometry.back_h)
local original_body=inline.scroll_panels.body
MenuAPI.set_profile(player_id,{mug_texture='mug',mug_width=60,mug_height=80,mug_scale=2}); tick()
assert(inline.scroll_panels.body==original_body and inline.scroll_geometry.mug and inline.text_slots.row_1.x>=inline.scroll_geometry.back_x+inline.scroll_geometry.back_w)
MenuAPI.set_profile(player_id,{}); tick(); assert(not inline.inline_mug_state.mug_backdrop and not sprites[inline.prefix..'_profile_mug'])
MenuAPI.close(player_id); assert(next(live)==nil); empty()
print('PASS: Gold Prog single inline profile, discovery, selection-based thumb, stable panels, confirm/cancel/empty cleanup, optional track and mugshot resize/removal')
-- Test the production UISafe allocation generation and retry behavior.
package.loaded['scripts/net-games/ui-safe']=nil
local safe=require('scripts/net-games/ui-safe')
assert(safe.draw(player_id,'menuapi_retry_test','asset',{x=1,y=1}))
local previous=next(live); erase_fail=previous
assert(safe.erase(player_id,'menuapi_retry_test'))
assert(safe.draw(player_id,'menuapi_retry_test','asset',{x=2,y=2}))
safe.retry_menu_cleanup(); assert(not live[previous] and next(live),'retry erased replacement or left old sprite')
assert(safe.erase(player_id,'menuapi_retry_test')); assert(next(live)==nil)
print('PASS: real 9-slice geometry/assets, slice erase retry, and UISafe stale-generation cleanup')

-- Party browser uses actual MenuAPI stack and guarded input, not a native quiz.
local Browser=require('scripts/ezlibs-scripts/ezparty-menu')
Net.get_player_name=function(pid) return pid end
Net.get_player_mugshot=function() return {texture_path='mug',animation_path='mug.animation'} end
local candidates={{party={id='p1',leader_id='Alpha',members={'a'},max_members=4},joinable=true},
    {party={id='p2',leader_id='Beta',members={'b'},max_members=1},joinable=false}}
local allowed=true
local applied
local promise=Browser.select(player_id,candidates,{
    options_for=function(id)
        if id=='p1' then return {{id='join',text='Join party'}} end
        return {{id='unavailable',text='Unavailable',enabled=false}}
    end,
    apply=function(id,choice)
        if not allowed then return false,'Party is full.' end
        applied=id; return choice=='join'
    end,
})
local root=assert(MenuAPI.get_state(player_id)); assert(root.rows[1].text=="Alpha's Party" and root.rows[1].icon_scale==0.5)
assert(root.rows[2].right=='1/1')
assert(root.rows[1].highlight_tint and root.scroll_panels.body)
local root_body=root.scroll_panels.body
arm(); press('Confirm'); local child=assert(MenuAPI.get_state(player_id)); assert(child~=root and child.title=='Party options')
assert(root.scroll_panels.body==root_body and child.layout.z>root.layout.z)
arm(); press('Cancel'); assert(MenuAPI.get_state(player_id)==root and promise.state=='pending')
arm(); press('Confirm'); child=assert(MenuAPI.get_state(player_id)); assert(child~=root)
allowed=false; arm(); press('Confirm')
assert(MenuAPI.get_state(player_id)==child and child.rows[1].text=='Party is full.' and not applied)
arm(); press('Cancel'); assert(MenuAPI.get_state(player_id)==root and promise.state=='pending')
allowed=true; arm(); press('Confirm'); arm(); press('Confirm')
assert(applied=='p1' and MenuAPI.get_state(player_id)==root and promise.state=='pending')
arm(); press('Cancel'); assert(promise.state=='fulfilled' and not MenuAPI.is_open(player_id)); empty()
local p=Browser.select(player_id,candidates); arm(); press('Confirm'); emit('player_area_transfer',{player_id=player_id})
assert(p.state=='fulfilled' and p.value[1]==nil and not MenuAPI.is_open(player_id)); empty()
print('PASS: party mugshots, offset child, live action errors, confirmed mutation, transfer cleanup')

-- Own party first, clearly marked, and real live roster rows never selectable.
local owner_party={id='own',leader_id=player_id,activity='nebulous-liberations',max_members=9,members={}}
owner_party.members[1]={player_id=player_id,online=true}
for i=2,9 do owner_party.members[i]={player_id='Member'..i,online=true} end
-- Every roster size uses the same two-column grid, including an empty
-- right cell for odd counts. Preserve member order and passive entries.
for count=1,9 do
    local party={leader_id=player_id,members={}}
    for i=1,count do party.members[i]=owner_party.members[i] end
    local rows=Browser.roster_rows(party,player_id)
    assert(#rows==math.ceil(count/2))
    for i,row in ipairs(rows) do
        assert(row.roster and row.roster_columns==2 and row.selectable==false)
        assert(row.id=='member:'..party.members[2*i-1].player_id)
        local expected=party.members[2*i]
        if expected then
            assert(row.second_cell and row.second_cell.id=='member:'..expected.player_id
                and row.second_cell.selectable==false)
        else
            assert(row.second_cell==nil)
        end
    end
end
local live_candidates={candidates[1],{party=owner_party,is_own=true}}
local live_promise=Browser.select(player_id,live_candidates,{
    candidates=function()return live_candidates end,
    options_for=function(id)
        return {{id='leave',text='Leave party'},{id='private',text='Go private'}}
    end,
})
local own_root=assert(MenuAPI.get_state(player_id))
assert(own_root.rows[1].id=='own' and own_root.rows[1].text:find('Your party:',1,true)==1)
assert(own_root.title=='Available Parties' and own_root.rows[1].tint and own_root.vertical_navigation_priority)
arm(); press('Confirm')
local roster_child=assert(MenuAPI.get_state(player_id))
assert(roster_child~=own_root and roster_child.title=='Your party')
assert(roster_child.rows[1].roster_columns==2 and roster_child.rows[1].second_cell and not roster_child.rows[1].selectable)
assert(roster_child.rows[roster_child.cursor].id=='leave')
assert(roster_child.scroll_render_layout.visible_rows>=#roster_child.rows)
owner_party.members[9]=nil
emit('tick',{delta_time=0.25});tick()
assert(roster_child.rows[5].id=='leave','roster did not refresh while popup open')
-- Keep the popup open across both directions of the old 4/5 breakpoint.
local saved_members={}
for i=1,8 do saved_members[i]=owner_party.members[i] end
for i=8,5,-1 do owner_party.members[i]=nil end
emit('tick',{delta_time=0.25});tick()
assert(roster_child.rows[1].roster_columns==2 and roster_child.rows[2].second_cell
    and roster_child.rows[3].id=='leave')
owner_party.members[5]=saved_members[5]
emit('tick',{delta_time=0.25});tick()
assert(roster_child.rows[1].roster_columns==2 and roster_child.rows[3].roster_columns==2
    and roster_child.rows[3].second_cell==nil and roster_child.rows[4].id=='leave')
owner_party.members[5]=nil
emit('tick',{delta_time=0.25});tick()
assert(roster_child.rows[1].roster_columns==2 and roster_child.rows[3].id=='leave')
assert(roster_child.rows[roster_child.cursor].id=='leave')
for i=5,8 do owner_party.members[i]=saved_members[i] end
emit('tick',{delta_time=0.25});tick()
assert(roster_child.rows[5].id=='leave')
print('PASS: fixed two-column rosters for 1-9 members, live 4/5 transitions and stable action selection')
arm();press('Cancel')
assert(MenuAPI.get_state(player_id)==own_root and own_root.title=='Available Parties' and own_root.rows[1].right=='8/9')
arm();press('Cancel');assert(live_promise.state=='fulfilled');empty()

-- Real roster overview. Revalidate role before A; no new controller or
-- accidental action after a held button across this menu transition.
local host=true
local function overview_rows()
    local rows=Browser.roster_rows(owner_party,player_id)
    rows.title=host and 'Your party 8/9 - Host' or 'Your party 8/9 - Member'
    rows[#rows+1]={id='missions',text='Select mission',enabled=host}
    rows[#rows+1]={id='parties',text='Browse / manage parties'}
    return rows
end
local overview=Browser.overview(player_id,overview_rows,function()return true end)
local overview_state=assert(MenuAPI.get_state(player_id))
assert(overview_state.rows[overview_state.cursor].id=='missions')
host=false;emit('tick',{delta_time=0.25});tick()
assert(overview_state.title:find('Member',1,true) and overview_state.rows[overview_state.cursor].id=='parties')
arm();press('Confirm')
assert(overview.state=='fulfilled' and overview.value[1]=='parties' and not MenuAPI.is_open(player_id));empty()
print('PASS: own party precedence, live 9-slot two-column roster, role/selection refresh and child cleanup')

-- Actual Gold Prog uses the overview for a real party, and blocks a guest
-- from starting. B returns from the mission list to the overview.
local RealParty=require('scripts/activityAPI/party')
local prog_party=assert(RealParty.create(player_id,{activity='nebulous-liberations',max_members=9,visibility='public'}))
assert(RealParty.join('prog_guest',prog_party.id))
mission_areas={'LiberationEasyMode','default'}
selector_event.action({},player_id)
local prog=assert(MenuAPI.get_state(player_id))
assert(prog.title=='Your party 2/9 - Host' and prog.rows[prog.cursor].id=='missions'
    and prog.rows[1].roster_columns==2 and prog.rows[1].second_cell and prog.rows[2].id=='missions')
arm();press('Confirm')
assert(MenuAPI.get_state(player_id).type==5 and MenuAPI.get_state(player_id).title=='Liberations')
arm();press('Cancel')
assert(MenuAPI.get_state(player_id).title=='Your party 2/9 - Host')
assert(RealParty.set_leader(player_id,'prog_guest'))
emit('tick',{delta_time=0.25});tick()
prog=assert(MenuAPI.get_state(player_id))
assert(prog.title=='Your party 2/9 - Member' and prog.rows[prog.cursor].id=='parties')
arm();press('Cancel');assert(not MenuAPI.is_open(player_id));empty()
assert(RealParty.leave(player_id))
assert(RealParty.disband('prog_guest'))
print('PASS: live Gold Prog host/guest overview, mission list Back, leader migration and cleanup')



-- FootBomb custom selectors share the same polling safeguards, even though
-- their arrow/skin visuals are not rendered by MenuAPI.
do
    local SelectorInput=require('scripts/ezlibs-custom/footbomb/selector_input')
    local rep={control=assert(Interface.begin(player_id,{owner='footbomb:test', profile='minigame'}))}
    SelectorInput.bind(rep)
    assert(MenuAPI.selector==require('scripts/net-games/menuAPI/selector').open)
    do
    local older=assert(MenuAPI.selector(rep.control,{axis='horizontal'}))
    local current=assert(MenuAPI.selector(rep.control,{axis='vertical'}))
    assert(not older:is_alive() and not older:close() and current:is_current())
    assert(not MenuAPI.selector(rep.control,{axis='invalid'}) and current:is_current())
    assert(current:close() and not current:close() and rep.control:is_current())
    end
    local outputs={}
    local active=true
    Net:on('tick',function(event)
        if not active then return end
        local phase, action, value=SelectorInput.poll(rep,event.delta_time)
        if action then outputs[#outputs+1]={phase,action,value} end
    end)
    local function raw(name,state)
        emit('virtual_input',{player_id=player_id,events={{name=name,state=state}}})
    end
    local function expect(phase,action,value)
        local e=table.remove(outputs,1)
        assert(e and e[1]==phase and e[2]==action and e[3]==value,
            'unexpected selector command: '..tostring(e and e[1])..' '..tostring(e and e[2])..' '..tostring(e and e[3]))
        assert(#outputs==0,'extra input leaked through')
    end
    local function quiet() assert(#outputs==0,'stale input reached FootBomb') end
    -- Custom selectors use the same physical A/B history. A real new press
    -- inside their settle interval must work without waiting two polls.
    raw('Confirm',1); SelectorInput.activate(rep,'bomb')
    raw('Confirm',3); raw('Confirm',1); tick(.01)
    expect('bomb','confirm')
    raw('Confirm',3); tick(.01)
    raw('Cancel',1); SelectorInput.activate(rep,'navi')
    raw('Cancel',3); raw('Cancel',1); tick(.01)
    expect('navi','back')
    raw('Cancel',3); tick(.02); quiet()
    -- Direction and A held before entry (including repeat packets) are dropped.
    raw('UI Left',1); raw('Confirm',1)
    SelectorInput.activate(rep,'bomb')
    for _=1,6 do raw('Confirm',2); tick(.08); quiet() end
    raw('Confirm',3); raw('UI Left',3); tick(); tick(); tick(); quiet()
    press('UI Right'); expect('bomb','navigate',1)
    -- A quick direction tap that begins and ends before the poll is valid.
    raw('UI Left',1); raw('UI Left',3); tick(); expect('bomb','navigate',-1)
    -- Holding a skin direction cannot repeatedly respawn/repaint the preview.
    raw('UI Right',1); tick(); expect('bomb','navigate',1)
    tick(.25); tick(.25); quiet(); raw('UI Right',3); tick()
    raw('Confirm',1); tick(); expect('bomb','confirm')
    SelectorInput.activate(rep,'navi')
    for _=1,6 do raw('Confirm',2); tick(.08); quiet() end
    raw('Confirm',3); tick(); tick(); tick()
    press('UI Up'); expect('navi','navigate',-1)
    press('UI Down'); expect('navi','navigate',1)
    -- Simultaneous navigation and A should only move; never accept old preview.
    raw('UI Up',1); raw('Confirm',1); tick(); expect('navi','navigate',-1)
    raw('UI Up',3); raw('Confirm',3); tick(); tick(); tick(); quiet()
    -- Navigation takes priority over simultaneous A/B, matching the current
    -- FootBomb selector contract. A newly pressed B returns to the ball phase.
    press('UI Left'); quiet()
    raw('Cancel',1); raw('Confirm',1); raw('UI Down',1); tick()
    expect('navi','navigate',1)
    raw('Cancel',3); raw('Confirm',3); raw('UI Down',3); arm(); quiet()
    raw('Cancel',1); tick(); expect('navi','back')
    SelectorInput.activate(rep,'bomb')
    for _=1,6 do raw('Cancel',2); raw('Confirm',2); tick(.08); quiet() end
    raw('Cancel',3); raw('Confirm',3); raw('UI Down',3); tick(); tick(); tick()
    press('Cancel'); quiet() -- no previous phase from ball selection
    press('UI Right'); expect('bomb','navigate',1)
    arm(); press('Confirm'); expect('bomb','confirm')
    SelectorInput.activate(rep,'navi'); arm()
    press('UI Up'); expect('navi','navigate',-1)
    -- A child can own the same controller token. FootBomb must not steal its
    -- Up/Down/A, and two focus transitions between ticks also re-arm the root.
    local menu=assert(MenuAPI.open(player_id,{parent_session=rep.control,type='option_menu',rows={'first','second'},auto_cancel=false}))
    arm(); press('UI Down'); assert(menu.cursor==2); quiet()
    MenuAPI.close(player_id); arm(); tick(); tick(); quiet()
    press('UI Down'); expect('navi','navigate',1)
    -- Phase transition during a child cannot consume the child's inputs.
    do
    local prior=rep.selector_input
    local overlay=assert(MenuAPI.open(player_id,{parent_session=rep.control,rows={'one','two'}}))
    assert(not SelectorInput.activate(rep,'bomb') and not prior:is_alive())
    arm();press('UI Down');assert(overlay.cursor==2);quiet()
    MenuAPI.close(player_id);arm();quiet()
    press('UI Right');expect('bomb','navigate',1)
    SelectorInput.activate(rep,'navi');arm()
    end
    -- An overlay that opens and closes between polls still triggers a guard.
    local instant=assert(MenuAPI.open(player_id,{parent_session=rep.control,rows={'one'}}))
    assert(instant)
    MenuAPI.close(player_id)
    raw('UI Up',1); tick(); quiet()
    raw('UI Up',3); arm(); tick(); tick()
    press('UI Up'); expect('navi','navigate',-1)
    -- Same guard applies to Navi and direction confirmation submenus.
    arm(); raw('Confirm',1); tick(); expect('navi','confirm')
    SelectorInput.deactivate(rep)
    local result=assert(SelectorInput.confirm(player_id,rep,'Use MegaMan?'))
    assert(MenuAPI.get_state(player_id).control_session.parent==rep.control)
    for _=1,6 do raw('Confirm',2); tick(.08); assert(result.state=='pending'); quiet() end
    raw('Confirm',3); tick(); tick(); tick()
    press('UI Down'); arm(); press('Confirm')
    assert(result.state=='fulfilled' and result.value[1]=='no')
    assert(rep.control:is_current() and not rep.selector_confirmation)
    SelectorInput.activate(rep,'navi'); arm(); press('UI Down'); expect('navi','navigate',1)
    arm(); press('Confirm'); expect('navi','confirm')
    SelectorInput.deactivate(rep)
    result=assert(SelectorInput.confirm(player_id,rep,'Use MegaMan?')); arm(); press('Confirm')
    assert(result.state=='fulfilled' and result.value[1]=='yes')
    assert(rep.control:is_current() and not rep.selector_confirmation)
    SelectorInput.activate(rep,'direction'); arm()
    press('UI Down'); press('Cancel'); quiet()
    press('UI Left'); expect('direction','navigate','Left')
    press('UI Up'); expect('direction','navigate','Up')
    press('UI Right'); expect('direction','navigate','Right')
    arm(); press('Confirm'); expect('direction','confirm')
    SelectorInput.deactivate(rep)
    result=assert(SelectorInput.confirm(player_id,rep,'Kick Right?')); arm(); press('Cancel')
    assert(result.state=='fulfilled' and result.value[1]==nil)
    SelectorInput.activate(rep,'direction'); arm(); tick(); quiet()
    press('UI Up'); expect('direction','navigate','Up')
    arm(); press('Confirm'); expect('direction','confirm')
    SelectorInput.deactivate(rep)
    result=assert(SelectorInput.confirm(player_id,rep,'Defend Up?'))
    -- Match finish/disconnect shuts down its exact child, with no resource leak.
    SelectorInput.deactivate(rep); tick()
    assert(result.state=='fulfilled' and result.value[1]==nil and rep.control:is_current())
    -- Power-up choice is exactly one of three, B cannot skip, and held A
    -- carried into this round cannot choose a power or a direction.
    raw('Confirm',1); tick()
    local powers=assert(SelectorInput.choose_powerup(player_id,rep,'Kicker',{
        {id='big_bomb',text='Big Bomb'}, {id='power_kick',text='Power Kick'}, {id='trick_shot',text='Trick Shot'},
    }))
    for _=1,6 do raw('Confirm',2); tick(.08); assert(powers.state=='pending'); quiet() end
    raw('Confirm',3); arm()
    press('Cancel'); assert(powers.state=='pending')
    press('UI Down'); arm(); press('Confirm')
    assert(powers.state=='fulfilled' and powers.value[1]=='power_kick')
    assert(rep.control:is_current() and not rep.selector_confirmation)
    SelectorInput.activate(rep,'direction'); arm(); quiet()
    press('UI Right'); expect('direction','navigate','Right')
    SelectorInput.deactivate(rep)
    powers=assert(SelectorInput.choose_powerup(player_id,rep,'Defender',{
        {id='bomb_guard',text='Bomb Guard'}, {id='wide_guard',text='Wide Guard'}, {id='power_guard',text='Power Guard'},
    }))
    SelectorInput.deactivate(rep); tick()
    assert(powers.state=='fulfilled' and powers.value[1]==nil and rep.control:is_current())
    rep.control:close(); active=false
    assert(not MenuAPI.is_open(player_id) and Interface.get_active(player_id)==nil)
    empty(); assert(next(live)==nil)
    print('PASS: FootBomb ball/Navi/direction, fresh A/B, quick taps, no hold repeats, child focus, confirm/No/B, match cleanup')
end

-- Numeric editor uses the real input owner, dynamic renderer and guards.
do
    local value,reason
    local parent=assert(MenuAPI.open(player_id,{rows={{id="edit",text="Edit HP"}},auto_cancel=false,
        close_on_select=false,input_policy="settings",on_confirm=function()
            assert(MenuAPI.open_number(player_id,{title="Set HP",value=1200,min=1,max=9999},function(v,r) value,reason=v,r end))
            return true
        end}))
    arm()
    raw('Confirm',1);tick()
    local child=assert(MenuAPI.get_state(player_id))
    assert(child~=parent and child.control_session.parent==parent.control_session)
    for _=1,5 do raw('Confirm',2);tick(.1) end
    assert(MenuAPI.get_state(player_id)==child and reason==nil,"held A accepted numeric editor")
    raw('Confirm',3);arm()
    press('UI Right');press('UI Up') -- 1300
    press('UI Right');press('UI Down') -- 1390 (digit wraps, no borrowing)
    press('UI Right');press('UI Up') -- 1391
    arm();press('Confirm')
    assert(value==1391 and reason=="select" and MenuAPI.get_state(player_id)==parent,"wrong precise value or parent return")
    -- Carry-over A cannot reopen editor while held.
    arm();press('Confirm')
    assert(MenuAPI.get_state(player_id)~=parent)
    arm();press('UI Up');press('Cancel')
    assert(value==nil and reason=="cancel" and MenuAPI.get_state(player_id)==parent)
    MenuAPI.close(player_id);empty()

    local promise=MenuAPI.select_number(player_id,{value=1,min=1,max=9999})
    arm()
    press('UI Right');press('UI Right');press('UI Right');press('UI Down') -- 0000
    arm();press('Confirm')
    assert(promise.state=="pending","zero was accepted")
    press('UI Up');arm();press('Confirm')
    assert(promise.state=="fulfilled" and promise.value[1]==1,"minimum HP rejected")
    empty()

    promise=MenuAPI.select_number(player_id,{value=9999,min=1,max=9999})
    arm();press('Confirm')
    assert(promise.state=="fulfilled" and promise.value[1]==9999,"maximum HP rejected")
    empty()
    promise=MenuAPI.select_number(player_id,{min=10,max=1})
    assert(promise.state=="fulfilled" and promise.value[1]==nil)
    empty()

    -- Closing a root session also closes its active precise-number child.
    parent=assert(MenuAPI.open(player_id,{rows={"Parent"}}))
    local closed=0
    assert(MenuAPI.open_number(player_id,{value=500},function(v) assert(v==nil);closed=closed+1 end))
    parent.control_session:close();tick()
    assert(closed==1 and not MenuAPI.is_open(player_id))
    empty()
    print('PASS: numeric editor physical input, independent digits, min/max validation, held A, cancel, exact parent and nested cleanup')
end

-- Drive the actual host-settings module through the real MenuAPI/input path.
do
    local Host=require("scripts/ezlibs-custom/nebulous-liberations/liberations/host_settings")
    local result
    local st=assert(Host.open(player_id,{mission="Fixture",allow_pve=true,allow_pvp=true,
        defaults={boss_hp=2000,liberator_hp=800}},function(v) result=v end))
    local function focus() return st.rows[st.cursor] end
    arm()
    assert(focus().id=="mode" and focus().value=="PvE")
    local width=st.scroll_geometry.total_w
    press('UI Right');assert(focus().value=="PvP")
    assert(st.scroll_geometry.total_w==width,"PvE/PvP setup width changed")
    press('UI Down');assert(focus().id=="boss_hp")
    press('UI Right');assert(focus().value=="2100")
    raw('UI Down',1);raw('UI Right',1);tick()
    raw('UI Down',3);tick();tick(.25);tick(.25)
    assert(focus().id=="liberator_hp" and focus().value=="Map 800","diagonal changed next HP")
    raw('UI Right',3);arm()
    press('UI Right');assert(focus().value=="900")
    press('Confirm');assert(MenuAPI.get_state(player_id)~=st)
    arm();press('UI Right');press('UI Up') -- 0900 -> 0000 (9 -> 0)
    press('UI Up') -- 0100
    arm();press('Confirm')
    assert(MenuAPI.get_state(player_id)==st and focus().value=="100")
    -- Clamping to 1 must not shift the whole slider onto an n+1 grid.
    arm();press('UI Left');assert(focus().value=="1")
    press('UI Left');assert(focus().value=="1")
    press('UI Right');assert(focus().value=="100")
    press('UI Right');assert(focus().value=="200")
    press('UI Left');assert(focus().value=="100")
    press('UI Down');assert(focus().id=="increment")
    press('UI Left');assert(focus().value==10)
    press('UI Up');press('UI Right');assert(focus().value=="110")
    press('UI Down');press('UI Down');assert(focus().id=="reset")
    press('Confirm');assert(st.rows[2].value=="Map 2000" and st.rows[3].value=="Map 800")
    press('UI Down');assert(focus().id=="continue")
    arm();press('Confirm')
    assert(result and result.mode=="versus" and result.boss_hp==nil and result.liberator_hp==nil)
    empty()
    print('PASS: actual Liberation settings, quick/precise editing, increment, diagonal isolation, reset defaults, apply')

    -- Exercise the same HP rows in the live rules child: both boundaries,
    -- off-grid exact values, all four increments, and committed result.
    st=assert(Host.open(player_id,{mission="Fixture",allow_pvp=true,edit_only=true,
        initial={mode="versus",boss_hp=9999,liberator_hp=1},
        defaults={boss_hp=2000,liberator_hp=800}},function(v) result=v end))
    arm()
    assert(focus().id=="boss_hp" and focus().value=="9999")
    press('UI Right');assert(focus().value=="9999")
    press('UI Left');assert(focus().value=="9900")
    press('UI Right');assert(focus().value=="9999")
    press('UI Down');assert(focus().id=="liberator_hp" and focus().value=="1")
    press('UI Down');assert(focus().id=="increment")
    press('UI Right');assert(focus().value==1000)
    press('UI Up');press('UI Right');assert(focus().value=="1000")
    press('UI Up');press('UI Left');assert(focus().value=="9000")
    press('UI Down');press('UI Down');press('UI Right');assert(focus().value==1)
    press('UI Up');press('UI Left');assert(focus().value=="999")
    press('UI Down');press('UI Right');assert(focus().value==10)
    press('UI Up');press('UI Right');assert(focus().value=="1000")
    press('UI Down');press('UI Right');assert(focus().value==100)
    press('UI Up');press('UI Left');assert(focus().value=="900")
    press('UI Down');press('UI Down');press('UI Down')
    assert(focus().id=="continue");arm();press('Confirm')
    assert(result.boss_hp==9000 and result.liberator_hp==900)
    empty()
    print('PASS: HP quick step grid, both endpoints, all increments, live rules commit')
end
