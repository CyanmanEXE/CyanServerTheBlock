-- Run from server root:
--   lua scripts/displayer/tests/test_font_join.lua
--   lua scripts/displayer/tests/test_font_join.lua --assets
-- --assets checks the real PNG files and parses actual font animations.
-- Default mode uses fixture glyph metrics, not substitute production art.
package.path = "./?.lua;./?/init.lua;" .. package.path
local real_assets = arg and arg[1] == "--assets"

local root = "/server/assets/net-games/fonts/"
local families = {"thick","thin","small","wide","tiny","battle","gradient",
    "gradient_gold","gradient_orange","gradient_green","gradient_tall"}
local manifest, expected_paths = {}, {}
local function register(font, texture, animation, prefix)
    manifest[font] = {texture=root .. texture, animation=root .. animation, prefix=prefix}
    expected_paths[root .. texture] = true
    expected_paths[root .. animation] = true
end
for _, family in ipairs(families) do
    for _, suffix in ipairs({"","_black"}) do
        local stem = "fonts_" .. family .. suffix
        register((family..suffix):upper(),stem..".png",stem..".animation",family:upper())
    end
end
register("BATTLE_NO_BG","fonts_battle_no_bg.png","fonts_battle_no_bg.animation","BATTLE")
register("SHIMMER","fonts_shimmer.png","fonts_shimmer.animation","SHIMMER")
register("SHIMMER_BLACK","fonts_black_shimmer.png","fonts_shimmer.animation","SHIMMER")

local function count(t)
    local n=0; for _ in pairs(t or {}) do n=n+1 end; return n
