-- Measured profile detail panel. Uses the same panel/track renderer and
-- virtual coordinates as the main menu, but owns an independent viewport.
local Displayer=require('scripts/displayer/displayer')
local TextLayout=require('scripts/displayer/text-layout')
local UISafe=require('scripts/net-games/ui-safe')
local Dynamic=require('scripts/net-games/menuAPI/layouts/dynamic')
local boom=require('scripts/boom/main')
local PanelFit=require('scripts/net-games/menuAPI/layouts/slice_fit')
local M={}
local function positive(v,default) v=tonumber(v); return v and v>0 and v or default end
local function snap(v) return math.floor(v*2+0.5)/2 end
local function ceil(v) return math.ceil(v*2)/2 end
local function copy(t) local r={} for k,v in pairs(t or {}) do r[k]=v end return r end
local function clamp(v,a,b) return math.max(a,math.min(b,v)) end
local metrics_cache={}
local function mug_metrics(p)
    local path=p.mug_anim or p.mug_texture
    local key=tostring(path)..'|'..tostring(p.mug_state or 'UI')
    local m=metrics_cache[key]
    if not m then
        local w,h,ox,oy
        if p.mug_anim and p.mug_anim~='' then
            local file=p.mug_anim:gsub('^/server/','')
            local f=io.open(file,'rb')
            if f then
                f:close()
                local ok,a=pcall(boom.load,file)
                local state=ok and a and a.states and a.states[p.mug_state or 'UI']
                local frame=state and state.framelist and state.framelist[1]
                if frame then w,h,ox,oy=frame.w,frame.h,frame.originx,frame.originy end
            end
        elseif p.mug_texture then
            local f=io.open(p.mug_texture:gsub('^/server/',''),'rb')
            if f then
                local b=f:read(24); f:close()
                if b and #b==24 and b:sub(1,8)=='\137PNG\r\n\26\n' then
                    local function u32(i) local a,c,d,e=b:byte(i,i+3); return ((a*256+c)*256+d)*256+e end
                    w,h=u32(17),u32(21)
                end
            end
        end
        m={w=positive(w,32),h=positive(h,32),ox=tonumber(ox) or 0,oy=tonumber(oy) or 0}
        metrics_cache[key]=m
    end
    return positive(p.mug_width,m.w),positive(p.mug_height,m.h),tonumber(p.mug_origin_x) or m.ox,tonumber(p.mug_origin_y) or m.oy
end
-- Inline profile lists reuse the same mugshot measurements and backdrop
-- renderer as detail panels, but let the main dynamic layout place the rows.
function M.inline_mug(st)
    local p,L=st.profile or {},st.layout
    if not p.mug_texture then return nil end
    local nw,nh,ox,oy=mug_metrics(p)
    local sx=positive(p.mug_sx or p.mug_scale or L.mug_scale,1)
    local sy=positive(p.mug_sy or p.mug_scale or L.mug_scale,1)
    local bs=positive(p.mug_backdrop_scale or L.mug_backdrop_scale,2)
    return {w=nw*sx/2,h=nh*sy/2,sx=sx,sy=sy,ox=ox,oy=oy,
        back_scale=bs,padding=math.max(4*bs/2,tonumber(p.mug_padding) or 0)+1}
