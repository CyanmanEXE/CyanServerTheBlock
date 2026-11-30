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
    draw = function(_, id, texture) sprites[id] = texture; return true end,
    erase = function(_, id) sprites[id] = nil; return true end,
    safe_provide = function() return true end,
}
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
assert(#st.rows == 14, 'All 13 abilities and Cancel should be present')
assert(st.rows[1].right == 'Owned', 'Current ability should show Owned')
assert(st.cursor == 2, 'First unowned ability should be selected')
assert(st.control_session:is_current(), 'Menu did not own PlayerInterface focus')
assert(ctrl:get_input_owner() ~= nil, 'Controller was not claimed')
tick(0.2) -- clear the post-open stale-input guard
tick(); tick() -- two neutral samples arm Confirm and Cancel

-- Verify real Up/Down events reach MenuAPI with its owner token.
press('UI Down')
assert(st.cursor == 3, 'Down input did not reach Gold Prog menu')
press('UI Up')
assert(st.cursor == 2, 'Up input did not reach Gold Prog menu')
press('Confirm')
assert(items.WideSwrd == 1 and not items.HeroSwrd,
    'Confirm did not purchase/activate the selected Liberation ability')
assert(MenuAPI.get_state(player_id) == st, 'Purchase unexpectedly closed the menu')
assert(st.rows[2].right == 'Owned', 'The newly acquired ability did not show Owned')
assert(st.rows[1].right == 'Unlocked', 'The previous ability did not retain its unlock')
press('Cancel')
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
assert(greeting_menu.cursor == 3, 'Input did not navigate after welcome textbox')
press('Cancel')
assert(greeting_promise.state == 'fulfilled',
    'Greeting shop conversation did not complete on Cancel')
assert(Interface.release_capture(player_id, 'eznpcs'))
assert(lock_count == 2 and unlock_count == 2,
    'Welcome-to-shop transition leaked a PlayerInterface capture')
print('PASS: Gold Prog 13-ability Up/Down/Confirm/Cancel, named capture and welcome handoff')

-- Every type can be refreshed without recreating text; removing content
-- retires its glyphs and icons. The same-ID updates are coalesced per tick.
local function empty() assert(next(glyphs)==nil, 'orphan glyph'); assert(next(sprites)==nil, 'orphan sprite') end
empty()
for _, kind in ipairs({'scroll_list','info_window','compact_menu','confirm_prompt','profile_list'}) do
    local menu = assert(MenuAPI.open(player_id, {type=kind, title='Original',
        rows={{id='a',text='Long row',right='123',icon_texture='icon'},{id='b',text='Second'}},
        profile={title='Profile',lines={'Line'},mug_texture='mug'},lines={'Question'}}))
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
local d=package.loaded['scripts/displayer/displayer']
local panels, panel_creates, panel_removes = {},0,0
function d:getScreenDimensions() return 480,320 end
d.Builder={panelTextChild=function(text,opts) return {text=text,opts=opts} end,
    columnPanelOptions=function(opts) return opts end,
    sliceStyle9=function(texture,anim) return {texture=texture,anim=anim} end}
d.SlicedSprite={draw9=function(_,id,x,y,w,h,style,opts)
    assert(not panels[id], 'panel ID reused while live')
    assert(x>=0 and y>=0 and x+w<=480 and y+h<=320,'panel outside screen')
    panels[id]={x=x,y=y,opts=opts}; panel_creates=panel_creates+1; return panels[id]
end,erase=function(_,id) if panels[id] then panel_removes=panel_removes+1 end; panels[id]=nil end}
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
local referee=require('scripts/ezlibs-custom/footbomb/referee_menu')
local match=referee.configure(player_id,{points_to_win=999,grace_enabled=true})
assert(match.state=='pending',tostring(match.error))
local setup=assert(MenuAPI.get_state(player_id)); arm()
local count=panel_creates
local arrow_id=setup.prefix..'_text_slice_row_1_right_1'
local arrow=assert(positions[arrow_id]); local ax,ay=arrow.x,arrow.y
press('UI Right'); assert(setup.slice_config.aligned_values[1].value=='1')
assert(panel_creates==count,'score adjustment recreated background')
assert(arrow.x==ax and arrow.y==ay,'score adjustment moved right arrow')
press('UI Down'); press('Confirm'); assert(setup.slice_config.aligned_values[2].value=='Off')
assert(panel_creates==count,'grace toggle recreated background')
press('UI Down'); press('Confirm'); assert(match.state=='fulfilled' and match.value[1].points_to_win==1 and match.value[1].grace_enabled==false)
assert(next(panels)==nil); empty()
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
local real_slices=require('scripts/displayer/sliced-sprite')
d.Builder.sliceStyle9=function(texture,anim)
    local parts={}; for key,state in pairs({top_left='CORNER_UL',top='EDGE_UC',top_right='CORNER_UR',left='EDGE_CL',center='CENTER',right='EDGE_RC',bottom_left='CORNER_LL',bottom='EDGE_LC',bottom_right='CORNER_LR'}) do parts[key]={anim_state=state} end
    return {kind='9',orientation='horizontal',texture_path=texture,anim_path=anim,parts=parts}
end
d.SlicedSprite=real_slices
local real=assert(MenuAPI.open(player_id,{type='option_menu',title='Actual slices',rows={'One','Two'}}))
local n=0; for _ in pairs(live) do n=n+1 end; assert(n==18,'expected two actual 9-slice backgrounds')
local real_before=next(live); erase_fail=real_before
MenuAPI.close(player_id); assert(live[real_before],'failure injection did not retain slice')
tick(); assert(next(live)==nil,'slice retry left an object'); empty()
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
