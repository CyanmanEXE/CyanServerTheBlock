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
local H=require("scripts/net-game-tourney/host-settings")
local Picker=require("scripts/net-game-tourney/npc-picker")
local mask={}
local function cfg()return H.resolve({board_type="hosted"},{allowed_npc_ids=mask}),1 end
Picker.open(player_id,nil,function()return true end,cfg,function(v)mask=v end)
local function current()return MenuAPI.get_state(player_id)end
local function settle() tick(.25);tick();tick() end
settle()
local parent=current()
local function row()return parent.rows[parent.cursor] end
assert(row().id=="ranks")
press("Confirm");settle();assert(current()~=parent)
press("Confirm");assert(#mask==19)
press("UI Down");press("Confirm");assert(#mask==0)
press("Cancel");settle();assert(current()==parent)
for i=1,7 do press("UI Down") end
assert(row().navi=="npc:colonel")
press("Confirm");assert(current()==parent and row().rank==1)
press("UI Right");press("Confirm")
assert(mask[1]=="npc:colonel@2",tostring(mask[1]))
press("UI Right");press("Confirm");assert(mask[1]=="npc:colonel@23")
press("UI Left");press("Confirm");assert(mask[1]=="npc:colonel@3")
press("Cancel");assert(current()==parent and not row().rank)
press("Confirm");press("UI Left");assert(row().rank==8)
press("UI Right");press("UI Right");press("UI Right");press("Confirm")
assert(#mask==0)
press("UI Down");assert(row().id=="rank_done")
press("Confirm");assert(current()==parent and row().navi=="npc:colonel" and not row().rank)
for i=1,15 do press("UI Down") end
assert(row().navi=="npc:woodman")
press("Confirm");press("UI Right");press("Confirm");press("Cancel")
assert(mask[1]=="npc:woodman@2" and not row().rank)
local D=require("scripts/net-games/menuAPI/layouts/dynamic")
for i=1,19 do
    press("Confirm")
    assert(row().rank)
    local slot=parent.cursor-parent.top_index+1
    local label=parent.text_slots["row_"..slot]
    local edge=label.x+D.measure(label.text,label.font,label.style.scale)
    for j=1,#row().right_parts do
        local part=assert(parent.text_slots["right_part_"..slot.."_"..j])
        assert(part.x>=edge-0.01,label.text.." overlap")
        edge=part.x+D.measure(part.text,part.font,part.style.scale)
        assert(edge<=parent.scroll_render_layout.x+parent.scroll_render_layout.trailing_right+0.01,label.text.." overflow")
    end
    press("Cancel");press("UI Up")
end
press("Cancel");assert(not current())
print("PASS inline rank editing, last row, A, B, Done, global rank submenu")
