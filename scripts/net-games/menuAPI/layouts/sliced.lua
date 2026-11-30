-- Shared dynamic 9-slice layout. Panel geometry uses physical screen pixels;
-- the shared text/sprite renderer accepts virtual (half-screen) coordinates.
local Displayer = require('scripts/displayer/displayer')
local TextLayout = require('scripts/displayer/text-layout')
local Rows = require('scripts/net-games/menuAPI/rows')
local M = {}
local ROOT = '/server/assets/ezlibs-custom/nebulous-liberations/ui/'
local function line(v) return tostring(v or ''):gsub('[\r\n\f]', ' ') end
local function width(v,scale) return TextLayout.measureLine(line(v),{font='THICK',scale=scale})*2 end
local function height(scale) return TextLayout.layout('A',{font='THICK',scale=scale}).total_height*2 end
local function display(row)
    if row.adjust and row.adjust.kind=='toggle' then return row.value and 'On' or 'Off' end
    return line(row.value or row.right or '')
end
local function field(st,i)
    local a=st.slice_config.aligned_values
    if a and a[i] then return a[i] end
    local row=st.rows[i]
    if not row then return end
    if row.adjust then
        local adj=row.adjust
        local reserves={adj.reserve or '',display(row)}
        if adj.kind=='toggle' then reserves[#reserves+1]='Off'; reserves[#reserves+1]='On'
        elseif adj.kind=='number' then reserves[#reserves+1]=line(adj.min or 0); reserves[#reserves+1]=line(adj.max or 100)
        elseif adj.kind=='choice' then for _,v in ipairs(adj.choices or {}) do reserves[#reserves+1]=line(v) end end
        return {label=row.text or row.label or row.id,value=display(row),reserves=reserves}
    end
end
local function title(st,visible)
    local t=line(st.title)
    if st.slice_config.counter~=false and #st.rows>visible then t=t..' '..st.cursor..'/'..#st.rows end
    return t
end
local function measure(st,scale,visible)
    local c=st.slice_config
    local prefix=math.max(width('> ',scale),width('  ',scale))
    local label_w,value_w=0,0
    local max_w=width(st.title,scale)
    if c.counter~=false and #st.rows>visible then
        for i=1,#st.rows do max_w=math.max(max_w,width(line(st.title)..' '..i..'/'..#st.rows,scale)) end
    end
    local has=false
    for i,row in ipairs(st.rows) do
        local f=field(st,i)
        if f then
            has=true; label_w=math.max(label_w,width(f.label,scale)); value_w=math.max(value_w,width(f.value,scale),width(f.reserve,scale))
            for _,v in ipairs(f.reserves or {}) do value_w=math.max(value_w,width(v,scale)) end
        else
            local text=line(row.text or row.label or row.name or row.id)
            local right=row.right or row.value or row.count
            max_w=math.max(max_w,prefix+width(text,scale)+(right~=nil and width('  '..line(right),scale) or 0))
        end
    end
    for _,v in ipairs(c.width_samples or {}) do max_w=math.max(max_w,prefix+width(v,scale)) end
    local metrics
    if has then
        local gap=width(' ',scale)
        local left=prefix+label_w+2*gap
        local value=left+width('<',scale)+gap
        local right=value+value_w+gap
        metrics={left=left,value=value,right=right,value_w=value_w}
        max_w=math.max(max_w,right+width('>',scale))
    end
    return max_w,metrics,prefix
end
function M.prepare(st)
    st.slice_limit=st.layout.visible_rows
end
local function geometry(st)
    local c=st.slice_config
    local sw,sh=Displayer:getScreenDimensions(); sw=tonumber(sw) or 480; sh=tonumber(sh) or 320
    local margin=12; local padding_x=12; local padding_y=10
    local mug=c.mugshot
    local centered=c.centered or c.anchor=='center'
    local mug_w=mug and (tonumber(mug.width) or 40)*(tonumber(mug.scale) or 2) or 0
    local mug_h=mug and (tonumber(mug.height) or 48)*(tonumber(mug.scale) or 2) or 0
    local gap=mug and 12 or 0
    local avail=sw-2*margin-mug_w-gap
    assert(avail>2*padding_x+1,'menu mugshot leaves no room for text')
    assert(mug_h<=sh-2*margin,'menu mugshot exceeds screen height')
    local scale=tonumber(c.text_scale) or 1.5
    assert(scale>0,'invalid menu text scale')
    local max_visible=math.max(1,math.min(#st.rows,st.slice_limit or 5))
    local row_h=height(scale)
    -- Reserve height for both panels, including a header row and margins.
    local fit=math.floor((sh-2*margin-34-(row_h+4))/(row_h+6))
    local visible=math.max(1,math.min(max_visible,fit))
    local wanted=measure(st,scale,visible)
    if wanted>avail-2*padding_x-1 then scale=scale*(avail-2*padding_x-1)/wanted end
    row_h=height(scale)
    fit=math.floor((sh-2*margin-34-(row_h+4))/(row_h+6))
    visible=math.max(1,math.min(max_visible,fit))
    local measured,metrics,prefix=measure(st,scale,visible)
    if measured>avail-2*padding_x-1 then
        scale=scale*(avail-2*padding_x-1)/measured
        row_h=height(scale); measured,metrics,prefix=measure(st,scale,visible)
    end
    assert(visible*(row_h+6)+row_h+34<=sh-2*margin, "menu cannot fit screen height")
    local w=math.max(22,math.ceil(measured+2*padding_x+1))
    local hh=math.max(22,20+row_h)
    local bh=math.max(22,16+visible*(row_h+4)+math.max(0,visible-1)*2)
    local group_w=w+mug_w+gap; local group_h=math.max(hh+bh,mug_h)
    local gx,gy=sw-margin-group_w,sh-margin-group_h
    if centered then gx,gy=(sw-group_w)/2,(sh-group_h)/2
    elseif c.anchor=='top_left' then gx,gy=margin,margin
    elseif c.anchor=='top_right' then gy=margin
    elseif c.anchor=='bottom_left' then gx=margin end
    if c.x~=nil then gx=tonumber(c.x) or gx end
    if c.y~=nil then gy=tonumber(c.y) or gy end
    gx=math.floor(math.max(margin,math.min(sw-margin-group_w,gx)))
    gy=math.floor(math.max(margin,math.min(sh-margin-group_h,gy)))
    local x=gx+mug_w+gap; local y=gy+math.floor((group_h-hh-bh)/2)
    st.layout.visible_rows=visible; Rows.ensure_visible(st)
    return {x=x,y=y,w=w,hh=hh,bh=bh,scale=scale,visible=visible,row_h=row_h,metrics=metrics,prefix=prefix,mug_x=gx,mug_y=gy+math.floor((group_h-mug_h)/2),pad_x=padding_x,pad_y=padding_y}
end
local function remove(st)
    if not st.slice_panels then return end
    for _,id in pairs(st.slice_panels) do
        local ok,err=pcall(Displayer.SlicedSprite.erase,st.player_id,id)
        if not ok then print('[MenuAPI] Panel removal failed: '..tostring(err)) end
    end
    st.slice_panels=nil; st.slice_geometry=nil
end
M.cleanup=remove
local function same(a,b)
    if not a then return false end
    for _,k in ipairs({'x','y','w','hh','bh','scale','visible'}) do if a[k]~=b[k] then return false end end
    return true
end
local function create(st,g)
    remove(st)
    st.slice_panels={}
    st.slice_generation=(st.slice_generation or 0)+1
    for _,name in ipairs({'header','body'}) do
        local id=st.prefix..'_slice_'..st.slice_generation..'_'..name
        st.slice_panels[name]=id
        local c=st.slice_config
        local style=Displayer.Builder.sliceStyle9(c[name..'_texture'] or ROOT..'options-'..name..'.png',c[name..'_animation'] or ROOT..'options-'..name..'.animation')
        local ok,err=Displayer.SlicedSprite.draw9(st.player_id,id,g.x,name=='header' and g.y or g.y+g.hh,g.w,name=='header' and g.hh or g.bh,style,{scale=1.5,z=st.layout.z or 220})
        assert(ok,err or 'failed to create menu panel')
    end
    st.slice_geometry=g
end
function M.draw(st,draw_text,draw_sprite)
    local g=geometry(st)
    if not same(st.slice_geometry,g) then create(st,g) end
    local c=st.slice_config
    local function text(key,value,x,y,tint)
        tint=tint or {r=0,g=0,b=0}
        draw_text(st,key,line(value),math.floor(x+0.5)/2,math.floor(y+0.5)/2,{font='THICK',scale=g.scale,z=(st.layout.z or 220)+1,r=tint.r or 0,g=tint.g or 0,b=tint.b or 0,color_mode=tint.color_mode or 0,opacity=tint.opacity or 255})
    end
    local t=title(st,g.visible)
    text('header',t,g.x+(g.w-width(t,g.scale))/2,g.y+g.pad_y,c.title_tint)
    for slot=1,g.visible do
        local index=st.top_index+slot-1; local row=st.rows[index]
        if row then
            local x=g.x+g.pad_x; local y=g.y+g.hh+g.pad_y+(slot-1)*(g.row_h+6)
            local key='slice_row_'..slot
            local tint=row.tint or (not Rows.selectable(row) and {r=100,g=100,b=100} or c.row_tint)
            if index==st.cursor and Rows.selectable(row) then text(key..'_cursor','>',x,y,tint) end
            local f=field(st,index)
            text(key..'_label',f and f.label or row.text or row.label or row.name or row.id,x+g.prefix,y,tint)
            if f and g.metrics then
                local m=g.metrics
                text(key..'_left','<',x+m.left,y,tint)
                text(key..'_value',f.value,x+m.value+(m.value_w-width(f.value,g.scale))/2,y,tint)
                text(key..'_right','>',x+m.right,y,tint)
            else
                local right=row.right or row.value or row.count
                if right~=nil then text(key..'_right_value',right,g.x+g.w-g.pad_x-width(right,g.scale),y,row.right_tint or tint) end
            end
        end
    end
    local mug=c.mugshot
    if mug then draw_sprite(st,'slice_mug',mug.texture_path,{anim_path=mug.animation_path,anim_state=mug.anim_state or 'IDLE',x=g.mug_x/2,y=g.mug_y/2,z=230,scale=mug.scale or 2}) end
end
return M
