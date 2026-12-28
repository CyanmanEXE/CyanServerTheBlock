local Cells=require("scripts/net-games/menuAPI/cells")
local Displayer = require("scripts/displayer/displayer")
local TextLayout = require("scripts/displayer/text-layout")
local FontSystem = require("scripts/displayer/font-system")
local UISafe = require("scripts/net-games/ui-safe")
local Rows = require("scripts/net-games/menuAPI/rows")
local Dynamic = require("scripts/net-games/menuAPI/layouts/dynamic")
local Profile = require("scripts/net-games/menuAPI/layouts/profile")
local row_selectable, ensure_visible = Rows.selectable, Rows.ensure_visible
local function copy_table(src)
    local out = {}
    for k,v in pairs(src or {}) do out[k]=type(v)=="table" and copy_table(v) or v end
    return out
end
return function(cfg)
local function sprite_key(st, key) return st.prefix .. "_" .. key end
local function text_key(st, key) return st.prefix .. "_text_" .. key end

-- Same stable-glyph strategy as the Liberation option menu. A render pass
-- declares its desired slots, updates only changed glyphs, then removes extras.
local pending = {}
local glyph_generation = 0
local function erase_glyph(pid, id)
    local ok = pcall(Displayer.Font.eraseGlyph, pid, id)
    if ok then if pending[pid] then pending[pid][id]=nil end; return end
    pending[pid] = pending[pid] or {}
    pending[pid][id] = pending[pid][id] or 3
end
local function retry_cleanup()
    for pid, ids in pairs(pending) do
        if Net.is_player and not Net.is_player(pid) then pending[pid]=nil
        else
            for id, count in pairs(ids) do
                if pcall(Displayer.Font.eraseGlyph,pid,id) then ids[id]=nil
                elseif count <= 1 then ids[id]=nil; print("[MenuAPI] Glyph removal failed: "..id)
                else ids[id]=count-1 end
            end
            if not next(ids) then pending[pid]=nil end
        end
    end
end
local function same_values(a, b)
    if not a or not b then return false end
    for k,v in pairs(a) do if b[k] ~= v then return false end end
    for k,v in pairs(b) do if a[k] ~= v then return false end end
    return true
end

local function draw_text(st, key, text, x, y, options)
    st.seen_text[key] = true
    local opts = options or {}
    local font = opts.font or "THICK"
    local scale = tonumber(opts.scale) or 2
    if scale <= 0 then scale = 2 end
    local style = {scale=scale, z=opts.z or 100, r=opts.r or 255,
        g=opts.g or 255, b=opts.b or 255, opacity=opts.opacity or 255,
        a=opts.a or 255, ro=opts.ro or 0, color_mode=opts.color_mode or 0}
    text = tostring(text or "")
    local slot = st.text_slots[key]
    if not slot then slot = {glyphs={}}; st.text_slots[key] = slot end
    if not slot.incomplete and slot.text == text and slot.x == x and slot.y == y
        and slot.font == font and same_values(slot.style, style) then return end
    local layout = TextLayout.layout(text, {x=x, y=y, font=font, scale=scale})
    local seen = {}
    local incomplete = false
    for _, glyph in ipairs(layout.flat_glyphs) do
        if glyph.page == 1 and FontSystem:getGlyphState(font, glyph.char) then
            local index = glyph.visible_index
            local id = text_key(st, key) .. "_" .. tostring(index)
            local props = copy_table(style)
            props.char, props.x, props.y = glyph.char, glyph.x, glyph.y
            local old = slot.glyphs[index]
            if pending[st.player_id] then pending[st.player_id][id]=nil end
            seen[index] = true
            if old and (old.font ~= font or (st.replace_changed_glyphs and not same_values(old.props, props))) then
                erase_glyph(st.player_id, old.id)
                slot.glyphs[index] = nil; old = nil
            end
            if not old then
                if st.replace_changed_glyphs then
                    glyph_generation = glyph_generation + 1
                    id = id .. "_g" .. tostring(glyph_generation)
                end
                local draw_opts = copy_table(style); draw_opts.instance_id = id
                -- Track attempted IDs before sending so partial failures can be cleaned.
                slot.glyphs[index] = {id=id, font=font, props=nil}
                if Displayer.Font.drawGlyph(st.player_id, font, glyph.char, glyph.x, glyph.y, draw_opts) == id then
                    slot.glyphs[index].props = props
                    if pending[st.player_id] then pending[st.player_id][id]=nil end
                else
                    slot.glyphs[index] = nil; incomplete = true
                end
            elseif not same_values(old.props, props) then
                Displayer.Font.updateGlyph(st.player_id, id, copy_table(props))
                old.props = props
            end
        end
    end
    for index, old in pairs(slot.glyphs) do
        if not seen[index] then
            erase_glyph(st.player_id, old.id)
            slot.glyphs[index] = nil
        end
    end
    slot.text, slot.x, slot.y, slot.font, slot.style = text, x, y, font, style
    slot.incomplete = incomplete
