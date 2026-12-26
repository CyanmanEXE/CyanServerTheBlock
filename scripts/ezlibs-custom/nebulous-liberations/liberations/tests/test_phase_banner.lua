-- Run from the server root. Use real font metadata with a mock sprite sink.
local root="scripts/ezlibs-custom/nebulous-liberations/liberations/"
local locks,glyphs={},{}
local sounds,shakes={},{}
local function shake(pid,strength,duration)
    if glyphs[pid] and strength==1 and duration==0.12 then
        shakes[pid]=(shakes[pid] or 0)+1
    end
end
package.loaded["scripts/player-interface/main"]={
    get_camera_controller=function(pid)
        if pid=="boss" then return nil end
        return {shakePlayerCamera=function(_,s,d) shake(pid,s,d) end}
    end,
    acquire_capture=function(id,key) assert(not locks[id]);locks[id]=key;return true end,
    release_capture=function(id,key) assert(locks[id]==key);locks[id]=nil end,
}
package.loaded["scripts/diagnostics/printer"]={}
package.loaded["scripts/displayer/logging"]={get=function() return {} end}
Net={on=function() end,is_player=function() return true end,get_player_area=function() return "stage" end}
Net.shake_player_camera=shake
local sound="/server/assets/ezlibs-custom/nebulous-liberations/sound effects/liberation-phase-change.ogg"
Net.play_sound_for_player=function(pid,path)
    if glyphs[pid] and path==sound then sounds[pid]=(sounds[pid] or 0)+1 end
end
local preloaded=false
for _,path in ipairs(require(root.."constants").PreloadAssets) do
    if path==sound then preloaded=true end
end
assert(preloaded)
local font=require("scripts/displayer/font-system")
function font:drawGlyph(id,name,ch,x,y,opt)
    assert(name=="BATTLE" and self:getGlyphState(name,ch)=="BATTLE_"..ch:upper())
    assert(opt.scale==3 and locks[id])
    local w,h=self:getGlyphDimensions(name,ch)
    assert(y+h*opt.scale/4==80)
    local row=glyphs[id] or {}
    glyphs[id]=row
    row[opt.instance_id]={x=x,w=w*opt.scale/2}
    return opt.instance_id
end
function font:eraseGlyph(id,key)
    glyphs[id][key]=nil
    if not next(glyphs[id]) then glyphs[id]=nil end
end
local B=require(root.."phase_banner")
assert(B.liberation=="Liberator Phase" and B.darkloid=="Darkloid Phase")
local m={players={{id="p1"},{id="p2"}},area_id="stage"}
function m:get_players()
    if self.boss then return {self.players[1],self.players[2],self.boss} end
    return self.players
end
local calls=0
Async={sleep=function(t) assert(t==1.25);calls=calls+1;return t end,
    await=function()
        for _,p in ipairs(m:get_players()) do
            local expected=p.id=="boss" and calls-1 or calls
            assert(sounds[p.id]==expected and shakes[p.id]==expected)
            local left,right=240,0
            for _,g in pairs(glyphs[p.id]) do
                left=math.min(left,g.x);right=math.max(right,g.x+g.w)
            end
            assert(left+right==240 and left>0)
        end
        if calls==2 then B.detach(m,"p2");assert(not locks.p2 and not glyphs.p2) end
        if calls==4 then B.clear(m) end
    end}
assert(B.wait(m,B.liberation))
m.boss={id="boss"}
assert(B.wait(m,B.darkloid))
assert(B.wait(m,B.liberation))
assert(not B.wait(m,B.darkloid))
m.versus_result="aborted"
assert(not B.wait(m,B.liberation))
assert(calls==4 and not next(locks) and not next(glyphs) and not m.phase_banner)
assert(sounds.p1==4 and sounds.p2==4 and sounds.boss==3 and shakes.boss==3)
print("PASS: both phase banners, BATTLE metrics, shared timing, boss, disconnect, cancellation")