end
local function geometry(st)
    local L,p=st.layout,st.profile or {}
    local sw,sh=Displayer:getScreenDimensions(); sw,sh=sw/2,sh/2
    local margin=6
    -- Preserve the established right-hand column, separate from list geometry.
    local x=snap(clamp(tonumber(L.profile_x) or 144,margin,sw-margin-1))
    local border=math.max(1,math.floor(7*positive(p.slice_scale or L.profile_scale,2)/2+0.5))
    local scale=border*2/7
    local track_enabled=p.scrollbar==true or (p.scrollbar==nil and L.profile_scrollbar==true)
    local panel_fit=PanelFit.metrics(PanelFit.profile_layout(L,p),border,true)
    local header,body=panel_fit.header,panel_fit.body
    local pad,pad_y=body.pad_x,body.pad_y
    local tw,ts,overlap,extension=Dynamic.track_widths(scale,p.scroll_scale or L.profile_scroll_scale)
    -- Prefer the existing right-hand column, but borrow unused screen width
    -- from the list when needed to preserve a larger requested mugshot.
    if p.mug_texture and L.profile_auto_position~=false then
        local nw=mug_metrics(p)
        local sx=positive(p.mug_sx or p.mug_scale or L.mug_scale,1)
        local bs=positive(p.mug_backdrop_scale or L.mug_backdrop_scale,2)
        local bp=math.max(4*bs/2,tonumber(p.mug_padding) or 0)+1
        local reserve=#(p.lines or {})>0 and 16 or 0
        local wanted=2*pad+nw*sx/2+2*bp+reserve
        local configured=positive(p.max_width or L.profile_max_width,wanted+extension)
        wanted=math.min(wanted,configured-extension)
        x=snap(math.min(x,math.max(math.min(x,100),sw-margin-extension-wanted)))
    end
    local avail=sw-margin-x
    local maxw=math.min(avail,positive(p.max_width or L.profile_max_width,avail))-extension
    maxw=math.floor(maxw*2)/2
    assert(maxw>math.max(2*pad+1,2*header.pad_x+1,panel_fit.min_w),'profile column too narrow')
    local title=Dynamic.line(p.title or '')
    local tf=p.title_font or L.profile_title_font
    local tscale=positive(p.title_scale or L.profile_title_scale,1.8)
    while Dynamic.measure(title,tf,tscale)>maxw-2*header.pad_x do tscale=tscale*0.9 end
    local th=TextLayout.layout('A',{font=tf,scale=tscale}).total_height
    local hh=ceil(math.max(header.min_h,th+2*header.pad_y))
    local maxbh=math.min(sh-2*margin-hh,positive(p.max_body_height or L.profile_max_body_height,sh-2*margin-hh))
    maxbh=math.floor(maxbh*2)/2
    assert(maxbh>2*pad_y,'profile body has insufficient height')
    local font=p.font or L.profile_font
    local textscale=positive(p.text_scale or L.profile_text_scale,1.5)
    local lineh=TextLayout.layout('A',{font=font,scale=textscale}).total_height
    local textroom=maxbh-2*pad_y
    if lineh+1>textroom then textscale=textscale*(textroom-1)/lineh; lineh=TextLayout.layout('A',{font=font,scale=textscale}).total_height end
    local advance=math.min(textroom,ceil(math.max(positive(p.text_advance or L.profile_text_advance,10),lineh+1)))
    local mug, mw,mh,backw,backh,gap= nil,0,0,0,0,0
    if p.mug_texture then
        local nw,nh,ox,oy=mug_metrics(p)
        local sx=positive(p.mug_sx or p.mug_scale or L.mug_scale,1)
        local sy=positive(p.mug_sy or p.mug_scale or L.mug_scale,1)
        local bscale=positive(p.mug_backdrop_scale or L.mug_backdrop_scale,2)
        local bpad=math.max(4*bscale/2,tonumber(p.mug_padding) or 0)+1
        gap=#(p.lines or {})>0 and 4 or 0
        local text_reserve=gap>0 and math.max(12,Dynamic.measure('W',font,textscale)) or 0
        local maxmw=maxw-2*pad-2*bpad-gap-text_reserve
        local maxmh=maxbh-2*pad_y-2*bpad
        assert(maxmw>0 and maxmh>0,'profile mugshot cannot fit')
        local fit=math.min(1,maxmw/(nw*sx/2),maxmh/(nh*sy/2))
        sx,sy=sx*fit,sy*fit; mw,mh=nw*sx/2,nh*sy/2
        backw,backh=ceil(mw+2*bpad),ceil(mh+2*bpad)
        mug={sx=sx,sy=sy,w=mw,h=mh,ox=ox,oy=oy,back_scale=bscale}
    end
    local textmax=maxw-2*pad-backw-gap
    assert(textmax>0 or #(p.lines or {})==0,'profile text has no space')
    local lines,widest={},0
    for i,raw in ipairs(p.lines or {}) do
        local wrapped=TextLayout.layout(tostring(raw),{font=font,scale=textscale,width=textmax})
        for _,page in ipairs(wrapped.page_layouts) do
            for _,v in ipairs(page.lines) do
                lines[#lines+1]={text=v.text,tint=p.line_tints and p.line_tints[i]}
                widest=math.max(widest,v.width)
            end
        end
    end
    local max_visible=math.max(1,math.floor((maxbh-2*pad_y)/advance))
    local limit=math.max(1,math.floor(positive(p.visible_lines or L.profile_visible_lines,max_visible)))
    local visible=math.min(#lines,max_visible,limit)
    local track=track_enabled and #lines>visible
    local content_w=math.min(maxw,ceil(math.max(panel_fit.min_w,2*pad+1,Dynamic.measure(title,tf,tscale)+2*header.pad_x,2*pad+backw+gap+widest)))
    local total_w=content_w+extension
    local w=track and content_w or total_w
    local bh=ceil(math.max(body.min_h,2*pad_y+backh,2*pad_y+visible*advance))
    assert(bh<=maxbh,'profile body cannot fit screen height')
    local y=snap(clamp(tonumber(L.profile_y) or 20,margin,sh-margin-hh-bh))
    local R={z=L.profile_z or L.z or 220,header_texture=L.profile_header_texture,header_animation=L.profile_header_animation,body_texture=L.profile_body_texture,body_animation=L.profile_body_animation,
        track_texture=L.track_texture or '/server/assets/ui/menuAPI/scrollbar-track.png',track_animation=L.track_animation or '/server/assets/ui/menuAPI/scrollbar-track.animation'}
    local tx=x+content_w-overlap
    local max_offset=math.max(1,#lines-visible+1)
    local g={x=x,y=y,w=w,total_w=total_w,hh=hh,bh=bh,scale=scale,track_x=tx,track_y=y,track_w=tw,track_h=hh+bh,layout=R,
        asset_signature=table.concat({tostring(track),R.header_texture,R.header_animation,R.body_texture,R.body_animation,R.track_texture,R.track_animation},'|'),
        tint_signature=tostring(R.z),panel_fit=panel_fit,fit_signature=PanelFit.signature(panel_fit),track=track,max_offset=max_offset,visible=visible,lines=lines,font=font,textscale=textscale,advance=advance,
        title=title,title_font=tf,title_scale=tscale,title_x=x+(w-Dynamic.measure(title,tf,tscale))/2,title_y=y+(hh-th)/2,
        text_x=x+pad+backw+gap,text_y=y+hh+pad_y,mug=mug}
    if track then Dynamic.thumb_geometry(R,x,y,hh,bh,tx,y,tw,hh+bh,border,ts,max_offset) end
    if mug then
        g.back_x=x+pad; g.back_y=snap(y+hh+(bh-backh)/2); g.back_w=backw; g.back_h=backh
        mug.x=snap(g.back_x+(backw-mw)/2+ mug.ox*mug.sx/2)
        mug.y=snap(g.back_y+(backh-mh)/2+ mug.oy*mug.sy/2)
    end
    return g
end
function M.draw_backdrop(st,state,g)
    if g.mug then
        local L=st.layout
        local id=state.prefix..'_mug_backdrop'
        state.mug_backdrop=id
        local texture,anim=L.mugshot_backdrop_texture,L.mugshot_backdrop_animation
        if UISafe.asset_exists then assert(UISafe.asset_exists(texture),'missing mugshot backdrop texture'); assert(UISafe.asset_exists(anim),'missing mugshot backdrop animation') end
        local signature=table.concat({g.back_x,g.back_y,g.back_w,g.back_h,g.mug.back_scale,g.layout.z,texture,anim},'|')
        if state.mug_signature~=signature then
            local ok,err=Displayer.SlicedSprite.draw9(st.player_id,id,g.back_x*2,g.back_y*2,g.back_w*2,g.back_h*2,Displayer.Builder.sliceStyle9(texture,anim),{scale=g.mug.back_scale,z=g.layout.z+1,snap_boundaries=true})
            assert(ok,err or 'failed to draw mugshot backdrop')
            state.mug_signature=signature
        end
    elseif state.mug_backdrop then
        Displayer.SlicedSprite.erase(st.player_id,state.mug_backdrop); state.mug_backdrop=nil; state.mug_signature=nil
    end
end
function M.draw(st)
    local g=geometry(st)
    local state=st.profile_panels_state
    if not state then state={player_id=st.player_id,prefix=st.prefix..'_profile'}; st.profile_panels_state=state end
    state.layout=g.layout; state.scrollable=g.track; state.bg_tint={}
    Dynamic.draw_panel_group(state,g)
    M.draw_backdrop(st,state,g)
    st.profile_geometry=g
    st.profile_offset=clamp(st.profile_offset or 1,1,g.max_offset)
    return g
end
function M.draw_inline(st,g)
    local state=st.inline_mug_state
    if not state then state={prefix=st.prefix..'_inline'}; st.inline_mug_state=state end
    M.draw_backdrop(st,state,g)
end
function M.cleanup(st)
    local inline=st.inline_mug_state
    if inline then
        if inline.mug_backdrop then pcall(Displayer.SlicedSprite.erase,st.player_id,inline.mug_backdrop) end
        st.inline_mug_state=nil
    end
    local state=st.profile_panels_state
    if state then
        Dynamic.cleanup(state)
        if state.mug_backdrop then pcall(Displayer.SlicedSprite.erase,st.player_id,state.mug_backdrop) end
        st.profile_panels_state=nil
    end
    st.profile_geometry=nil
end
return M