end

local function erase_text(st, key)
    local slot = st.text_slots[key]
    if not slot then return end
    for _, glyph in pairs(slot.glyphs) do
        erase_glyph(st.player_id, glyph.id)
    end
    st.text_slots[key] = nil
end

local function draw_sprite(st, key, texture, options)
    st.seen_sprites[key] = true
    st.sprite_slots[key] = true
    if not UISafe.draw(st.player_id, sprite_key(st, key), texture, options) then
        -- A missing replacement asset must not leave an obsolete icon visible.
        UISafe.erase(st.player_id, sprite_key(st, key))
    end
end

local function tint_options(tint, extra)
    tint = tint or {}
    local opts = {
        font = "THICK", scale = 1.5, z = 225,
        r = tint.r or 255, g = tint.g or 255, b = tint.b or 255,
        opacity = tint.opacity or 255, a = tint.a or 255,
        color_mode = tint.color_mode or 0,
    }
    for k, v in pairs(extra or {}) do opts[k] = v end
    return opts
end

local function draw_background(st)
    local L = st.layout
    draw_sprite(st, "bg", L.texture, {
        anim_path = L.anim, anim_state = L.anim_state,
        x = L.x, y = L.y, z = L.z, scale = L.scale,
        r = st.bg_tint and st.bg_tint.r or 255,
        g = st.bg_tint and st.bg_tint.g or 255,
        b = st.bg_tint and st.bg_tint.b or 255,
        opacity = st.bg_tint and st.bg_tint.opacity or 255,
        color_mode = st.bg_tint and st.bg_tint.color_mode or 0,
    })
end

local function draw_title(st)
    local L = st.scroll_render_layout or st.layout
    local h=L.list_header
    if h and L.summary_y then
        local z=(L.z or 220)+5
        local width=L._panel_width
        local function centered(key,text,x,y,font,scale,tint)
            draw_text(st,key,text,L.x+x-Dynamic.measure(text,font,scale)/2,L.y+y,
                tint_options(tint,{font=font,scale=scale,z=z}))
        end
        local label=h.label
        if st.title~=h.tabs[h.index] then label=st.title end
        for i,name in ipairs(h.tabs) do
            local selected=i==h.index
            centered("tab_"..i,selected and ("> "..name.." <") or name,
                width*(i-.5)/2,L.title_y,L.title_font,L.title_scale,
                selected and (h.active_tint or st.highlight_tint) or st.title_tint)
        end
        if h.detail then
            local left=L.summary_pad+Dynamic.measure(label,L.row_font,L.row_scale)
            local right=width-L.summary_pad-Dynamic.measure(h.value,L.row_font,L.row_scale)
            centered("summary_detail",h.detail,(left+right)/2,L.summary_y,L.right_font,L.right_scale,st.right_tint)
        end
        local opts=tint_options(st.title_tint,{font=L.row_font,scale=L.row_scale,z=z})
        draw_text(st,"summary_label",label,L.x+L.summary_pad,L.y+L.summary_y,opts)
        draw_text(st,"summary_value",h.value,L.x+width-L.summary_pad-Dynamic.measure(h.value,L.row_font,L.row_scale),
            L.y+L.summary_y,tint_options(h.active_tint or st.highlight_tint,{font=L.row_font,scale=L.row_scale,z=z}))
        local dash=Dynamic.measure("-",L.row_font,1)
        local n=math.min(80,math.floor((width-2*L.summary_pad)/math.max(1,dash)))
        centered("summary_divider",string.rep("-",n),width/2,L.row_y-6,L.row_font,1,st.right_tint)
        return
    end
    draw_text(st, "title", L._scroll_dynamic and L.title_text or st.title or "Menu", L.x + (L.title_x or 0), L.y + (L.title_y or 0),
        tint_options(st.title_tint, { font=L.title_font, scale=L.title_scale, z=(L.z or 220)+5 }))
