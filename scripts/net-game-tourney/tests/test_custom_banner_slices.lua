-- Run from the server root with installed reorganized assets. Uses actual
-- SlicedSprite and Boom parsing; mocks native drawing so it runs without ONB.
local live,allocated={},{}
Net={
    is_player=function()return true end,
    on=function()end,
    provide_asset_for_player=function(_,p)
        local f=assert(io.open(p:gsub("^/server/",""),"rb"),p);f:close()
    end,
    player_alloc_sprite=function(_,id,o) allocated[id]=o end,
    player_draw_sprite=function(_,id,o) assert(allocated[id]);live[o.id]=o end,
    player_erase_sprite=function(_,id) live[id]=nil end,
    player_dealloc_sprite=function(_,id) allocated[id]=nil end,
}
local logger=setmetatable({},{__index=function()return function()end end})
package.loaded["scripts/displayer/logging"]={get=function()return logger end}
package.loaded["scripts/displayer/font-system"]={}
local S=require("scripts/displayer/sliced-sprite")
local C=require("scripts/net-game-tourney/tournament-constants").custom_banner
local function count(t)local n=0;for _ in pairs(t)do n=n+1 end;return n end
local parts={}
for name,state in pairs({top_left="CORNER_UL",top="EDGE_UC",top_right="CORNER_UR",left="EDGE_CL",
    center="CENTER",right="EDGE_RC",bottom_left="CORNER_LL",bottom="EDGE_LC",bottom_right="CORNER_LR"}) do
    parts[name]={anim_state=state}
end
local tint={scale=2,z=0,r=66,g=170,b=255,color_mode=2}
assert(S.draw9("test","banner",0,0,480,48,{texture_path=C.texture,anim_path=C.anim,parts=parts},tint))
assert(count(live)==9)
for _,o in pairs(live) do assert(o.x>=0 and o.y>=0 and o.sx>0 and o.sy>0 and o.r==66 and o.g==170 and o.b==255 and o.color_mode==2) end
local function strip(a,b,c)return {orientation="horizontal",texture_path=C.decal_texture,anim_path=C.decal_anim,parts={{anim_state=a},{anim_state=b},{anim_state=c}}} end
assert(S.draw3("test","left",0,14,120,20,strip("BAR","BAR","TIP_RIGHT"),tint))
assert(S.draw3("test","right",360,14,120,20,strip("TIP_LEFT","BAR","BAR"),tint))
assert(count(live)==15)
S.erase("test","banner");S.erase("test","left");S.erase("test","right");assert(not next(live))
print("PASS: real 9-slice and mirrored 3-slice decal geometry, RGB tint and cleanup")