end
assert(count(manifest)==25 and count(expected_paths)==49)
local function local_path(p) return p:gsub("^/server/","") end
if real_assets then
    for path in pairs(expected_paths) do
        local f=assert(io.open(local_path(path),"rb"),"Missing font file: "..local_path(path))
        local first=f:read(8); f:close()
        assert(first and #first>0,"Empty font file: "..local_path(path))
        if path:match("%.png$") then assert(first=="\137PNG\r\n\26\n","Invalid PNG: "..path) end
    end
else
    local animations={}
    for _,item in pairs(manifest) do
        local prefix=item.prefix
        local states={}
        for _,char in ipairs({"A","B","0","?","LOWER_A"}) do
            states[prefix.."_"..char]={framelist={{w=6,h=10}}}
        end
        animations[local_path(item.animation)]={states=states}
    end
    package.loaded["scripts/boom/main"]={load=function(path)
        return assert(animations[path],"Unexpected animation requested: "..tostring(path))
    end}
end

local listeners, active, provided, allocated, drawn = {}, {}, {}, {}, {}
local requested_time, draw_props = {}, {}
local time=0
local errors, info = {}, {}
local fail_provide, fail_alloc, fail_cleanup = {}, {}, false
Net={}
function Net:on(name,fn)
    listeners[name]=listeners[name] or {}; table.insert(listeners[name],fn)
end
function Net.is_player(id) return active[id]==true end
function Net.has_asset(path)
    assert(expected_paths[path],"Unexpected asset lookup: "..path)
    return fail_provide[path]~="missing"
end
function Net.provide_asset_for_player(id,path)
    assert(active[id],"Font provision before join or after disconnect")
    assert(expected_paths[path],"Unexpected font asset (combined atlas?): "..path)
    if fail_provide[path]=="error" then error("asset temporarily unavailable") end
    if fail_provide[path]=="false" then return false end
    provided[id]=provided[id] or {}
    requested_time[id]=requested_time[id] or {}
    local attempts=provided[id][path] or 0
    assert(attempts<2,"More than two font requests: "..path)
    if attempts==0 then requested_time[id][path]=time
    else assert(time-requested_time[id][path]>=0.9999,"Confirmation before settle: "..path) end
    provided[id][path]=attempts+1
end
function Net.player_alloc_sprite(id,sprite,opts)
    assert(active[id],"Premature font sprite allocation")
    assert(provided[id][opts.texture_path]==2 and provided[id][opts.anim_path]==2,"Allocated before both assets confirmed")
    assert(time-requested_time[id][opts.texture_path]>=0.9999 and time-requested_time[id][opts.anim_path]>=0.9999,"Allocated before settle")
    assert(count(provided[id])==49 or next(fail_provide)~=nil,"All paths must be requested first")
    local font=assert(sprite:match("^font_(.+)_"..id.."$"))
    local item=assert(manifest[font],font)
    assert(opts.texture_path==item.texture and opts.anim_path==item.animation)
    assert(opts.anim_state==item.prefix.."_A" or opts.anim_state==item.prefix.."_0")
    if fail_alloc[font] then return false end
    allocated[id]=allocated[id] or {}
    assert(not allocated[id][sprite],"Duplicate sprite allocation: "..sprite)
    allocated[id][sprite]=opts
end
function Net.player_draw_sprite(id,sprite,opts)
    assert(active[id] and allocated[id][sprite],"Draw before font allocation")
    drawn[id]=drawn[id] or {}; drawn[id][opts.id]=sprite
    draw_props[id]=draw_props[id] or {}; draw_props[id][opts.id]=opts
    if opts.id:match("^__font_prewarm_") then assert(opts.x<0 and opts.y<0,"Prewarm sprite is visible") end
end
function Net.player_erase_sprite(id,instance)
    if fail_cleanup then error("client has already disconnected") end
    if drawn[id] then drawn[id][instance]=nil end
    if draw_props[id] then draw_props[id][instance]=nil end
end
function Net.player_dealloc_sprite(id,sprite)
    if fail_cleanup then error("client has already disconnected") end
    if allocated[id] then allocated[id][sprite]=nil end
end
local log=setmetatable({
    info_data=function(_,msg,data) info[#info+1]={message=msg,data=data} end,
    error_data=function(_,msg,data) errors[#errors+1]={message=msg,data=data} end,
},{__index=function() return function()end end})
package.loaded["scripts/displayer/logging"]={get=function() return log end}
-- No asynchronous dependencies are needed at join.
Async={sleep=function()error("font join must not use Async.sleep")end}
local Font=require("scripts/displayer/font-system")
local function emit(name,id)
    for _,listener in ipairs(listeners[name] or {}) do listener({player_id=id}) end
end
local function tick(dt)
    time=time+dt
    for _,listener in ipairs(listeners.tick or {}) do listener({delta_time=dt}) end
end
local function join(id)
    emit("player_request",id)
    assert(not provided[id] and not allocated[id],"Request phase must not cache font readiness")
    active[id]=true
    emit("player_join",id)
end
local function assert_complete(id)
    assert(count(provided[id])==49 and count(allocated[id])==25)
    assert(count(Font.player_assets[id])==25)
    for path in pairs(expected_paths) do assert(provided[id][path],"Missing provision: "..path) end
end
join("A")
assert(count(provided.A)==49 and not allocated.A,"Join must provide all assets but not allocate yet")
for _,n in pairs(provided.A) do assert(n==1) end
assert(info[1].message=="Player font assets requested; waiting for prewarm")
-- No menu can bypass the initial wait, including an immediate Prog dialog.
local complete=Font:allocateAllFontsForPlayer("A")
assert(not complete and not allocated.A)
local name=assert(Font:drawGlyph("A","TINY_BLACK","A",1,1))
local text=assert(Font:drawGlyph("A","THIN_BLACK","B",1,2))
local closed=assert(Font:drawGlyph("A","THICK_BLACK","A",1,3))
Font:eraseGlyph("A",closed)
Font:updateGlyph("A",text,{char="A",x=17,r=40})
local Text=require("scripts/displayer/text-display")
Text:createTextBox("A","prog_body","AB",10,120,180,32,{font="THIN_BLACK"})
Text:advanceTextBox("A","prog_body")
Text:drawStatic("A","prog_name","AB",10,110,{font="TINY_BLACK"})
Text:drawStatic("A","cancelled","AB",10,110,{font="TINY_BLACK"})
Text:removeStatic("A","cancelled")
tick(0.50)
assert(not allocated.A and not drawn.A,"Sprite allocation before warmup deadline")
assert(not Font:allocateAllFontsForPlayer("A"))
tick(0.51)
assert_complete("A")
for _,n in pairs(provided.A) do assert(n==2) end
assert(info[#info].message=="Player fonts warmed and allocated")
assert(info[#info].data.allocated_fonts==25 and info[#info].data.confirmed_paths==49)
assert(drawn.A[name]=="font_TINY_BLACK_A" and drawn.A[text]=="font_THIN_BLACK_A")
assert(draw_props.A[text].x==34 and draw_props.A[text].r==40 and draw_props.A[text].anim_state=="THIN_A")
assert(not drawn.A[closed] and not drawn.A.cancelled_char_1)
assert(drawn.A.prog_body_char_1=="font_THIN_BLACK_A" and drawn.A.prog_body_char_2=="font_THIN_BLACK_A")
assert(drawn.A.prog_name_char_1=="font_TINY_BLACK_A")
for family,item in pairs(manifest) do
    local state=allocated.A[Font.player_assets.A[family]].anim_state
    local char=state:sub(#item.prefix+2)
    assert(Font:drawGlyph("A",family,char,2,2))
    assert(drawn.A["__font_prewarm_"..family.."_A"])
end
tick(0.26)
for family in pairs(manifest) do assert(not drawn.A["__font_prewarm_"..family.."_A"]) end
assert_complete("A")
Text:closeTextBox("A","prog_body")
Text:removeStatic("A","prog_name")
-- Duplicate join/setup and MenuAPI warm-up cannot erase existing glyphs.
emit("player_join","A"); assert(Font:allocateAllFontsForPlayer("A"))
assert_complete("A"); assert(Font.player_instances.A[name] and drawn.A[text])
join("B"); assert(count(provided.B)==49 and not allocated.B)
tick(1.01); assert_complete("B")
assert(Font.player_assets.A~=Font.player_assets.B)
print("PASS: all 25 fonts and 49 unique paths, two-stage provision, queued Prog textbox and nameplate, early close and update, hidden prewarm cleanup")

-- Failure is isolated to the affected font; newly requested resources must
-- also settle before subsequent allocation.
local thin_texture=manifest.THIN_BLACK.texture
local thick_animation=manifest.THICK.animation
local wide_texture=manifest.WIDE.texture
fail_provide[thin_texture]="error"
fail_provide[thick_animation]="false"
fail_provide[wide_texture]="missing"
fail_alloc.SMALL=true
join("C")
assert(count(provided.C)==46 and not allocated.C)
local failed_glyph=assert(Font:drawGlyph("C","THIN_BLACK","A",0,0))
tick(1.01)
assert(count(allocated.C)==21)
assert(allocated.C.font_TINY_BLACK_C and allocated.C.font_SHIMMER_BLACK_C)
assert(Font.player_provided_paths.C[thin_texture]==nil and Font.player_provided_paths.C[thick_animation]==nil)
assert(Font.player_assets.C.SMALL==nil and Font.player_assets.C.WIDE==nil)
assert(Font.player_provided_paths.C[wide_texture]==nil)
assert(errors[#errors].message=="Player font prewarm incomplete")
fail_provide={}; fail_alloc={}
assert(not Font:allocateAllFontsForPlayer("C"))
assert(count(provided.C)==49 and not allocated.C.font_THIN_BLACK_C)
tick(0.50); assert(not allocated.C.font_THIN_BLACK_C)
tick(0.51); assert_complete("C")
assert(drawn.C[failed_glyph]=="font_THIN_BLACK_C")
print("PASS: partial failures, retries settle again, queued glyphs survive failure")

-- Disconnect during warmup cancels the scheduled work and clears glyphs.
join("E"); local pending=assert(Font:drawGlyph("E","THIN_BLACK","A",1,1))
active.E=nil; emit("player_disconnect","E")
assert(not Font.pending_warmups.E and not Font.player_instances.E)
tick(2)
assert(not allocated.E and not drawn.E)
provided.E=nil; requested_time.E=nil
join("E"); tick(1.01); assert_complete("E")
assert(not drawn.E[pending])
-- Even if native sprite teardown fails, the next connection must not reuse
-- old allocation or asset-provisioning state.
fail_cleanup=true
active.A=nil; emit("player_disconnect","A")
assert(not Font.player_assets.A and not Font.player_instances.A and not Font.player_provided_paths.A and not Font.player_confirmed_paths.A)
assert(not Font:allocateAllFontsForPlayer("A"),"Disconnected player was recreated")
provided.A=nil; allocated.A=nil; drawn.A=nil; requested_time.A=nil; draw_props.A=nil
fail_cleanup=false
join("A"); assert(not allocated.A)
tick(1.01); assert_complete("A")
assert_complete("B")
assert(Font:drawGlyph("A","THIN_BLACK","A",0,0))
print("PASS: disconnect during warmup, cold reconnect with reused ID, no stale font state")
active.D=true
assert(not Font:allocateAllFontsForPlayer("D") and not allocated.D)
tick(1.01); assert_complete("D")
print("PASS: late UI warm-up uses same manifest")
if real_assets then print("PASS: all expected real PNGs and animations present with usable initial glyph states") end