end

-- Selected text always receives a highlight, even if the row did not
-- author its own. Portraits and status sprites retain their own colors.
local function row_colors(st,row,selected)
    local selectable=row_selectable(row)
    local base=row.tint or (selectable and st.row_tint or cfg.disabled_tint)
    local highlight
    if selectable and selected then
        local requested=row.highlight_tint
        if requested==nil then requested=st.highlight_tint end
        if type(requested)=="table" then highlight=requested end
    end
    local right_highlight=row.right_highlight_tint
    if right_highlight==nil then right_highlight=highlight end
    return highlight or base, type(right_highlight)=="table" and highlight and right_highlight or nil,base
end

local function draw_status(st,L,row,key,icons,left,y,glyph_height)
    for i,item in ipairs(icons) do
        local icon=item.icon
        local available=icon.enabled~=false and row_selectable(row)
        local color=available and (icon.tint or cfg.highlight_tint) or (icon.disabled_tint or cfg.disabled_tint)
        color=color or {}
        draw_sprite(st,key.."_"..i,icon.texture_path,{
            anim_path=icon.animation_path,anim_state=icon.anim_state,
            x=left+item.x,
            y=y+(glyph_height-item.h)/2,
            z=(L.z or 220)+7,scale=item.scale,
            r=color.r or 255,g=color.g or 255,b=color.b or 255,
            opacity=color.opacity or 255,a=color.a or 255,
            -- Mode 2 recolors the underlying art rather than merely
            -- multiplying its already-dark pixels by the text tint.
            color_mode=icon.color_mode or 2,
        })
    end
end

local function clip(label,font,scale,limit)
    label=Dynamic.line(label)
    if Dynamic.measure(label,font,scale)<=limit then return label end
    local suffix=label:sub(-2)==' *' and '... *' or '...'
    if Dynamic.measure(suffix,font,scale)>limit then return '' end
    while #label>0 and Dynamic.measure(label..suffix,font,scale)>limit do
        label=label:gsub('[\128-\191]*$',''):sub(1,-2)
    end
    return label..suffix
end

local function cell_width(L,row)
    return ((L._panel_width or L.fixed_width or 180)-(L._list_inset or 0))/(row.roster_columns or 1)
end

local function draw_cells(st,L,row,slot,y,selected)
    local width=cell_width(L,row)
    local _,column=Cells.focus(st)
    local fit=L._fit or 1
    for j,c in ipairs(row.cells or {row,row.second_cell}) do
        local key='roster_'..slot..'_'..j
        local x=L.x+(L._list_inset or 0)+(j-1)*width
        local font,scale=c.font or L.row_font,c.scale and c.scale*fit or L.row_scale
        local h=Dynamic.text_height(font,scale)
        local tint,right_highlight,base=row_colors(st,c,selected and column==j)
        local left=x+math.max(L.row_x or 13,c.text_x or 0)
        local edge=x+width-5
        if c.icon_texture then
            local ix=x+math.max(L.row_x or 13,c.icon_x or 0)
            local size=c.icon_scale or 0.5
            local last=ix+(c.icon_width or 40)*size/2
            if last<=edge then
                draw_sprite(st,key,c.icon_texture,tint_options(c.icon_tint,{
                    anim_path=c.icon_anim,anim_state=c.icon_state,x=ix,
                    y=y+(c.icon_y_offset or 0),z=(L.z or 220)+7,scale=size}))
                left=math.max(left,last+2)
            end
        end
        local icons,w=Dynamic.trailing_metrics(c,fit)
        if w>0 and w<=edge-left then
            draw_status(st,L,c,key..'_status',icons,edge-w,y,h)
            edge=edge-w-3
        end
        if c.right~=nil then
            local value=clip(c.right,font,scale,edge-left)
            if value~='' then
                edge=edge-Dynamic.measure(value,font,scale)
                draw_text(st,key..'_right',value,edge,y,tint_options(right_highlight or c.right_tint or base,
                    {font=font,scale=scale,z=(L.z or 220)+5}))
                edge=edge-3
            end
        end
        local text=clip(c.text or c.id,font,scale,edge-left)
        if text~='' then draw_text(st,key,text,left,y,tint_options(tint,{font=font,scale=scale,z=(L.z or 220)+5})) end
    end
