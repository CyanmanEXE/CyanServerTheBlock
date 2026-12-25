-- A dialogue-backed MenuAPI list. The dialogue retains the textbox and
-- portrait throughout confirmation. MenuAPI owns the only list input session.
local Catalog={}
local root="/server/assets/net-games/ui/catalog"
local function style(parts,orientation)
    return {texture_path=root..".png",anim_path=root..".animation",parts=parts,orientation=orientation}
end
local function nine(prefix)
    local p={}
    for i,key in ipairs({"top_left","top","top_right","left","center","right","bottom_left","bottom","bottom_right"}) do
        p[key]=prefix..(i-1)
    end
    return style(p)
end
local shell,inset=nine("FRAME"),nine("INNER")
local strip=style({{state="FILL0",stretch=true},{state="FILL1",stretch=true},{state="FILL2",stretch=true}})
local track=style({"FILL0","FILL1",{state="FILL2",stretch=true},"FILL3","FILL4"},"vertical")
-- Sizes relative to the original 238x95 OPEN frames.
local keys={{55/238,33/95},{133/238,53/95},{190/238,81/95},{1,1}}
local white={240,248,240}
local function tint(rgb,z,s)
    return {r=rgb[1],g=rgb[2],b=rgb[3],a=rgb[4] or 255,opacity=rgb[4] or 255,color_mode=2,z=z,scale=s}
end
function Catalog.prepare(opts)
    local c=opts.catalog or {}
    local L={}
    for k,v in pairs(opts.layout or {}) do L[k]=v end
    local side=c.preview_side or "right"
    assert(side=="left" or side=="right","preview_side must be left or right")
    local w=math.max(180,math.min(238,math.floor(tonumber(c.width) or 238)))
    local rows=math.max(1,math.min(8,math.floor(tonumber(c.visible_rows or L.visible_rows) or 5)))
    -- Keep the 56x48 card at native proportions even for short lists.
    local h=math.max(95,rows*14+25,math.min(137,math.floor(tonumber(c.height) or 95)))
    local s=math.max(1,math.min(2,tonumber(c.scale or L.scale) or 2,190/h))
    local left=side=="left"
    local list=left and 87 or 3
    L.scale,L.visible_rows,L.row_height=s,rows,14
    L.scale_screen_offsets=true
    L.padding_x,L.padding_y=2*(list+21),4
    L.cursor_offset_x,L.cursor_offset_y=2*(list+5),4
    L.highlight_inset_x,L.highlight_inset_y=2*(list+3),3
    L.scrollbar_x,L.scrollbar_y,L.scrollbar_h=2*(w-12),12,2*(h-28)
    L.monies_label_enabled,L.monies_amount_enabled=true,true
    L.monies_label_text=c.label or L.monies_label_text or "MONIES"
    L.monies_amount_text=tostring(c.amount or L.monies_amount_text or "0$")
    L.monies_label_font,L.monies_amount_font="WIDE","THIN"
    L.shop_item_enabled,L.shop_item_swap_exit,L.shop_item_intro_enabled=true,true,true
    L.shop_item_w,L.shop_exit_w,L.shop_item_h,L.shop_exit_h=56,56,48,48
    L.shop_columns_enabled=true
    L.shop_price_col_x,L.shop_price_width=w-161,32
    opts.layout=L
    local f=c.frame or L.frame
    if f then f={r=f.r or 255,g=f.g or 255,b=f.b or 255} end
    local base=f and {f.r,f.g,f.b} or {72,184,240}
    return {side=side,width=w,height=h,scale=s,list=list,list_w=w-101,
        base=base,edge=c.edge or (f and {math.floor(f.r*.25),math.floor(f.g*.55),math.floor(f.b*.7)} or {8,104,192}),
        dark=c.inset or (f and {math.floor(f.r*.14),math.floor(f.g*.28),math.floor(f.b*.48)} or {3,43,143}),
        ids={},slice=require("scripts/displayer/sliced-sprite")}
end

function Catalog.origin(c,x,y)
    local w,h=c.width*c.scale,c.height*c.scale
    return math.floor(math.max(0,math.min(480-w,x+(476-w)/2))+.5),
           math.floor(math.max(0,math.min(320-h,y+190-h))+.5)
end
local function draw(o,name,kind,b,style,rgb,z,scale)
    local c=o.catalog
    local id=o.draw.menu_bg.."_"..name
    c.ids[id]=true
    assert(c.slice[kind](o.player_id,id,b.x,b.y,b.w,b.h,style,tint(rgb,o.layout.z+z,scale)))
end
function Catalog.clear(o,all)
    local c=o.catalog
    for id in pairs(c.ids) do
        if all or (id~=o.draw.menu_bg.."_shell" and id~=o.draw.menu_bg.."_base") then
            c.slice.erase(o.player_id,id)
            c.ids[id]=nil
        end
    end
    c.highlight=nil
    if all then c.key=nil end
