-- Run from server root. Actual surface, TextDisplay, Dialogue and nameplate
-- animation engine; only network rendering, font, and input capture mocked.
package.path = './?.lua;./?/init.lua;' .. package.path
local listeners, drawn = {}, {}
local pressed, current, finishes = nil, nil, 0
Net = {}
function Net:on(name, cb) listeners[name]=listeners[name] or {}; table.insert(listeners[name],cb) end
function Net.provide_asset_for_player() end
function Net.player_alloc_sprite() end
function Net.player_dealloc_sprite() end
function Net.play_sound_for_player() end
function Net.player_draw_sprite(_, _, props) drawn[props.id]=props end
function Net.player_erase_sprite(_, id) drawn[id]=nil end
local function emit(name, event) for _,cb in ipairs(listeners[name] or {}) do cb(event) end end
local function tick(dt) emit('tick',{delta_time=dt}); pressed=nil end
local log=setmetatable({}, {__index=function() return function() end end})
package.loaded['scripts/net-games/logging']={get=function() return log end}
package.loaded['scripts/displayer/logging']={get=function() return log end}
local font={}
function font:getGlyphDimensions() return 5,8 end
function font:isBattleFont() return false end
function font:getVirtualAdvance(_,_,scale) return 3*scale end
function font:drawGlyph(_,_,_,_,_,opts) drawn[opts.instance_id]=opts; return opts.instance_id end
function font:eraseGlyph(_,id) drawn[id]=nil end
package.loaded['scripts/displayer/font-system']=font
local Text=require('scripts/displayer/text-display')
local api={}
for _, name in ipairs({'getTextBoxData','getTextBoxState','createTextBox','advanceTextBox','closeTextBox','setKeepAlive'}) do
    api[name]=function(...) return Text[name](Text,...) end
end
package.loaded['scripts/displayer/displayer']={Text=api}
package.loaded['scripts/net-games/main']={}
package.loaded['scripts/net-games/dialogue/prompt']={}
package.loaded['scripts/net-games/dialogue/prompt_vertical']={}
package.loaded['scripts/player-interface/main']={begin=function()
    assert(not current,'old session was not released')
    local s={alive=true}
    function s:is_current() return current==self end
    function s:is_alive() return self.alive end
    function s:guard_input() end
    function s:input() return {is_action_pressed=function(_,action) return pressed==action end},'owner' end
    function s:on_close(cb) self.closed=cb end
    function s:close() self.alive=false; current=nil; if self.closed then self.closed() end end
    current=s; return s
end}
local BN=require('scripts/net-games/bn-textbox')
local Dialogue=require('scripts/net-games/dialogue/dialogue')
local NP=require('scripts/net-games/ui/nameplate-service')
local V=require('scripts/net-games/ui/textbox-surface')
local root='ng_dialogue_box_p_gold'
local function panel_scale()
    assert(drawn[root..'_fill'] and drawn[root..'_frame'],'missing panel layers')
    assert(drawn[root..'_fill'].sy==drawn[root..'_frame'].sy,'frame/fill out of sync')
    assert(drawn[root..'_frame'].r==207,'lost gold tint')
    return drawn[root..'_frame'].sy
end
local function no_text()
    for id in pairs(drawn) do assert(not id:match('^gold_char_'),'dialogue glyph leaked during fold') end
end
local function open(animated)
    return BN.show('p','HELLO!',{box_id='gold',name='GOLD PROG',frame_tint={r=207,g=160,b=58},
        mugshot_texture='/mug.png',mugshot_anim_path='/mug.animation',
        backdrop_animate=animated,backdrop_open_seconds=0.14,backdrop_close_seconds=0.14,
        nameplate_dur=0.14,nameplate_close_dur=0.14,on_finish=function()
            assert(not current,'callback before input release')
            assert(next(drawn)==nil,'callback before visual cleanup')
            finishes=finishes+1
        end})
end
open(true); assert(panel_scale()<2 and not drawn[root..'_mug']); no_text()
assert(Text:getTextBoxState('p','gold')=='paused')
pressed='Confirm'; tick(0.05); assert(panel_scale()<2 and not drawn[root..'_mug']); no_text()
tick(0.10); assert(panel_scale()==2 and drawn[root..'_mug']); assert(Text:getTextBoxState('p','gold')=='printing')
pressed='Confirm'; tick(0.02); assert(Text:getTextBoxState('p','gold')=='waiting')
pressed='Confirm'; tick(0.02); assert(Dialogue.is_active('p') and current and finishes==0)
assert(not drawn[root..'_mug']); no_text()
tick(0.05); assert(panel_scale()<2 and current and finishes==0)
tick(0.10); tick(0.02); assert(finishes==1 and not Dialogue.is_active('p')); assert(next(drawn)==nil)
-- Close during opening, then forced session teardown during animation.
open(true); tick(0.03); local before=panel_scale(); Dialogue.close('p'); tick(0.03)
assert(panel_scale()<=before); no_text(); assert(not drawn[root..'_mug'])
current:close(); tick(0.3); assert(next(drawn)==nil and not Dialogue.is_active('p') and finishes==1)
-- Same box ID replacement must not let old transition draw over the new box.
open(true); tick(0.03); open(false); assert(panel_scale()==2 and drawn[root..'_mug'])
current:close(); tick(0.3); assert(next(drawn)==nil)
-- Ordinary dialogue is still immediate, with only the existing nameplate close.
open(false); assert(panel_scale()==2 and drawn[root..'_mug']); assert(Text:getTextBoxState('p','gold')=='printing')
Dialogue.close('p'); tick(0.05); assert(panel_scale()==2); tick(0.2); tick(0.02); assert(finishes==2)
assert(not NP.is_attached('p','gold') and next(drawn)==nil)
-- Transfer/forced session closure and disconnect leave no animation draws.
open(true); current:close(); tick(0.3); assert(next(drawn)==nil)
print('PASS: actual textbox fold, gold tint, text/mugshot visibility, input handoff, interrupted opening, forced cleanup, same-ID replacement, ordinary dialogue')

-- Overlay-only dialogue has no control session and must be explicitly retired
-- during a full-screen takeover. Its own visual cleanup must still run.
local exclusive=false
package.loaded['scripts/player-interface/main'].is_screen_exclusive=function() return exclusive end
assert(Dialogue.start('p',{'OVERLAY'},{
    input_mode='overlay_only',
    ui={box_id='overlay',backdrop={x=1,y=209,width=478,height=104,animate=true}},
    on_complete=function() error("an interrupted dialogue must not finish") end
}))
assert(Dialogue.is_active('p') and not current and next(drawn))
exclusive=true
assert(Dialogue.force_close('p','tournament_board'))
assert(not Dialogue.is_active('p') and next(drawn)==nil)
assert(not Dialogue.start('p',{'Blocked'},{input_mode='overlay_only'}))
tick(0.3);assert(next(drawn)==nil)
exclusive=false
open(false); assert(Dialogue.is_active('p'))
Dialogue.force_close('p','test');tick(0.3)
assert(not current and not Dialogue.is_active('p') and next(drawn)==nil and finishes==2)
print('PASS: immediate overlay-only interruption, no completion callback, exclusive screen rejects new overlay, later dialogue works')