end

local function draw_rows(st)
    local L = st.scroll_render_layout or st.layout
    local visible = L.visible_rows or 4
    for slot = 1, visible do
        local index = (st.top_index or 1) + slot - 1
        local row = st.rows[index]
        if row then
            local y = L.y + (L.row_y or 0) + (slot - 1) * (L.row_advance or 13)
            if row.roster then
                draw_cells(st,L,row,slot,y,index==st.cursor)
            else
            local text_x = L.x + (row.text_x or L.row_x or 0)
            if row.icon_texture then
                draw_sprite(st, "row_icon_" .. slot, row.icon_texture, {
                    anim_path = row.icon_anim, anim_state = row.icon_state,
                    x = L.x + (L._list_inset or 0) + (row.icon_x or L.row_icon_x or L.row_x or 0),
                    y = y + (row.icon_y_offset or L.row_icon_y_offset or 0),
                    z = row.icon_z or ((L.z or 220) + 7),
                    scale = row.icon_scale or L.row_icon_scale or 1,
                    r = row.icon_tint and row.icon_tint.r or 255,
                    g = row.icon_tint and row.icon_tint.g or 255,
                    b = row.icon_tint and row.icon_tint.b or 255,
                    opacity = row.icon_tint and row.icon_tint.opacity or 255,
                    color_mode = row.icon_tint and row.icon_tint.color_mode or 0,
                })
                text_x = L.x + (row.text_x or L.row_icon_text_x or L.row_x or 0)
            end

            local tint,right_highlight,base_tint=row_colors(st,row,index==st.cursor)
            if L._scroll_dynamic then text_x=L.x+Dynamic.row_x(L,row) end
            local field=L._scroll_dynamic and Dynamic.field(st,index)
            local label=field and field.label or row.text or row.label or row.name or row.id or ""
            if L._scroll_dynamic then label=Dynamic.line(label) end
            draw_text(st, "row_" .. slot, label, text_x, y,
                tint_options(tint, { font=row.font or L.row_font, scale=row.scale and row.scale*(L._fit or 1) or L.row_scale, z=row.z or ((L.z or 220)+5) }))

            if L._scroll_dynamic and row.trailing_icons then
                local icons,width=Dynamic.trailing_metrics(row,L._fit)
                local h=Dynamic.text_height(row.font or L.row_font,row.scale and row.scale*(L._fit or 1) or L.row_scale)
                draw_status(st,L,row,"row_status_"..slot,icons,L.x+L.trailing_right-width,y,h)
            end
            if L.middle_x and row.middle then
                draw_text(st,"middle_"..slot,Dynamic.line(row.middle),L.x+L.middle_x,y,
                    tint_options(right_highlight or st.right_tint,{font=L.right_font,scale=L.right_scale,z=(L.z or 220)+5}))
            end
            local right = row.right
            if right == nil then right = row.value end
            if right == nil then right = row.count end
            if field and L.adjust_fields then
                local m=L.adjust_fields
                local font=row.right_font or L.right_font
                local scale=row.right_scale and row.right_scale*(L._fit or 1) or L.right_scale
                local opts=tint_options(right_highlight or row.right_tint or base_tint,{font=font,scale=scale,z=(L.z or 220)+5})
                local value=Dynamic.line(field.value)
                draw_text(st,"slice_row_"..slot.."_left","<",L.x+m.left,y,opts)
                draw_text(st,"slice_row_"..slot.."_value",value,L.x+m.value+(m.value_w-Dynamic.measure(value,font,scale))/2,y,opts)
                draw_text(st,"slice_row_"..slot.."_right",">",L.x+m.right,y,opts)
            elseif right ~= nil and L.right_x then
                local font=row.right_font or L.right_font
                local scale=row.right_scale and row.right_scale*(L._fit or 1) or L.right_scale
                local value=L._scroll_dynamic and Dynamic.line(right) or tostring(right)
                local x=L.right_x
                if L._scroll_dynamic and L.right_align then
                    x=L.trailing_right-Dynamic.measure(value,font,scale)
                end
                if row.right_parts then
                    local prefix=""
                    for n,part in ipairs(row.right_parts) do
                        local part_x=L.x+x+Dynamic.measure(prefix,font,scale)
                        draw_text(st,"right_part_"..slot.."_"..n,part.text,part_x,y,
                            tint_options(part.tint or st.right_tint,{font=font,scale=scale,z=(L.z or 220)+5}))
                        prefix=prefix..part.text
                    end
                else
                    draw_text(st,"right_"..slot,value,L.x+x,y,
                    tint_options(right_highlight or row.right_tint or st.right_tint,{font=font,scale=scale,z=(L.z or 220)+5}))
                end
            end
            end
        end
    end
