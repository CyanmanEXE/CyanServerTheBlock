-- Run from the server root. Real MenuAPI, PlayerInterface, Boom and SlicedSprite.
-- Native rendering, textbox state and server events are simulated.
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

Async = require('scripts/utils/async')
local Interface = require('scripts/player-interface/main')
local MenuAPI = require('scripts/net-games/menuAPI/main')
local player_id = 'catalog_test'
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
local D=package.loaded['scripts/displayer/displayer']
package.loaded['scripts/net-games/ui/nameplate-service']={}
package.loaded['scripts/displayer/text-display']={resetTextBox=function() end}
package.loaded['scripts/net-games/ui/textbox-surface']={
    text_rect=function() return 0,100,200,30 end,release_hold=function()end
}
function D.Text.getTextBoxData() return {x=1,y=208,page_count=1,current_page=1} end
function D.Text.getTextBoxState() return "waiting" end
function D.Text.closeTextBox() end
function D.Text.createTextBox() end
function D.Font.getGlyphDimensions() return 6,11 end
local assets,live={},{}
function Net.provide_asset_for_player(pid,path) assets[path]=true end
function Net.player_alloc_sprite(pid,id,v) assert(assets[v.texture_path]) end
function Net.player_draw_sprite(pid,id,opt) live[opt.id]=opt end
function Net.player_erase_sprite(pid,id) live[id]=nil end
function D.Text.drawMarquee() end
function D.Text.removeMarquee() end
local function wait(n) for i=1,n do tick(.033) end end
for _,side in ipairs({"right","left"}) do
 for _,width in ipairs({180,238}) do
 for _,rows in ipairs({3,5,8}) do
 local opts={}
 for i=1,99 do opts[i]={id=i,text='Item '..i} end
 opts[100]={id='exit',text='Exit'}
 local chosen
 local id=assert(MenuAPI.open_catalog(player_id,{
  catalog={preview_side=side,width=width,visible_rows=rows},options=opts,
  ui={box_id="test"},layout={text_intro_enabled=true},keep_textbox=false,
  selection_behavior="callback_only",
  on_choose=function(row,index,o)
    chosen=row.id
    if row.id=='exit' then o:start_close('exit',false) end
  end
 }))
 wait(45)
 local st=assert(MenuAPI.get_state(player_id))
 local c=st.catalog
 assert(c:ready())
 assert((c.card.x<c.list*c.scale+c.instance:menu_origin())==(side=="left"))
 assert(next(live) and next(glyphs))
 for i=1,rows do press("UI Down") end
 assert(st.cursor==rows+1 and st.top_index==2)
 press("Confirm")
 assert(chosen==rows+1)
 local o=c.instance
 o:set_locked(true)
 local child=assert(Interface.begin(player_id,{owner="confirm",profile="menu",parent=st.control_session,capture=false}))
 press("UI Down")
 assert(st.cursor==rows+1)
 child:close()
 o:set_locked(false)
 wait(10)
 assert(st.cursor==rows+1 and st.control_session:is_current())
 press("Cancel")
 assert(st.cursor==100 and st.top_index==101-rows)
 press("Cancel")
 wait(12)
 assert(not MenuAPI.is_open(player_id))
 assert(not next(live) and not next(glyphs),"leaked visuals")
 end
 end
end
print('Catalog navigation and cleanup passed')

for _,frames in ipairs({1,12,40}) do
 local opts={{id="one",text="First"},{id="exit",text="Exit"}}
 assert(MenuAPI.open_catalog(player_id,{options=opts,ui={box_id="short"}}))
 wait(frames)
 local st=assert(MenuAPI.get_state(player_id))
 assert(not st.catalog.ids["short_menu_bg_track"])
 if frames==40 then
    for i=1,9 do table.insert(opts,1,{id=i,text="Test"}) end
    assert(MenuAPI.set_rows(player_id,opts,true))
    wait(2)
    assert(st.cursor==10 and st.catalog.ids["short_menu_bg_track"])
 end
 emit("player_area_transfer",{player_id=player_id})
 wait(3)
 assert(not MenuAPI.is_open(player_id) and not next(live) and not next(glyphs))
end
print("Catalog transfer cleanup, short lists and live updates passed")

-- Run both real NPC registrations through Talk and the shared vertical bridge.
local npc,goodbye,question
package.loaded['scripts/net-games/npcs/bot']={spawn=function(spec) npc=spec end}
package.loaded['scripts/net-games/ui/bot-style']={build=function() return {box_id='prog'} end}
package.loaded['scripts/net-games/dialogue/dialogue']={
    is_active=function() return false end,
    start=function(pid,lines,opts) goodbye=lines[1]; opts.on_complete(); return "done" end
}
package.loaded['scripts/net-games/dialogue/prompt']={instances={},yesno=function(pid,opts)
    question=opts.question
    return nil,"simulate unavailable prompt"
end}
local Talk=require("scripts/net-games/npcs/talk")
function Talk.prompt_yesno(pid,q,cfg,name,callbacks) callbacks.on_yes() end
function Talk._build_ui() return {box_id="prog"} end
for file,side in pairs({prog_shop="right",prog_vert_prompt_emerald="left"}) do
    require("scripts/net-games/npcs/"..file)
    npc.on_interact(player_id,0,npc.name)
    wait(45)
    local st=assert(MenuAPI.get_state(player_id))
    assert(st.catalog.side==side and #st.rows==100 and st.rows[100].id=="exit")
    assert(st.catalog.base[1]==(side=="left" and 60 or 72))
    question=nil
    press("Confirm")
    assert(question and question:find("Item 01",1,true))
    assert(st.catalog:ready())
    goodbye=nil
    press("Cancel")
    press("Cancel")
    wait(15)
    assert(goodbye and not MenuAPI.is_open(player_id) and not next(live) and not next(glyphs))
end
print("Both Prog registrations, confirmation recovery and goodbye passed")

local id=assert(MenuAPI.open_catalog(player_id,{items={{name="Repair",price=100,id="repair"},{id="exit",name="Exit"}},
    catalog={height=110,preview_side="left"},ui={box_id="priced"}}))
wait(45)
local st=assert(MenuAPI.get_state(player_id))
assert(st.rows[1].shop_name=="Repair" and st.rows[1].shop_price==100)
assert(st.catalog.height==110 and not assets["/server/assets/net-games/ui/prompt_vert_menu_shop_an.png"])
assert(assets["/server/assets/net-games/ui/catalog.png"] and assets["/server/assets/net-games/ui/catalog.animation"])
MenuAPI.close_all(player_id)
assert(not next(live) and not next(glyphs))
print("Priced rows, separated assets and explicit teardown passed")
