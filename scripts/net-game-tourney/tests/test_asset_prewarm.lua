-- Run from server root with Lua. --assets checks the installed target PNGs
-- and real animation files/states in addition to mocked engine delivery.
local real_assets=arg and arg[1]=="--assets"
local C=require("scripts/net-game-tourney/tournament-constants")
local real_boom=real_assets and require("scripts/boom/main")
local target_paths, target_texture, state_files, resolved={}, {}, {}, {}
local expected={}
local function exists(path)
    local f=io.open(path:gsub("^/server/",""),"rb")
    if f then f:close(); return true end
    return false
end
local function add(id,texture,anim,states)
    local actual=anim
    local alt=anim:gsub("%.anim$", ".animation")
    if real_assets then
        assert(exists(texture),"Missing texture "..texture)
        if not exists(anim) then
            assert(exists(alt),"Missing animation "..anim.." or "..alt)
            actual=alt
        end
        local f=assert(io.open(texture:gsub("^/server/",""),"rb"))
        local header=f:read(24); f:close()
        assert(header:sub(1,8)=="\137PNG\r\n\26\n","Invalid PNG "..texture)
        local function u32(i)
            local a,b,c,d=header:byte(i,i+3); return ((a*256+b)*256+c)*256+d
        end
        local w,h=u32(17),u32(21)
        local data=assert(real_boom.load(actual:gsub("^/server/","")))
        states=data.states
        for state,definition in pairs(states) do
            for _,frame in ipairs(definition.framelist or {}) do
                assert(frame.x>=0 and frame.y>=0 and frame.x+frame.w<=w and frame.y+frame.h<=h,
                    "Frame outside texture: "..texture.." / "..state)
            end
        end
    else
        -- Some shipped assets can have either actual extension. Exercise a
        -- registry-confirmed alternate, not a blanket path replacement.
        if anim==C.title_banner_anim_path or anim==C.progress_bar_path.middle_tier.anim then actual=alt end
    end
    expected[#expected+1]={id=id,texture=texture,anim=actual,states=states}
    target_paths[texture]=true
    target_paths[anim]=true
    target_paths[alt]=true
    target_texture[texture]=true
    resolved[texture]=actual
    state_files[actual]=states
end
local function mockstates(n,overlay)
    local s={["L"..n.."_MOVE"]={},["r"..n.."_move"]={}}
    if not overlay then s["L"..n.."_ELIM"]={};s["R"..n.."_ELIM"]={} end
    return s
end
for key,texture in pairs(C.title_banner_paths) do add("__tourney_pre_title_"..key,texture,C.title_banner_anim_path,{Title={}}) end
for key,bg in pairs(C.bracket_background_path) do add("__tourney_pre_bg_"..key,bg.gradient_texture,bg.anim,{BG={}}) end
for key,grid in pairs(C.grid_paths) do add("__tourney_pre_grid_"..key,grid.texture,grid.anim,{[grid.state]={}}) end
for key,texture in pairs(C.japanese_title_paths) do add("__tourney_pre_title_"..key,texture,C.title_banner_anim_path,{Title={}}) end
add("__tourney_pre_custom",C.custom_banner.texture,C.custom_banner.anim,{CENTER={}})
add("__tourney_pre_decal",C.custom_banner.decal_texture,C.custom_banner.decal_anim,{BAR={}})
add("__tourney_pre_static_frame",C.static_frame_texture,C.static_frame_anim,{ACTIVE={}})
for i,key in ipairs({"bottom_tier","middle_tier","top_tier"}) do
    local base=C.progress_bar_path[key]
    add("__tourney_pre_path_"..key,base.texture,base.anim,mockstates(i,false))
    for theme,tiers in pairs(C.progress_bar_overlay) do
        local def=tiers[key]
        add("__tourney_pre_overlay_"..theme.."_"..key,def.texture,def.anim,mockstates(i,true))
    end
end
local actual_paths={}
for _,entry in ipairs(expected) do actual_paths[entry.texture]=true; actual_paths[entry.anim]=true end
local function count(t) local n=0; for _ in pairs(t) do n=n+1 end; return n end
assert(#expected==45)
local active,provided,sprites,updates,logs,errors={}, {}, {}, {}, {}, {}
local hidden_paths={}
Net={
    is_player=function(id) return active[id]==true end,
    has_asset=function(path)
        if hidden_paths[path] then return false end
        return not target_paths[path] or actual_paths[path]==true
    end,
    provide_asset_for_player=function(id,path)
        assert(active[id]); assert(Net.has_asset(path),"Provision of missing asset "..path)
        provided[id]=provided[id] or {}
        provided[id][path]=(provided[id][path] or 0)+1
    end
}
local jobs={}
Async={
    promisify=function(co)
        local ok,err=coroutine.resume(co); assert(ok,err)
        if coroutine.status(co)~="dead" then jobs[#jobs+1]=co end
        return {}
    end,
    await=function() coroutine.yield() end,
    sleep=function(seconds) assert(seconds==1.0); return {} end,
}
local function finish_jobs()
    local current=jobs; jobs={}
    for _,co in ipairs(current) do local ok,err=coroutine.resume(co); assert(ok,err) end
end
local logger={info_data=function(_,msg,data) logs[#logs+1]={msg=msg,data=data} end,
    error_data=function(_,msg,data) errors[#errors+1]={msg=msg,data=data} end}
package.loaded["scripts/logger/logger"]={register_subsystem=function()return logger end}
local slices,texts={},{}
package.loaded["scripts/displayer/displayer"]={
    Builder={sliceStyle9=function(texture,anim)return {texture=texture,anim=anim} end,
        sliceStyle3=function(texture,anim,states) return {texture=texture,anim=anim,states=states} end},
    SlicedSprite={draw9=function(pid,id,x,y,w,h,style,opts) slices[id]={x=x,y=y,w=w,h=h,style=style,opts=opts};return true end,
        draw3=function(pid,id,x,y,w,h,style,opts) slices[id]={x=x,y=y,w=w,h=h,style=style,opts=opts};return true end,
        erase=function(pid,id) slices[id]=nil end},
    Text={draw=function(pid,id,t,x,y,o) texts[id]={title=t,style=o} end,removeStatic=function(pid,id) texts[id]=nil end}}
package.loaded["scripts/displayer/text-layout"]={measureLine=function(t,o) return #t*6*o.scale/2 end}
package.loaded["scripts/boom/main"]={load=function(path)
    local exact="/server/"..path
    if state_files[exact] then return {states=state_files[exact]} end
    return {states={UI={framelist={{h=10}}},ACTIVE={framelist={{h=10}}}}}
end}
package.loaded["scripts/net-games/main"]={
    add_ui_element=function(id,player,texture,anim,state,x,y,z)
        if target_texture[texture] then
            assert(anim==resolved[texture],"Wrong or omitted animation for "..texture)
            assert(state_files[anim][state],"State spelling mismatch: "..anim.." / "..state)
            assert(provided[player][texture] and provided[player][anim],"Target was drawn without both assets")
        end
        sprites[player]=sprites[player] or {}
        sprites[player][id]={texture=texture,anim=anim,state=state,x=x,y=y,z=z}
    end,
    update_ui_element=function(id,player,props)
        local sprite=assert(sprites[player][id])
        if target_texture[sprite.texture] and props.animation_state then
            assert(state_files[sprite.anim][props.animation_state],"Invalid elimination state")
        end
        updates[#updates+1]={id=id,props=props}
    end,
    remove_ui_element=function(id,player) if sprites[player] then sprites[player][id]=nil end end,
}
local UI=require("scripts/net-game-tourney/tournament-ui")
active.A=true
UI.prewarm_player("A")
for path in pairs(actual_paths) do assert(provided.A[path]>=1,"Not provided on join: "..path) end
assert(logs[#logs].data.provided_pairs==#expected and logs[#logs].data.provided_paths==count(actual_paths))
assert(not sprites.A,"Target sprites were not allowed to settle")
finish_jobs()
assert(logs[#logs].data.warmed_pairs==#expected)
for _,entry in ipairs(expected) do
    local sprite=assert(sprites.A[entry.id],"Missing prewarm "..entry.id)
    assert(sprite.texture==entry.texture and sprite.anim==entry.anim and sprite.x<0 and sprite.y<0)
end
print("PASS: all 45 selectable style pairs provided and prewarmed")

-- Exercise actual live drawing for all banners, opposite-side victories in
-- all tiers, overlays and elimination states. No raw texture fallback.
local a,b={id="a"},{id="b"}
local t={id="test",config={},participants={},ui_state={positions={}},
    matches={round1={},round2={},round3={}}}
for key,texture in pairs(C.title_banner_paths) do
    t.config.title_banner_key=key
    assert(UI.show_board("A",t))
    assert(sprites.A[UI.visual_id(t.id,"TITLE_BANNER")].texture==texture)
end
-- Every background independently combined with every grid; no grid means no sprite.
for bg in pairs(C.bracket_background_path) do
    t.config.theme=bg
    for grid,def in pairs(C.grid_paths) do
        t.config.grid_key=grid; assert(UI.show_board("A",t))
        assert(sprites.A[UI.visual_id(t.id,"BOARD_BG")].texture==C.bracket_background_path[bg].gradient_texture)
        assert(sprites.A[UI.visual_id(t.id,"BOARD_GRID")].texture==def.texture)
    end
end
t.config.grid_key="none"; assert(UI.show_board("A",t)); assert(not sprites.A[UI.visual_id(t.id,"BOARD_GRID")])
t.config.title_banner_key="custom"; t.config.title="A Custom Tournament"; t.config.banner_color="#42AAFF"
assert(UI.show_board("A",t)); local box=assert(slices[UI.visual_id(t.id,"CUSTOM_BANNER")]); assert(box.w==480 and box.h==48 and box.opts.b==255)
assert(texts[UI.visual_id(t.id,"TITLE_BANNER_TEXT")].title==t.config.title)
assert(slices[UI.visual_id(t.id,"CUSTOM_DECAL_L")] and slices[UI.visual_id(t.id,"CUSTOM_DECAL_R")])
for key,texture in pairs(C.japanese_title_paths) do
    t.config.title_banner_key=key; assert(UI.show_board("A",t))
    assert(sprites.A[UI.visual_id(t.id,"BANNER_WORDMARK")].texture==texture)
    assert(not texts[UI.visual_id(t.id,"TITLE_BANNER_TEXT")])
end
t.config.title_banner_key="free-tourney"; assert(UI.show_board("A",t)); assert(not next(slices))
for _,style in ipairs({"blue_moon","plain"}) do
t.config.overlay_style=style
for i,key in ipairs({"bottom_tier","middle_tier","top_tier"}) do
    for side=1,2 do
        t.matches["round"..i][1]={completed=true,winner=side==1 and a or b,player1=a,player2=b}
        local overlay=assert(UI.add_progress_bar_with_overlay("A",t,i,1))
        assert(sprites.A[overlay].texture==C.progress_bar_overlay[style][key].texture)
        local base=sprites.A[UI.visual_id(t.id,"TIER"..i.."_"..side)]
        assert(base.texture==C.progress_bar_path[key].texture)
        UI.eliminate_participant_bars("A",t,(side==1 and a or b).id)
        assert(updates[#updates].props.animation_state:lower():match("_elim$"))
    end
end
end
print("PASS: independent backgrounds/grids, custom & JP title variants and cleanup, left/right progress animation, overlays and elimination resolve authored states")

-- Missing animation must not hide the failure or stop the other assets.
active.B=true
local blocked=resolved[C.progress_bar_path.top_tier.texture]
hidden_paths[blocked]=true
UI.prewarm_player("B"); finish_jobs()
assert(logs[#logs].data.warmed_pairs==#expected-1)
assert(provided.B[C.progress_bar_path.top_tier.texture])
assert(not sprites.B.__tourney_pre_path_top_tier)
-- Check another known title key, since keys preserve hyphens.
assert(sprites.B["__tourney_pre_title_free-tourney"])
assert(#errors>=2)
hidden_paths[blocked]=nil
UI.prewarm_player("B"); finish_jobs()
assert(logs[#logs].data.warmed_pairs==#expected)
active.D=true
UI.prewarm_player("D"); UI.cancel_player_prewarm("D"); active.D=nil; finish_jobs()
assert(not sprites.D)
print("PASS: missing resources diagnosed, unaffected pairs continue, cancelled join jobs cannot draw")
if real_assets then print("PASS: installed target PNGs and actual animation files/states checked") end