end

local function draw_cursor(st)
    local L = st.scroll_render_layout or st.layout
    if st.cursor <= 0 or not row_selectable(st.rows[st.cursor]) then
        return
    end
    local slot = st.cursor - st.top_index + 1
    if slot < 1 or slot > (L.visible_rows or 4) then return end
    local item,column=Cells.focus(st)
    local offset=column and (column-1)*cell_width(L,st.rows[st.cursor]) or 0
    if L.text_cursor and L._scroll_dynamic then
        draw_text(st,"cursor_text",">",L.x+offset+L.text_cursor_x,L.y+L.row_y+(slot-1)*L.row_advance,
            tint_options(row_colors(st,item,true),{font=L.row_font,scale=L.row_scale,z=(L.z or 220)+6}))
        return
    end
    if not L.cursor_texture then return end
    draw_sprite(st, "cursor", L.cursor_texture, {
        anim_path = L.cursor_anim, anim_state = L.cursor_state,
        x = L.x + offset + (L.cursor_x or 0),
        y = L.y + (L.row_y or 0) + (slot - 1) * (L.row_advance or 13) + (L.cursor_y_offset or 0),
        z = (L.z or 220) + 6, scale = L.cursor_scale or 2,
    })
end

local function draw_scroll(st)
    local L = st.scroll_render_layout or st.layout
    local metrics=Rows.scroll_metrics(st,L.visible_rows)
    if L.scrollbar==false or not L.scroll_texture or not metrics.show
        or (L._scroll_dynamic and not st.scrollable) then
        return
    end
    local t=Rows.scroll_progress(st,metrics)
    local top=L.scroll_top_y or 0
    local thumb_h=L.scroll_h or 0
    local sy=L.scroll_sy
    if not L._scroll_dynamic and st.scrollbar_thumb=="proportional" then
        local channel=math.max(0,(L.scroll_bottom_y or top)-top)
        if channel>0 then
            thumb_h=math.max(math.min(channel,4),math.min(math.max(0,channel-.5),channel*metrics.ratio))
            sy=thumb_h*2/13
        end
    end
    local bottom=math.max(top,(L.scroll_bottom_y or top)-thumb_h)
    draw_sprite(st,"scroll",L.scroll_texture,{
        anim_path=L.scroll_anim,anim_state=L.scroll_state,
        x=L.x+(L.scroll_x or 0),y=L.y+top+(bottom-top)*t,
        z=(L.z or 220)+6,scale=L.scroll_scale or 2,sy=sy,
    })
end

local function draw_profile(st)
    local p=st.profile or {}
    local g=Profile.draw(st)
    local z=g.layout.z
    if g.mug then
        draw_sprite(st,"profile_mug",p.mug_texture,{
            anim_path=p.mug_anim,anim_state=p.mug_state or "UI",
            x=g.mug.x,y=g.mug.y,z=z+7,sx=g.mug.sx,sy=g.mug.sy,
        })
    end
    draw_text(st,"profile_title",g.title,g.title_x,g.title_y,
        tint_options(p.title_tint or st.title_tint,{font=g.title_font,scale=g.title_scale,z=z+9}))
    for slot=1,g.visible do
        local v=g.lines[st.profile_offset+slot-1]
        draw_text(st,"profile_line_"..slot,v.text,g.text_x,g.text_y+(slot-1)*g.advance,
            tint_options(v.tint or p.tint or st.row_tint,{font=g.font,scale=g.textscale,z=z+8}))
    end
    if g.track and g.max_offset>1 then
        local L=g.layout
        local t=(st.profile_offset-1)/(g.max_offset-1)
        local top=L.scroll_top_y
        local bottom=math.max(top,L.scroll_bottom_y-L.scroll_h)
        draw_sprite(st,"profile_scroll",p.scroll_texture or st.layout.profile_scroll_texture or "/server/assets/ui/menuAPI/scroll.png",{
            x=g.x+L.scroll_x,y=g.y+top+(bottom-top)*t,z=z+6,scale=L.scroll_scale,
        })
    end
