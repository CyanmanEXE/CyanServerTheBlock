-- Run from the server root. Use real font metadata with a mock sprite sink.
local root="scripts/ezlibs-custom/nebulous-liberations/liberations/"
local locks,glyphs={},{}
local sounds={}
package.loaded["scripts/player-interface/main"]={
    acquire_capture=function(id,key) assert(not locks[id]);locks[id]=key;return true end,
    release_capture=function(id,key) assert(locks[id]==key);locks[id]=nil end,
}
package.loaded["scripts/diagnostics/printer"]={}
package.loaded["scripts/displayer/logging"]={get=function() return {} end}
Net={on=function() end,is_player=function() return true end,get_player_area=function() return "stage" end}
local C=require(root.."constants")
local B=require(root.."phase_banner")
local font=require("scripts/displayer/font-system")
local strips={}
local elapsed,phrase,left,right
function Net.player_alloc_sprite(pid,id,opt)
    assert(opt.texture_path==C.PhaseStrip and not strips[pid])
    strips[pid]=id
end
function Net.player_draw_sprite(pid,id,opt)
    assert(strips[pid]==id and opt.sx==120 and opt.y+opt.sy*2==144 and opt.z<250)
end
function Net.player_erase_sprite(pid,id) assert(strips[pid]==id) end
function Net.player_dealloc_sprite(pid,id) assert(strips[pid]==id);strips[pid]=nil end
function Net.play_sound_for_player(pid,path)
    assert(math.abs(elapsed-.3)<.001 and path==C.PhaseSound and glyphs[pid])
    sounds[pid]=(sounds[pid] or 0)+1
end
function font:drawGlyph(pid,name,ch,x,y,opt)
    assert(name=="BATTLE_NO_BG" and self:isBattleFont(name) and self:getGlyphState(name,ch)=="BATTLE_"..ch:upper())
    assert(locks[pid] and strips[pid] and x>200)
    local w,h=self:getGlyphDimensions(name,ch)
    assert(w==8 and h==16 and y+h*opt.scale/4==72)
    assert(not opt.r and not opt.g and not opt.b)
    glyphs[pid]=glyphs[pid] or {}
    glyphs[pid][opt.instance_id]={x=x,w=w*opt.scale/2}
    if pid=="p1" then phrase=phrase..ch end
    return opt.instance_id
end
function font:updateGlyph(pid,id,props)
    local g=glyphs[pid][id]
    assert(props.x<g.x)
    g.x=props.x
end
function font:eraseGlyph(pid,id)
    glyphs[pid][id]=nil
    if not next(glyphs[pid]) then glyphs[pid]=nil end
end
local m={players={{id="p1"},{id="p2"}},area_id="stage",phase=1}
function m:get_players() return {self.players[1],self.players[2],{id="boss"}} end
local cancel=false
Async={sleep=function(t)return t end,await=function(t)
    elapsed=elapsed+t
    if t>.9 then
        left,right=240,0
        for _,g in pairs(glyphs.p1) do
            left=math.min(left,g.x);right=math.max(right,g.x+g.w)
        end
        assert(math.abs(left+right-240)<2 and left>0)
        B.detach(m,"p2")
        assert(not locks.p2 and not strips.p2)
        if cancel then B.clear(m) end
    end
end}
local function check(label,number,expected)
    elapsed,phrase=0,""
    assert(B.wait(m,label,number)==not cancel)
    assert(phrase==expected,phrase)
    assert(cancel or math.abs(elapsed-B.seconds)<.001)
    assert(not next(locks) and not next(strips) and not next(glyphs) and not m.phase_banner)
end
check(B.liberation,nil,"PlayerPhase01")
check(B.darkloid,nil,"DarkloidPhase")
check(B.liberation,2,"PlayerPhase02")
check(B.liberation,10,"PlayerPhase10")
cancel=true
check(B.darkloid,nil,"DarkloidPhase")
assert(sounds.p1==5 and sounds.p2==5 and sounds.boss==5)
local anchor=require(root.."menu_anchor")
for _,dir in ipairs({"Right","Up Right","Down Right","Left","Up Left","Down Left","Up","Down"}) do
    Net.get_player_direction=function() return dir end
    assert(anchor("p1")==((dir:find("Right")) and "bottom_left" or "bottom_right"))
end
Net.get_bot_direction=function() return "Up Right" end
assert(anchor("boss",{id=42})=="bottom_left")
assert(anchor("boss",{player_id="boss",direction="Up Left"})=="bottom_right")
print("PASS: phase timing, text, centering, cleanup, player and piece anchors")
