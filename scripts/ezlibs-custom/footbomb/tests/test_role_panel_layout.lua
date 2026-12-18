-- Runs real SlicedSprite and TextLayout with synthetic assets/Net.
-- From server root: lua scripts/ezlibs-custom/footbomb/tests/test_role_panel_layout.lua
local Config=require("scripts/ezlibs-custom/footbomb/constants")
local Role=require("scripts/ezlibs-custom/footbomb/role_panel_layout")
local drawn, glyphs = {}, {}
Net={on=function() end, provide_asset_for_player=function() end,
    player_alloc_sprite=function() end,
    player_draw_sprite=function(_,asset,opts) drawn[opts.id]=opts end,
    player_erase_sprite=function(_,id) drawn[id]=nil end,
    player_dealloc_sprite=function() end}
local logger=setmetatable({}, {__index=function() return function() end end})
package.loaded["scripts/displayer/logging"]={get=function() return logger end}
package.loaded["scripts/displayer/font-system"]={
    getGlyphState=function() return "A" end,
    getVirtualAdvance=function(_,_,char,scale) return (char=="i" and 2 or 5)*scale/2 end,
    drawGlyph=function(_,_,_,ch,x,y,o)
        local id=tostring(#glyphs+1); glyphs[#glyphs+1]={ch=ch,x=x*2,y=y*2}; return id
    end,
    eraseGlyph=function() end,
}
local sizes={KICKER={width=12,height=11},DEFENSE={width=15,height=14}}
local states={top_left="CORNER_UL",top="EDGE_UC",top_right="CORNER_UR",left="EDGE_CL",
    center="CENTER",right="EDGE_RC",bottom_left="CORNER_LL",bottom="EDGE_LC",bottom_right="CORNER_LR"}
package.loaded["scripts/boom/main"]={load=function(path)
    local data={states={}}
    local function add(name,w,h) data.states[name]={framelist={{w=w,h=h,originx=0,originy=0}}} end
    for _,name in pairs(states) do add(name,5,5) end
    for name,size in pairs(sizes) do add(name,size.width,size.height) end
    return data
end}
local S=require("scripts/displayer/sliced-sprite")
local T=require("scripts/displayer/text-layout")
local D={Builder={},SlicedPanel={}}
function D:getScreenDimensions() return 480,320 end
function D.Builder.spriteDef(texture,anim,state)
    return {texture_path=texture,anim_path=anim,anim_state=state,sx=1,sy=1,
        width=sizes[state].width,height=sizes[state].height}
end
function D.Builder.panelSpritesChild(sprites,o) o.kind="sprites";o.sprites=sprites;return o end
function D.Builder.panelTextChild(text,o) o.kind="text";o.text=text;return o end
function D.Builder.rowPanelOptions(o) o.layout="row";return o end
function D.SlicedPanel.createWithChildren(pid,id,x,y,style,o) return S.drawTextPanel(pid,id,x,y,nil,style,o) end
local function close(a,b) assert(math.abs(a-b)<=1,tostring(a).." != "..tostring(b)) end
local panel_bounds
for _, role in ipairs({"Kicker","Defender"}) do
    drawn={};glyphs={}
    local style={kind="9",texture_path=role..".png",anim_path="slices.animation",parts={}}
    for k,v in pairs(states) do style.parts[k]={anim_state=v} end
    local panel=assert(Role.build(D,T,"1","role",role,style,Config))
    local w,h=panel:getSize()
    local x=(480-w)/2
    if panel_bounds then assert(w==panel_bounds.w and h==panel_bounds.h)
    else panel_bounds={w=w,h=h} end
    local l,r=assert(drawn.role_sp_1_1),assert(drawn.role_sp_3_1)
    local icon=sizes[role=="Kicker" and "KICKER" or "DEFENSE"]
    local iconw=icon.width*Config.UI.ROLE_ICON_SCALE
    local iconh=icon.height*Config.UI.ROLE_ICON_SCALE
    assert(l.sx==2 and r.sx==2)
    close(l.x-x,Config.UI.ROLE_PANEL_PADDING.horizontal+Config.UI.ROLE_PANEL_CHILD_PADDING)
    close(x+w-(r.x+iconw),l.x-x)
    local label=T.measure(role,{font="THICK",scale=Config.UI.ROLE_TEXT_SCALE})
    local text_left=glyphs[1].x
    close(text_left+label.width,240)
    assert(text_left-(l.x+iconw)>=Config.UI.ROLE_ICON_GAP)
    assert(r.x-(text_left+2*label.width)>=Config.UI.ROLE_ICON_GAP)
    close(l.y+iconh/2,glyphs[1].y+label.height)
    panel:destroy()
end
print("PASS: actual mixed-child 9-slice geometry, equal backdrop dimensions, symmetric icon padding, centered label and vertical alignment")