end

local function draw_confirm(st)
    local L = st.scroll_render_layout or st.layout
    if not st.plain_panels then draw_background(st) end
    draw_title(st)
    for i = 1, st.plain_panels and #st.lines or 3 do
        local line = st.lines and st.lines[i]
        if line then
            draw_text(st, "line_"..i, L._scroll_dynamic and Dynamic.line(line) or line, L.x+(L.line_x or 0), L.y+(L.line_y or 0)+(i-1)*(L.line_advance or 13),
                tint_options(st.row_tint, {font=L.line_font, scale=L.line_scale, z=(L.z or 220)+5}))
        end
    end
    local yes_text, no_text = st.yes_text or "Yes", st.no_text or "No"
    if st.plain_panels then yes_text, no_text = Dynamic.line(yes_text), Dynamic.line(no_text) end
    local yes_tint = st.choice == 1 and st.title_tint or st.row_tint
    local no_tint = st.choice == 2 and st.title_tint or st.row_tint
    draw_text(st, "choice_yes", (st.choice==1 and "> " or "  ") .. yes_text, L.x+(L.yes_x or 0), L.y+(L.choice_y or 0),
        tint_options(yes_tint, {font=L.line_font, scale=L.choice_scale, z=(L.z or 220)+5}))
    draw_text(st, "choice_no", (st.choice==2 and "> " or "  ") .. no_text, L.x+(L.no_x or 0), L.y+(L.choice_y or 0),
        tint_options(no_tint, {font=L.line_font, scale=L.choice_scale, z=(L.z or 220)+5}))
end

local function full_draw(st)
    if st._disposed then return end
    st.seen_text, st.seen_sprites = {}, {}
    if st.type == 4 then
        if st.plain_panels then Dynamic.draw(st) end
        draw_confirm(st)
    else
        if st.type == 5 and not st.inline_profile then draw_profile(st) end
        if st.scrollable or st.plain_panels then
            Dynamic.draw(st,st.inline_profile and Profile.inline_mug(st) or nil)
        else draw_background(st) end
        if st.inline_profile then
            local g=st.scroll_geometry
            Profile.draw_inline(st,g)
            if g.mug then
                local p=st.profile
                draw_sprite(st,'profile_mug',p.mug_texture,{anim_path=p.mug_anim,anim_state=p.mug_state or 'UI',
                    x=g.mug.x,y=g.mug.y,z=(g.layout.z or 220)+7,sx=g.mug.sx,sy=g.mug.sy})
            end
        end
        Rows.layout_ready(st)
        draw_title(st)
        draw_rows(st)
        if st.type~=2 then draw_cursor(st); draw_scroll(st) end
    end
    local L=st.scroll_render_layout
    if L and L.mugshot and not st.inline_profile then
        local mug=L.mugshot
        draw_sprite(st,'slice_mug',mug.texture_path,{anim_path=mug.animation_path,anim_state=mug.anim_state or 'IDLE',x=L.mugshot_x,y=L.mugshot_y,z=(L.z or 220)+10,scale=mug.scale or 2})
    end
    for key in pairs(st.text_slots) do
        if not st.seen_text[key] then erase_text(st, key) end
    end
    for key in pairs(st.sprite_slots) do
        if not st.seen_sprites[key] then
            UISafe.erase(st.player_id, sprite_key(st, key))
            st.sprite_slots[key] = nil
        end
    end
    st.dirty = false
    for _, slot in pairs(st.text_slots) do if slot.incomplete then st.dirty=true; break end end
end

local function cleanup(st)
    if not st then return end
    if st.scrollable or st.plain_panels then Dynamic.cleanup(st) end
    if st.type==5 then Profile.cleanup(st) end
    for key in pairs(st.text_slots) do erase_text(st, key) end
    for key in pairs(st.sprite_slots) do
        pcall(UISafe.erase, st.player_id, sprite_key(st, key))
        st.sprite_slots[key] = nil
    end
end


return {draw=full_draw, cleanup=cleanup, retry=retry_cleanup}
end
