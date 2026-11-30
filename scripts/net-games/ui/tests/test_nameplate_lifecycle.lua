-- Real TextDisplay + nameplate service, mocked client drawing and animations.
-- Run from server root: lua scripts/net-games/ui/tests/test_nameplate_lifecycle.lua
package.path = './?.lua;./?/init.lua;' .. package.path
local listeners, drawn, animations, retired = {}, {}, {}, {}
local serial = 0
Net = {}
function Net:on(name, cb) listeners[name]=listeners[name] or {}; table.insert(listeners[name],cb) end
function Net.provide_asset_for_player() end
function Net.player_alloc_sprite() end
function Net.player_dealloc_sprite() end
function Net.player_draw_sprite(_, _, props) drawn[props.id]=true end
function Net.player_erase_sprite(_, id) drawn[id]=nil end
local function emit(name, event) for _,cb in ipairs(listeners[name] or {}) do cb(event) end end
local log=setmetatable({}, {__index=function() return function() end end})
package.loaded['scripts/net-games/logging']={get=function() return log end}
package.loaded['scripts/displayer/logging']={get=function() return log end}
local font={}
function font:getGlyphDimensions() return 5,8 end
function font:isBattleFont() return false end
function font:getVirtualAdvance(_,_,scale) return 3*scale end
function font:drawGlyph(_,_,_,_,_,opts) drawn[opts.instance_id]=true; return opts.instance_id end
function font:eraseGlyph(_,id) drawn[id]=nil end
package.loaded['scripts/displayer/font-system']=font
local engine={}
function engine.animate(_,target,_,options)
    serial=serial+1; animations[serial]={target=target,options=options}; return serial
end
function engine.stop_animation(id)
    local a=animations[id]; if not a then return false end
    animations[id]=nil; retired[#retired+1]=a
    if a.options.on_complete then a.options.on_complete(a.target,true) end
    return true
end
function engine.delay() serial=serial+1; return serial end
function engine.cancel_delay() end
local function complete(id)
    local a=assert(animations[id]); a.options.on_update(a.target)
    if not a.options.loop then
        animations[id]=nil
        if a.options.on_complete then a.options.on_complete(a.target,false) end
    end
end
local function finish_unfold()
    for id,a in pairs(animations) do if not a.options.loop then complete(id); return end end
    error('missing unfold')
end
local function stale_updates()
    for _,a in ipairs(retired) do
        if a.options.on_update then a.options.on_update(a.target) end
        if a.options.on_complete then a.options.on_complete(a.target,false) end
    end
end
package.loaded['scripts/animation-engine/animation-engine']=engine
local Text=require('scripts/displayer/text-display')
package.loaded['scripts/displayer/displayer']={Text={setKeepAlive=function(...) return Text:setKeepAlive(...) end}}
local NP=require('scripts/net-games/ui/nameplate-service')
local function attach(name)
    local data=assert(Text:getTextBoxData('p','gold'))
    NP.attach('p',nil,'gold',data,{text=name,frame={r=200},dur=0.2})
    return data
end
local function open(name)
    Text:createTextBox('p','gold','Welcome',0,0,200,30,{})
    return attach(name)
end
local function clean()
    assert(not NP.is_attached('p','gold'))
    assert(next(drawn)==nil,'orphan frame or glyph')
    assert(next(animations)==nil,'orphan animation')
    stale_updates(); assert(next(drawn)==nil,'retired animation redrew sprites')
end
open('GOLD PROG'); finish_unfold(); assert(next(drawn))
Text:closeTextBox('p','gold'); clean() -- forced close with bob running
local old=open('GOLD PROG'); finish_unfold()
local new=open('X'); finish_unfold(); assert(NP.is_attached('p','gold'))
NP.erase('p',nil,old); assert(NP.is_attached('p','gold'),'stale erase retired replacement')
stale_updates(); for id in pairs(drawn) do assert(id:find(new.nameplate.idp,1,true)) end
assert(NP.begin_close('p',nil,new,{})); assert(NP.is_attached('p','gold'))
finish_unfold(); clean(); Text:closeTextBox('p','gold')
open('GOLD PROG'); finish_unfold(); assert(NP.begin_close('p',nil,Text:getTextBoxData('p','gold'),{}))
for id in pairs(animations) do engine.stop_animation(id) end
clean(); Text:closeTextBox('p','gold') -- interrupted close also cleans up
open('GOLD PROG'); finish_unfold(); emit('player_area_transfer',{player_id='p'}); clean()
open('GOLD PROG'); finish_unfold(); emit('player_disconnect',{player_id='p'}); clean()
print('PASS: nameplate normal/forced/interrupted close, same-ID replacement, stale callbacks, transfer and disconnect')
