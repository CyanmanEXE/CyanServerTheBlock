-- Real PlayerControl, MenuAPI, TournamentFlow, async promises. Mock only
-- native rendering, battle/roster dependencies, and camera fade scheduling.
-- Run from server root: lua scripts/net-game-tourney/tests/test_board_ui_takeover.lua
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
local hud_count=0
function Net.toggle_player_hud() hud_count=hud_count+1 end
function Net.get_player_area() return 'default' end
local connected=true
local in_widget=false
local battling=false
function Net.is_player() return connected end
function Net.is_player_in_widget() return in_widget end
function Net.is_player_battling() return battling end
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


local metrics={}
function metrics:getGlyphDimensions(_,ch) return ch==" " and 3 or 6,10 end
function metrics:getGlyphState(_,ch) return ch~=" " and ch or nil end
function metrics:getVirtualAdvance(_,ch,scale) local w=self:getGlyphDimensions(nil,ch); return (w+1)*(scale or 2)/2 end
package.loaded['scripts/displayer/font-system']=metrics
Async=require("scripts/utils/async")
local waits={}
function Async.sleep(seconds)
    assert(seconds==0.3)
    return Async.create_promise(function(resolve) waits[#waits+1]=resolve end)
end
local function advance()
    local batch=waits; waits={}
    for _,resolve in ipairs(batch) do resolve() end
    emit("tick",{delta_time=0.05})
end
local Interface=require("scripts/player-interface/main")
local Menu=require("scripts/net-games/menuAPI/main")
local pid="viewer"
emit("player_join",{player_id=pid})
local function empty()
    assert(next(panels)==nil,"orphan backdrop")
    assert(next(sprites)==nil,"orphan sprite")
    assert(next(glyphs)==nil,"orphan glyph")
    assert(not Menu.is_open(pid),"stale menu")
end
local function free()
    assert(not Interface.get_active(pid),"retained control session")
    local c=Interface.get_debug_state(pid).capture
    assert(c.input_lock.count==0 and c.engine_hud.count==0,"leaked input/HUD lease")
    assert(lock_count==unlock_count and hud_count%2==0)
end
local owns=true
local l={owns=function(id,lobby,activity,_,phase)
    return owns and id==pid and lobby=="lobby" and activity=="tournament" and phase=="active"
end}
local tournament={id=7,config={lobby_id="lobby"},participants={{id=pid,type="player"}}}
package.loaded["scripts/activityAPI/lobby"]=l
package.loaded["scripts/net-game-tourney/tournament-state"]={get_tournament=function(id) assert(id==7);return tournament end}
for _,name in ipairs({"tournament-core","tournament-constants","host-settings","match-rules","battle-rewards"}) do
    package.loaded["scripts/net-game-tourney/"..name]={}
end
local epoch,music,shown,board,black=0,0,0,false,false
local removed_overlays=0
function Net.play_sound_for_player() end
local fail_draw=false
local UI={}
function UI.invalidate_player_visual_jobs() epoch=epoch+1 end
function UI.get_visual_epoch() return epoch end
function UI.visual_job_is_valid(_,e) return connected and e==epoch end
function UI.acquire_tournament_music(area) music=music+1;return area end
function UI.release_tournament_music() assert(music==1);music=music-1 end
function UI.fade_to_black() black=true end
function UI.fade_from_black() black=false end
function UI.cleanup_ui_elements() board=false end
function UI.add_progress_bar_with_overlay() return "same-logical-id" end
function UI.remove_progress_bar_overlay(_,id) assert(id=="same-logical-id");removed_overlays=removed_overlays+1 end
function UI.show_board()
    empty(); assert(Interface.is_screen_exclusive(pid))
    shown=shown+1;board=true
    if fail_draw then error("injected render error") end
    return true
end
package.loaded["scripts/net-game-tourney/tournament-ui"]=UI
local overlay=true
package.loaded["scripts/net-games/dialogue/dialogue"]={force_close=function(id,reason)
    assert(id==pid and reason=="tournament_board")
    overlay=false
end}
local Flow=require("scripts/net-game-tourney/tournament-flow")
local close_reason,close_count,attempted_reopen
local parent=assert(Menu.open(pid,{type="option_menu",rows={"Parent"},hide_on_suspend=false,
    on_close=function(reason)
        close_reason=reason;close_count=(close_count or 0)+1
        attempted_reopen=Menu.open(pid,{rows={"Must not reopen"}})
    end}))
local removed,redrawn=0,0
parent.view:own({close=function() removed=removed+1 end})
local stale_draw=parent.view:guard(function() redrawn=redrawn+1 end)
local child=Menu.select(pid,{type="option_menu",rows={"Child"},hide_on_suspend=false})
assert(Menu.get_state(pid)~=parent and next(panels))
local before_unlock=unlock_count
local first=Flow.show_board_to_all(7)
assert(first.state=="pending" and black and not overlay)
empty();assert(close_reason=="tournament_board" and close_count==1 and not attempted_reopen)
assert(child.state=="fulfilled" and child.value[1]==nil)
assert(unlock_count==before_unlock,"input unlocked between old and new UI")
assert(not Menu.open(pid,{rows={"Blocked"}}))
assert(not Interface.get_active(pid):child({owner="blocked",profile="menu"}))
advance(); assert(board and shown==1 and not black)
advance(); assert(first.state=="fulfilled")
assert(removed==1 and not stale_draw() and redrawn==0,"takeover leaked a visual job")
Flow.show_board_to_all(7); assert(shown==1,"duplicate open redrew board")
local finish=Flow.close_board_for_player(pid,false)
assert(finish==Flow.close_board_for_player(pid,false),"duplicate close created another fade")
advance();assert(finish.state=="fulfilled" and not board and not black and music==0)
empty();free()
local again=assert(Menu.open(pid,{rows={"Usable again"}}));Menu.close(pid);empty();free()
print("PASS: nested menus close through their own handlers, nil selection, no callback reopen, no temporary unlock, duplicate open/close, exclusive focus and restoration")

-- A retained MenuAPI input lock is also released, and a close racing the
-- opening fade cannot resurrect the board.
assert(Menu.open(pid,{rows={"Retained"}}));Menu.close(pid,{keep_locked=true})
assert(Interface.get_debug_state(pid).capture.input_lock.count==1)
local cancelled=Flow.show_board_to_all(7)
local cancelled_close=Flow.close_board_for_player(pid,false)
advance();assert(cancelled.state=="fulfilled" and cancelled_close.state=="fulfilled")
assert(shown==1 and not board and not black and music==0);free()
-- Transfer while opening cancels the stale fade. Reopen before the old
-- close job resumes, then verify the newer presentation survives.
Flow.show_board_to_all(7);local stale_close=Flow.close_board_for_player(pid,false)
Flow.interrupt_board_for_player(pid,"area_changed")
assert(not black and music==0);free()
local latest=Flow.show_board_to_all(7)
advance();advance()
assert(stale_close.state=="fulfilled" and latest.state=="fulfilled" and board and music==1 and shown==2)
local old_overlay=Flow.spawn_progress_bar_for_match(7,1,1).value[1]
Flow.close_board_for_player(pid,false);advance();free()
Flow.show_board_to_all(7);advance();advance()
local new_overlay=Flow.spawn_progress_bar_for_match(7,1,1).value[1]
Flow.remove_progress_bar_overlays(old_overlay)
assert(removed_overlays==0,"stale overlay erased current board")
local latest_overlay=Flow.spawn_progress_bar_for_match(7,1,1).value[1]
Flow.remove_progress_bar_overlays(new_overlay)
assert(removed_overlays==0,"old timer erased replacement on same board")
Flow.remove_progress_bar_overlays(latest_overlay)
Flow.remove_progress_bar_overlays(latest_overlay)
assert(removed_overlays==1,"same overlay removed twice")
owns=false;Flow.cleanup_stale_presentations();assert(not board and music==0);free();owns=true
print("PASS: retained lock cleanup, cancelled opening, stale fade/overlay, transfer/reopen isolation, viewer ownership loss")

-- Native widgets and actual activity/cinematic roots are not forcibly closed.
in_widget=true
local menu=assert(Menu.open(pid,{rows={"Leave me alone"}}))
local skipped=Flow.show_board_to_all(7)
assert(skipped.state=="fulfilled" and Menu.get_state(pid)==menu and not board)
in_widget=false;Menu.close(pid);free()
local game=assert(Interface.begin(pid,{owner="other-game",profile="minigame"}))
Flow.show_board_to_all(7);assert(game:is_alive() and not board and not black)
game:close();free()
local native=assert(Interface.begin(pid,{owner="native",profile="menu"}));native:yield_to_native_ui()
Flow.show_board_to_all(7);assert(native:is_alive() and not board)
native:close();free()
battling=true;Flow.show_board_to_all(7);battling=false;free()
print("PASS: native prompt, active battle and unrelated minigame are not interrupted")

fail_draw=true;Flow.show_board_to_all(7);advance()
assert(not board and not black and music==0);free();fail_draw=false
Flow.show_board_to_all(7);advance();advance();assert(board)
Flow.interrupt_board_for_player(pid,"disconnect")
connected=false;emit("player_disconnect",{player_id=pid})
assert(not board and music==0)
connected=true;emit("player_join",{player_id=pid});free()
print("PASS: draw error and disconnect cleanup, fresh reconnect")