end
function Catalog.window(o,t,reverse)
    local c=o.catalog
    local s=c.scale
    local x,y=o:menu_origin()
    local box={x=x,y=y,w=c.width*s,h=c.height*s}
    local b,i=c.slice.windowFrame(box,"bottom_right",keys,t,.04,reverse)
    local key=(reverse and "close" or "open")..i
    if c.key==key then return end
    c.key=key
    if reverse and i==4 then Catalog.clear(o,false) end
    local k=math.min(s,b.h/32,b.w/80)
    local body={x=b.x,y=b.y,w=b.w,h=b.h-math.floor(16*k)}
    draw(o,"shell","draw9",body,shell,c.edge,0,k)
    draw(o,"base","draw9",c.slice.attach(body,"center",body.w-2*k,body.h-2*k),shell,c.base,1,k)
    local lw=math.floor(c.list_w*b.w/box.w+.5)
    local ph=body.h-6*k
    local left=c.side=="left"
    local list=c.slice.attach(body,"left",lw,ph,(left and b.w-lw-14*k or 3*k),0)
    draw(o,"list","draw9",list,inset,white,2,k)
    local pw=math.max(4,b.w-lw-22*k)
    local preview=c.slice.attach(body,"left",pw,ph,left and 3*k or lw+8*k,0)
    local labelH=math.min(15*k,ph*.33)
    local cap=math.min(k,pw/10,labelH/10)
    draw(o,"currency","draw9",c.slice.attach(preview,"top",pw,labelH,0,math.min(6*k,ph*.08)),inset,c.dark,2,cap)
    local card=c.slice.attach(preview,"bottom",math.min(56*s,pw*.76),math.min(48*s,ph*.60),0,-k)
    if i==4 then card=c.slice.attach(preview,"bottom",56*s,48*s,0,-s) end
    draw(o,"card","draw3",card,strip,c.dark,2,k)
    if not reverse and i==4 then
        local attach=c.slice.attach
        c.card=card
        c.panel=preview
        for j=1,o.layout.visible_rows do
            draw(o,"row"..j,"draw3",attach(list,"top",(c.list_w-6)*s,13*s,0,(2+14*(j-1))*s),
                strip,j%2==1 and {220,227,220} or {228,235,228},3,s)
        end
        if #o.options>o.layout.visible_rows then
            draw(o,"track","draw5",attach(body,"top_right",2*s,(c.height-28)*s,-7*s,6*s),track,c.dark,2,s)
            draw(o,"tail","draw3",attach(body,"bottom_right",3*s,17*s,-5*s,16*s),strip,c.base,1,s)
        end
    end
end
function Catalog.highlight(o,x,y)
    local c=o.catalog
    if c.highlight==y then return end
    draw(o,"highlight","draw3",{x=x,y=y,w=(c.list_w-6)*c.scale,h=13*c.scale},strip,{104,216,248,41},4,c.scale)
    c.highlight=y
end
-- Adapter for MenuAPI's managed stack and guarded list navigation.
function Catalog.begin(pid,opts,c)
    local api=require("scripts/net-games/menuAPI/main")
    function c:ready()
        local o=self.instance
        return o and o:menu_overlays_visible() and not o.menu_bg_open_playing
            and not o.menu_bg_needs_open and not o.pending_close
    end
    function c:sync(st)
        local o=self.instance
        if not o or o.pending_close then return end
        if o.options~=st.rows then
            local exit=o.options[o.exit_index]
            o.options=st.rows
            o.exit_index=#st.rows
            for i,row in ipairs(st.rows) do
                if exit and row.id==exit.id then o.exit_index=i end
            end
            self.hidden=true
            Catalog.clear(o,true)
        end
        if o.selection_index~=st.cursor then o:restart_shop_item_intro() end
        o.selection_index,o.scroll_top_index=st.cursor,st.top_index
        if self.hidden then
            self.hidden=false
            Catalog.window(o,.16,false)
        end
        o:render_menu_contents(true)
    end
    function c:clear(st)
        if self.instance and not st._disposed then
            self.hidden=true
            self.instance:hide_catalog()
        end
    end
    local st,err=api.open(pid,{
        type="scroll_list",rows=opts.options,visible_rows=opts.layout.visible_rows,
        cursor=opts.default_index,parent_session=opts.parent_session,
        hide_on_suspend=false,close_on_select=false,_catalog=c,
        on_confirm=function(_,_,state)
            if c:ready() then c:sync(state); c.instance:select_current() end
            return true
        end,
        on_cancel=function(state)
            if c:ready() then
                local o=c.instance
                o:do_cancel()
                state.cursor,state.top_index=o.selection_index,o.scroll_top_index
            end
            return true
        end,
    })
    if not st then return nil,err end
    c.state=st
    return st.control_session
end
return Catalog
