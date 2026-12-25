-- Unified dynamic MenuAPI header/body layout, with an optional scroll track. Layout values are virtual pixels;
-- SlicedSprite receives physical pixels. Existing row/sprite rendering is shared.
local Displayer = require('scripts/displayer/displayer')
local TextLayout = require('scripts/displayer/text-layout')
local UISafe = require('scripts/net-games/ui-safe')
local Rows = require('scripts/net-games/menuAPI/rows')
local PanelFit = require('scripts/net-games/menuAPI/layouts/slice_fit')
local M = {}
local function line(v) return tostring(v == nil and '' or v):gsub('[\r\n\f]', ' ') end
local function right(row)
    if row.right ~= nil then return row.right end
    if row.value ~= nil then return row.value end
    return row.count
end
-- Legacy callbacks may mutate aligned_values in place; native adjustments
-- derive their display and width reserves from the normalized row state.
function M.field(st,i)
    local fields=st.slice_config and st.slice_config.aligned_values or st.layout.aligned_values
    if fields and fields[i] then return fields[i] end
    local row=st.rows[i]
    if not row or type(row.adjust)~='table' then return nil end
    local a=row.adjust
    local value=row.value
    if a.kind=='toggle' then value=value and 'On' or 'Off' end
    local reserves={line(a.reserve),line(value)}
    if a.kind=='toggle' then reserves[#reserves+1]='On'; reserves[#reserves+1]='Off'
    elseif a.kind=='number' then reserves[#reserves+1]=line(a.min or 0); reserves[#reserves+1]=line(a.max or 100)
    elseif a.kind=='choice' then for _,v in ipairs(a.choices or {}) do reserves[#reserves+1]=line(v) end end
    return {label=row.text or row.label or row.name or row.id,value=value,reserves=reserves}
end
function M.title(st,visible)
    local t=line(st.title)
    if st.layout.counter==true and st.type~=4 then
        local counter=Rows.counter(st,Rows.scroll_metrics(st,visible))
        if counter then t=t..' '..counter end
    end
    return t
end
local function measure(v,font,scale)
    return TextLayout.measureLine(line(v), {font=font or 'THICK',scale=scale})
end
local function height(font,scale)
    return TextLayout.layout('A',{font=font or 'THICK',scale=scale}).total_height
end
local function ceil(v) return math.ceil(v*2)/2 end
local function copy(t) local out={} for k,v in pairs(t) do out[k]=v end return out end
local function positive(v,default) v=tonumber(v); return v and v>0 and v or default end
local function clamp(v,lo,hi) return math.max(lo,math.min(hi,v)) end
-- Measured trailing status icons. Dimensions are native sprite pixels;
-- scale follows the list's fit factor, and the result is in virtual pixels.
function M.trailing_metrics(row,fit)
    local icons,width,max_h={},0,0
    for _,icon in ipairs(type(row.trailing_icons)=="table" and row.trailing_icons or {}) do
        if type(icon)=="table" and icon.texture_path then
            local scale=positive(icon.scale,1)*(fit or 1)
            local w=positive(icon.width,16)*scale/2
            local h=positive(icon.height,16)*scale/2
            if #icons>0 then width=width+3 end
            icons[#icons+1]={icon=icon,x=width,w=w,h=h,scale=scale}
            width=width+w; max_h=math.max(max_h,h)
        end
    end
    return icons,width,max_h
end
-- Shared horizontal track metrics. Snap to physical pixels once so the
-- plain panel and the panel + track occupy exactly the same outer width.
function M.track_widths(scale,requested_thumb_scale)
    local track_w=math.floor(13*scale+0.5)/2
    local thumb_scale=math.min(positive(requested_thumb_scale,2),math.max(1,track_w-1)*2/8)
    local thumb_w=8*thumb_scale/2
    local overlap=math.floor(math.max(0,math.min(3*scale/2,track_w-thumb_w-2))*2)/2
    return track_w,thumb_scale,overlap,track_w-overlap
end
-- Shared track metrics for list and profile viewports (virtual coordinates).
function M.thumb_geometry(R,x,y,hh,bh,track_x,track_y,track_w,track_h,border,thumb_scale,count,ratio)
    local thumb_w
    assert(hh>border and bh>2*border,'scroll track too short for header/body sections')
    -- Only atlas slice 3 is the scrollable channel. It starts exactly
    -- at the header/body seam and ends above fixed slices 4 and 5.
    local function snap(px) return math.floor(px+0.5) end
    local center_top=snap((track_y+hh)*2)
    local center_end=snap((track_y+track_h-2*border)*2)
    local center_h=center_end-center_top
    assert(center_h>0,'scroll track center must have positive height')
    -- Keep the native 8x13 thumb proportions; only reduce its scale if a
    -- very short center cannot fit it, leaving a pixel of travel if possible.
    local max_thumb_h=center_h
    if count>1 and center_h>1 then max_thumb_h=center_h-1 end
    local thumb_h
    if ratio then
        -- Proportional height; keep the thumb's width and horizontal
        -- channel alignment independent of the counted viewport.
        local min_h=math.min(max_thumb_h,math.max(1,math.floor(13*thumb_scale*.5+.5)))
        local native_h=math.max(min_h,math.min(max_thumb_h,math.floor(center_h*ratio+.5)))
        thumb_h=native_h/2;R.scroll_sy=native_h/13
    else
        thumb_scale=math.min(thumb_scale,max_thumb_h/13)
        thumb_h=13*thumb_scale/2;R.scroll_sy=nil
    end
    thumb_w=8*thumb_scale/2
    -- Artwork channel occupies native x=[4,7), not the middle of the full
    -- 13px atlas or its exposed portion. Use the actual rendered track width.
    local track_left=snap(track_x*2)
    local track_right=snap((track_x+track_w)*2)
    local channel_center=track_left+(track_right-track_left)*5.5/13
    local thumb_x=snap(channel_center-thumb_w)/2
    local thumb_top=center_top/2
    -- UISafe snaps sprite origins to physical pixels. Round the last valid
    -- origin DOWN so a fractional scaled thumb never enters fixed slice 4.
    local thumb_bottom=math.max(center_top,math.floor(center_end-thumb_h*2+1e-9))/2
    R.scroll_scale=thumb_scale; R.scroll_x=thumb_x-x; R.scroll_top_y=thumb_top-y
    R.scroll_bottom_y=thumb_bottom-y+thumb_h; R.scroll_h=thumb_h
    return R
end
function M.prepare(st)
    st.scroll_limit=st.layout.visible_rows
end
local function geometry(st,inline_mug)
    local L=st.layout
    -- Optional two-tab banner and a fixed summary above a vertical list.
    -- The summary never contributes to cursor indices or scroll metrics.
    local summary=st.type~=4 and L.list_header
    local sw,sh=Displayer:getScreenDimensions(); sw,sh=sw/2,sh/2
    local margin=6
    -- Integer virtual border sizes avoid fractional gaps between track parts.
    local border=math.max(1,math.floor(7*positive(L.slice_scale,2)/2+0.5))
    local scale=border*2/7
    local track_w,thumb_scale,overlap,track_extension=M.track_widths(scale,L.scroll_scale)
    -- A shared width budget for plain and scrolling lists, even when callers
    -- explicitly turn off the scrollbar. No reserve on non-list panels.
    local extension=st.scrollbar_capable and track_extension or 0
    local right_edge=sw-margin
    if st.type==5 and not st.inline_profile then right_edge=math.min(right_edge,(st.profile_geometry and st.profile_geometry.x or L.profile_x or 144)-2) end
    local mug=not st.inline_profile and L.mugshot
    local mug_scale=mug and positive(mug.scale,2) or 1
    local mug_w=mug and positive(mug.width,40)*mug_scale/2 or 0
    local mug_h=mug and positive(mug.height,48)*mug_scale/2 or 0
    local mug_gap=mug and 6 or 0
    assert(mug_h<=sh-2*margin,'menu mugshot exceeds screen height')
    local available=right_edge-margin-extension-mug_w-mug_gap
    local panel_fit=PanelFit.metrics(L,border,st.scrollbar_capable)
    local header,body=panel_fit.header,panel_fit.body
    assert(available>panel_fit.min_w,"menu has insufficient width for panel, track and mugshot")
    local pad=body.pad_x
    local pad_y=body.pad_y
    local cursor_w=L.cursor_texture and 10*positive(L.cursor_scale,2)/2 or 0
    local title_scale=positive(L.title_scale,1.5)
    local row_scale=positive(L.row_scale,1.5)
    local right_scale=positive(L.right_scale,1.5)
    local function row_offset(fit)
        local space=L.text_cursor and (measure('>',L.row_font,row_scale*fit)+2) or (L.cursor_texture and cursor_w+2 or 0)
        return math.max(L.row_x or 13,pad+space)
    end
    local function inline_dimensions(fit)
        if not inline_mug then return 0,0,0 end
        local bw=ceil(inline_mug.w*fit+2*inline_mug.padding)
        local bh=ceil(inline_mug.h*fit+2*inline_mug.padding)
        return bw+4,bw,bh
    end
    local function dimensions(fit)
        local grid_width,middle_width=0,0
        local labels,values,arrow,has_fields,trailing_w=0,0,0,false,0
        local row_x=row_offset(fit)
        local rh=height(L.row_font,row_scale*fit)
        local th=height(L.title_font,title_scale*fit)
        local title_w=measure(st.title,L.title_font,title_scale*fit)
        if summary then
            for _,name in ipairs(summary.tabs) do
                title_w=math.max(title_w,2*measure("> "..name.." <",L.title_font,title_scale*fit)+6)
            end
            title_w=math.max(title_w,measure(summary.label,L.row_font,row_scale*fit)
                +measure(summary.value,L.row_font,row_scale*fit)+12
                +(summary.detail and measure(summary.detail,L.right_font,right_scale*fit)+6 or 0))
        end
        for _,v in ipairs(L.title_width_samples or {}) do title_w=math.max(title_w,measure(v,L.title_font,title_scale*fit)) end
        if L.counter==true and st.type~=4 then
            -- Reserve the widest possible counter, never resize on cursor movement.
            local count=Rows.scroll_metrics(st,L.visible_rows).count
            -- Reserve every digit shape at maximum length (including a
            -- viewport range) without resizing during navigation.
            local digits=#tostring(count)
            if st.scrollbar_position~="viewport" and st.scroll_navigation~="browse" then
                for i=1,count do title_w=math.max(title_w,measure(line(st.title)..' '..i..'/'..count,L.title_font,title_scale*fit)) end
            elseif count>0 then
                for i=0,9 do
                    local sample=string.rep(tostring(i),digits)
                    local suffix=sample..'-'..sample..'/'..sample
                    title_w=math.max(title_w,measure(line(st.title)..' '..suffix,L.title_font,title_scale*fit))
                end
            end
        end
        for i,row in ipairs(st.type==4 and {} or st.rows) do
            local x=math.max(row_x,tonumber(row.text_x) or row_x)
            if row.icon_texture then
                local ix=tonumber(row.icon_x or L.row_icon_x) or row_x
                local iw=positive(row.icon_width or L.row_icon_width,16)*positive(row.icon_scale or L.row_icon_scale,1)/2
                x=math.max(x,tonumber(L.row_icon_text_x) or 0,ix+iw+2)
                rh=math.max(rh,positive(row.icon_height or L.row_icon_height,16)*positive(row.icon_scale or L.row_icon_scale,1)/2+math.abs(row.icon_y_offset or L.row_icon_y_offset or 0))
            end
            if row.cells then
                for _,cell in ipairs(row.cells) do
                    local _,iw,ih=M.trailing_metrics(cell,fit)
                    local size=positive(cell.scale,row_scale)*fit
                    local font=cell.font or L.row_font
                    local start=math.max(row_x,cell.text_x or 0)
                    if cell.icon_texture then
                        local scale=positive(cell.icon_scale,0.5)/2
                        start=math.max(start,math.max(row_x,cell.icon_x or 0)+positive(cell.icon_width,40)*scale+2)
                        rh=math.max(rh,positive(cell.icon_height,40)*scale+math.abs(cell.icon_y_offset or 0))
                    end
                    rh=math.max(rh,ih,height(font,size))
                    local value=cell.right~=nil and measure(cell.right,font,size)+3 or 0
                    local needed=start+measure(cell.text or cell.id,font,size)+value+(iw>0 and iw+3 or 0)+5
                    grid_width=math.max(grid_width,needed*row.roster_columns)
                end
            elseif not row.roster then
                local _,iw,ih=M.trailing_metrics(row,fit)
                trailing_w=math.max(trailing_w,iw)
                rh=math.max(rh,ih)
            end
            local f=M.field(st,i)
            if not row.roster then labels=math.max(labels,x+measure(f and f.label or row.text or row.label or row.name or row.id,row.font or L.row_font,positive(row.scale,row_scale)*fit)) end
            rh=math.max(rh,height(row.font or L.row_font,positive(row.scale,row_scale)*fit))
            if row.middle then
                middle_width=math.max(middle_width,measure(row.middle,L.right_font,right_scale*fit))
                rh=math.max(rh,height(L.right_font,right_scale*fit))
            end
            local v=right(row)
            if f then
                has_fields=true
                local font=row.right_font or L.right_font
                local vs=positive(row.right_scale,right_scale)*fit
                values=math.max(values,measure(f.value,font,vs),measure(f.reserve,font,vs))
                for _,sample in ipairs(f.reserves or {}) do values=math.max(values,measure(sample,font,vs)) end
                arrow=math.max(arrow,measure('<',font,vs),measure('>',font,vs))
                rh=math.max(rh,height(font,vs))
            elseif v~=nil then
                values=math.max(values,measure(v,row.right_font or L.right_font,positive(row.right_scale,right_scale)*fit))
                rh=math.max(rh,height(row.right_font or L.right_font,positive(row.right_scale,right_scale)*fit))
            end
        end
        for _,v in ipairs(L.width_samples or {}) do labels=math.max(labels,row_x+measure(v,L.row_font,row_scale*fit)) end
        for _,v in ipairs(L.right_width_samples or {}) do values=math.max(values,measure(v,L.right_font,right_scale*fit)) end
        labels=math.max(labels,row_x)
        local middle_x=ceil(labels+4)
        local right_x=middle_x+(middle_width>0 and middle_width+5 or 0)
        local fields
        local row_end=(values>0 and right_x+values or middle_width>0 and middle_x+middle_width or labels)
        if has_fields then
            fields={left=right_x,value=right_x+arrow+2,value_w=values,right=right_x+arrow+2+values+2}
            row_end=fields.right+arrow
        end
        if trailing_w>0 then row_end=row_end+5+trailing_w end
        local inset=inline_dimensions(fit)
        local right_pad=L.balance_cursor_padding and row_x or pad
        local w=ceil(math.max(panel_fit.min_w,title_w+2*header.pad_x,row_end+right_pad+inset))
        -- Cells clip their own labels. Long names must not shrink the whole menu.
        w=math.max(w,math.min(available,ceil(grid_width+inset)))
        if st.type==4 then
            local lx=math.max(pad,L.line_x or 13)
            local line_scale=positive(L.line_scale,1.5)*fit
            local choice_scale=positive(L.choice_scale,1.5)*fit
            w=ceil(math.max(panel_fit.min_w,title_w+2*header.pad_x))
            for _,v in ipairs(st.lines) do w=math.max(w,ceil(lx+measure(v,L.line_font,line_scale)+pad)) end
            local yw=math.max(measure('> '..(st.yes_text or 'Yes'),L.line_font,choice_scale),measure('  '..(st.yes_text or 'Yes'),L.line_font,choice_scale))
            local nw=math.max(measure('> '..(st.no_text or 'No'),L.line_font,choice_scale),measure('  '..(st.no_text or 'No'),L.line_font,choice_scale))
            w=math.max(w,ceil(yw+nw+2*pad+8))
            local lh=ceil(math.max(height(L.line_font,line_scale)+2,(L.line_advance or 13)*fit))
            local ch=ceil(height(L.line_font,choice_scale))
            return w,right_x,lh,ceil(th),{lx=lx,yw=yw,nw=nw,ch=ch,line_scale=line_scale,choice_scale=choice_scale}
        end
        return w,right_x,ceil(rh),ceil(th),nil,fields,middle_width>0 and middle_x or nil
    end
    local fixed_width=tonumber(L.fixed_width)
    -- fixed_width refers to the entire header/body + optional track, not
    -- the body alone. Retain the minimum usable body and screen clamping.
    if fixed_width then available=math.min(available,math.max(2*border+1,fixed_width-extension)) end
    available=math.floor(available*2)/2
    local fit=1
    local w,rx,rh,th,confirm,fields,mx=dimensions(fit)
    local function confirm_total()
        if not confirm then return 0 end
        local hh=ceil(math.max(header.min_h,th+2*header.pad_y))
        return hh+ceil(math.max(body.min_h,2*pad_y+#st.lines*rh+confirm.ch+(#st.lines>0 and 4 or 0)))
    end
    local function summary_height()
        return summary and ceil(rh+7) or 0
    end
    local function minimum_total()
        if confirm then return confirm_total() end
        local _,_,backh=inline_dimensions(fit)
        return ceil(math.max(header.min_h,th+2*header.pad_y))+ceil(math.max(body.min_h,2*pad_y+summary_height()+math.max(backh,L.row_advance or 13,rh+2)))
    end
    while (w>available or minimum_total()>sh-2*margin) and fit>0.05 do
        fit=fit*0.9; w,rx,rh,th,confirm,fields,mx=dimensions(fit)
    end
    assert(w<=available,'menu cannot fit available width')
    if fixed_width then w=available end
    local advance=ceil(math.max(L.row_advance or 13,rh+2))
    if L.fit_all_rows then
        local room=sh-2*margin-ceil(math.max(header.min_h,th+2*header.pad_y))-2*pad_y-summary_height()
        local compressed=math.floor(room/math.max(1,#st.rows)*2)/2
        -- If fitting all rows would overlap text, keep readable rows and
        -- use the normal scrolling viewport instead.
        if compressed>=rh then advance=math.min(advance,compressed) end
    end
    local hh=ceil(math.max(header.min_h,th+2*header.pad_y))
    local max_visible=math.max(1,math.min(st.scroll_limit or 8,math.max(1,#st.rows)))
    local visible=math.min(max_visible,math.floor((sh-2*margin-hh-2*pad_y-summary_height())/advance))
    if not confirm then assert(visible>=1,'menu cannot fit screen height') end
    local inset,backw,backh=inline_dimensions(fit)
    local bh=confirm and (confirm_total()-hh) or ceil(math.max(body.min_h,2*pad_y+summary_height()+math.max(visible*advance,backh)))
    assert(hh+bh<=sh-2*margin,'menu cannot fit screen height')
    local total=hh+bh
    local metrics=Rows.scroll_metrics(st,visible)
    local has_track=st.scrollbar_enabled and metrics.show
    local content_w=w
    local total_w=content_w+extension
    -- Without overflow the normal 9-slice fills the reserved track space.
    -- Text/roster columns retain the same content width across the swap.
    w=has_track and content_w or total_w
    local group_w=total_w+mug_w+mug_gap
    local group_h=math.max(total,mug_h)
    local anchor=L.centered and 'center' or L.anchor
    local gx,gy=tonumber(L.x) or 49,tonumber(L.y) or 17
    if anchor then
        if anchor=='center' then gx,gy=(margin+right_edge-group_w)/2,(sh-group_h)/2
        else
            gx=(anchor=='top_left' or anchor=='bottom_left') and margin or right_edge-group_w
            gy=(anchor=='top_left' or anchor=='top_right') and margin or sh-margin-group_h
        end
    end
    if L.explicit_x then gx=tonumber(L.x) or gx end
    if L.explicit_y then gy=tonumber(L.y) or gy end
    gx,gy=math.floor(clamp(gx,margin,right_edge-group_w)*2)/2,math.floor(clamp(gy,margin,sh-margin-group_h)*2)/2
    local x=math.floor((gx+mug_w+mug_gap)*2)/2
    local y=math.floor((gy+(group_h-total)/2)*2)/2
    local track_x=x+content_w-overlap
    -- Span the entire header and body, sharing both outer boundaries.
    -- Slice 2 fills the header below slice 1; slice 3 fills the body
    -- above the two fixed bottom slices.
    local track_h=total
    local track_y=y
    local R=copy(L)
    for key,variants in pairs(st.auto_panel_assets or {}) do
        R[key]=has_track and variants.scroll or variants.plain
    end
    if not has_track then R.scroll_texture=nil end
    if has_track then
        M.thumb_geometry(R,x,y,hh,bh,track_x,track_y,track_w,track_h,border,thumb_scale,metrics.count,st.scrollbar_thumb=="proportional" and metrics.ratio or nil)
    end
    R.x,R.y,R.visible_rows=x,y,visible
    R._panel_width=content_w
    R.title_text=M.title(st,visible)
    R.title_x=(w-measure(R.title_text,L.title_font,title_scale*fit))/2
    R.adjust_fields=fields
    -- Keep the opt-in balanced cursor padding balanced in the wider plain
    -- panel. Regular lists/rosters retain their column positions instead.
    if not has_track and L.balance_cursor_padding and not inline_mug then
        inset=inset+math.floor(extension+0.5)/2
    end
    if fields and inset>0 then
        for _,key in ipairs({'left','value','right'}) do fields[key]=fields[key]+inset end
    end
    R._list_inset=inset
    -- Align groups to a shared right edge, before the reserved scroll track.
    -- Inline mugshot space is already included in content_w.
    local plain_shift=not has_track and L.balance_cursor_padding and not inline_mug and math.floor(extension+0.5)/2 or 0
    R.trailing_right=content_w-(L.balance_cursor_padding and row_offset(fit) or pad)+plain_shift
    R.text_cursor_x=pad+inset
    if mug then R.mugshot_x=gx; R.mugshot_y=math.floor((gy+(group_h-mug_h)/2)*2)/2 end
    R.title_y=(hh-th)/2
    R.row_x,R.row_y,R.row_advance=row_offset(fit),hh+pad_y,advance
    if summary then
        R.summary_y=R.row_y
        R.row_y=R.row_y+summary_height()
        R.summary_pad=pad
    end
    R.middle_x=mx and mx+inset
    R.right_x=rx+inset; R.cursor_x=R.row_x-cursor_w-2+inset
    R.title_scale,R.row_scale,R.right_scale=title_scale*fit,row_scale*fit,right_scale*fit
    R._fit=fit; R._scroll_dynamic=true
    if confirm then
        R.line_x,R.line_y,R.line_advance=confirm.lx,hh+pad_y,rh
        R.line_scale,R.choice_scale=confirm.line_scale,confirm.choice_scale
        R.choice_y=hh+pad_y+#st.lines*rh+(#st.lines>0 and 4 or 0)
        R.yes_x=(w-confirm.yw-confirm.nw-8)/2
        R.no_x=R.yes_x+confirm.yw+8
    end
    local asset_signature=table.concat({tostring(has_track),R.header_texture or '',R.header_animation or '',R.body_texture or '',R.body_animation or '',R.track_texture or '',R.track_animation or ''},'|')
    local tint_signature=tostring(L.z or 220)
    for _,k in ipairs({'r','g','b','opacity','a','color_mode'}) do tint_signature=tint_signature..'|'..tostring((st.bg_tint or {})[k]) end
    local g={x=x,y=y,w=w,total_w=total_w,track=has_track,hh=hh,bh=bh,track_x=track_x,track_y=track_y,track_w=track_w,track_h=track_h,scale=scale,layout=R,asset_signature=asset_signature,tint_signature=tint_signature,panel_fit=panel_fit,fit_signature=PanelFit.signature(panel_fit)}
    if inline_mug then
        g.back_x=x+pad; g.back_y=math.floor((y+hh+(bh-backh)/2)*2+0.5)/2
        g.back_w,g.back_h=backw,backh
        local m=copy(inline_mug)
        m.sx,m.sy=m.sx*fit,m.sy*fit; m.w,m.h=m.w*fit,m.h*fit
        m.x=math.floor((g.back_x+(backw-m.w)/2+m.ox*m.sx/2)*2+0.5)/2
        m.y=math.floor((g.back_y+(backh-m.h)/2+m.oy*m.sy/2)*2+0.5)/2
        g.mug=m
    end
    return g
end
local function same(a,b)
    if not a then return false end
    for _,k in ipairs({'x','y','w','hh','bh','track_x','track_y','track_w','track_h','scale','asset_signature','tint_signature','fit_signature'}) do
        if a[k]~=b[k] then return false end
    end
    return true
end
function M.cleanup(st)
    for _,id in pairs(st.scroll_panels or {}) do
        local ok,err=pcall(Displayer.SlicedSprite.erase,st.player_id,id)
        if not ok then print('[MenuAPI] Scroll panel removal failed: '..tostring(err)) end
    end
    st.scroll_panels=nil; st.scroll_geometry=nil; st.scroll_render_layout=nil
end
local function draw_panels(st,g)
    local L=g.layout
    if not st.scroll_panels then
        st.scroll_generation=(st.scroll_generation or 0)+1
        st.scroll_panels={}
        for _,name in ipairs(st.scrollable and {'track','header','body'} or {'header','body'}) do
            st.scroll_panels[name]=st.prefix..'_scroll_'..st.scroll_generation..'_'..name
        end
    end
    local tint=copy(st.bg_tint or {})
    tint.scale=g.scale; tint.z=(L.z or 220)-1; tint.snap_boundaries=true
    local function check(texture,animation)
        if UISafe.asset_exists then
            assert(UISafe.asset_exists(texture),'missing menu panel texture: '..tostring(texture))
            assert(UISafe.asset_exists(animation),'missing menu panel animation: '..tostring(animation))
        end
    end
    local ok,err
    if st.scrollable then
        check(L.track_texture,L.track_animation)
        local style=Displayer.Builder.sliceStyle5(L.track_texture,L.track_animation,nil,'vertical')
        -- draw5 distributes the height left after fixed slices by weight.
        -- Use the required section heights as weights: their sum is exactly
        -- the remaining height. This makes the 2/3 seam match the panel seam.
        local border=7*g.scale/2
        for i,part in ipairs(style.parts) do part.stretch=(i==2 or i==3) end
        style.parts[2].weight=g.hh-border
        style.parts[3].weight=g.bh-2*border
        local track_tint=copy(tint)
        track_tint.stable_weights=true
        ok,err=Displayer.SlicedSprite.draw5(st.player_id,st.scroll_panels.track,g.track_x*2,g.track_y*2,g.track_w*2,g.track_h*2,style,track_tint)
        assert(ok,err or 'failed to draw scrollbar track')
    end
    tint.z=L.z or 220
    for _,name in ipairs({'header','body'}) do
        local texture,animation=L[name..'_texture'],L[name..'_animation']
        check(texture,animation)
        local panel_style=Displayer.Builder.sliceStyle9(texture,animation)
        local header=name=='header'
        local panel_h=header and g.hh or g.bh
        local panel_tint=PanelFit.draw_options(g.panel_fit,name,g.w,panel_h,tint)
        ok,err=Displayer.SlicedSprite.draw9(st.player_id,st.scroll_panels[name],g.x*2,(header and g.y or g.y+g.hh)*2,g.w*2,panel_h*2,panel_style,panel_tint)
        assert(ok,err or 'failed to draw scroll menu '..name)
    end
end
function M.draw_panel_group(st,g)
    if st.scroll_geometry and st.scroll_geometry.asset_signature~=g.asset_signature then M.cleanup(st) end
    if not same(st.scroll_geometry,g) then draw_panels(st,g) end
    st.scroll_geometry=g
    st.scroll_render_layout=g.layout
end
function M.draw(st,inline_mug)
    local g=geometry(st,inline_mug)
    st.scrollable=g.track==true
    st.plain_panels=not st.scrollable
    for key in pairs(st.auto_panel_assets or {}) do st.layout[key]=g.layout[key] end
    M.draw_panel_group(st,g)
    st.layout.visible_rows=g.layout.visible_rows
    Rows.layout_ready(st)
    g.layout.title_text=M.title(st,g.layout.visible_rows)
    g.layout.title_x=(g.w-measure(g.layout.title_text,g.layout.title_font,g.layout.title_scale))/2
end
-- The fixed renderer's row fields remain supported by dynamic lists.
function M.row_x(L,row)
    local x=math.max(L.row_x,tonumber(row.text_x) or L.row_x)
    if row.icon_texture then
        local ix=tonumber(row.icon_x or L.row_icon_x) or L.row_x
        local iw=positive(row.icon_width or L.row_icon_width,16)*positive(row.icon_scale or L.row_icon_scale,1)/2
        x=math.max(x,tonumber(L.row_icon_text_x) or 0,ix+iw+2)
    end
    return x+(L._list_inset or 0)
end
function M.line(v) return line(v) end
function M.measure(v,font,scale) return measure(v,font,scale) end
function M.text_height(font,scale) return height(font,scale) end
return M
