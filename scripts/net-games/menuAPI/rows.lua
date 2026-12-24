local Cells=require("scripts/net-games/menuAPI/cells")
local function copy_table(src)
    local out={}
    for k,v in pairs(src or {}) do out[k]=type(v)=="table" and copy_table(v) or v end
    return out
end

local function normalize_rows(rows)
    local out = {}
    for i, row in ipairs(rows or {}) do
        if type(row) == "table" then
            local copy = copy_table(row)
            copy.id = copy.id or tostring(i)
            out[#out + 1] = copy
        else
            out[#out + 1] = { id = tostring(i), text = tostring(row) }
        end
    end
    return out
end

local function row_selectable(row)
    return type(row) ~= "table" or (row.selectable ~= false and row.enabled ~= false)
end

local function first_selectable(rows)
    for i, row in ipairs(rows or {}) do if row_selectable(row) then return i end end
    return #rows > 0 and 1 or 0
end

local function next_selectable(rows, start, direction)
    if #rows == 0 then return 0 end
    local i = math.max(1, math.min(#rows, start or 1))
    for _ = 1, #rows do
        i = i + direction
        if i < 1 then i = #rows elseif i > #rows then i = 1 end
        if row_selectable(rows[i]) then return i end
    end
    return start
end

-- Browse mode has a real viewport even when no row can be selected.
-- cursor=0 means there is no selectable focus; top_index still scrolls.
local function bounds(st)
    local n=#st.rows
    local visible=math.max(1,math.floor(tonumber(st.layout.visible_rows) or 4))
    return n,visible,math.max(1,n-visible+1)
end
local function first_in_page(st,direction)
    local n,visible=bounds(st)
    local first,last=st.top_index,math.min(n,st.top_index+visible-1)
    if direction<0 then
        for i=last,first,-1 do if row_selectable(st.rows[i]) then return i end end
    else
        for i=first,last do if row_selectable(st.rows[i]) then return i end end
    end
    return 0
end
local function ensure_visible(st)
    local total,visible,max_top=bounds(st)
    if total == 0 then st.cursor, st.top_index = 0, 1; return end
    st.top_index = math.max(1, math.min(max_top, math.floor(tonumber(st.top_index) or 1)))
    if st.scroll_navigation=="browse" then
        local cursor=math.floor(tonumber(st.cursor) or 0)
        if cursor<1 or cursor>total or not row_selectable(st.rows[cursor]) then
            st.cursor=0;return
        end
        st.cursor=cursor
    else
        st.cursor = math.max(1, math.min(total, math.floor(tonumber(st.cursor) or 1)))
    end
    if st.cursor < st.top_index then st.top_index = st.cursor
    elseif st.cursor > st.top_index + visible - 1 then st.top_index = st.cursor - visible + 1 end
end


local function initial(st,requested)
    st.top_index=1;st._browse_initial_focus=nil
    if st.scroll_navigation=="browse" then
        local i=math.floor(tonumber(requested) or 0)
        if i>0 and i<=#st.rows then
            st.cursor=row_selectable(st.rows[i]) and i or 0
            if st.cursor==0 then st.top_index=i end
        else
            -- The actual screen-fit row count is only known during drawing.
            st.cursor=0;st._browse_initial_focus=true
        end
    else st.cursor=tonumber(requested) or first_selectable(st.rows) end
    ensure_visible(st)
end

-- A bookmark describes only row identity and viewport, never input or callbacks.
-- Use row IDs rather than labels or absolute indices for live/reordered lists.
local function capture(st)
    local row=st.rows[st.cursor]
    local top=st.rows[st.top_index]
    local item,column=Cells.focus(st)
    return {cell_id=column and item.id,row_id=row and row.id, cursor=st.cursor, top_id=top and top.id, top_index=st.top_index}
end

local function restore(st,bookmark)
    local n=#st.rows
    local top=math.max(1,math.min(n,tonumber(bookmark.top_index) or 1))
    local cursor=0
    for i,row in ipairs(st.rows) do
        if bookmark.top_id~=nil and row.id==bookmark.top_id then top=i end
        if bookmark.row_id~=nil and row.id==bookmark.row_id and row_selectable(row) then cursor=i end
    end
    local i,j=Cells.find(st,bookmark.cell_id)
    if i then cursor=i;st.cell_column=j end
    -- If the focused item disappeared or became disabled, find the closest
    -- selectable row to its former index. A passive browse page stays passive.
    if cursor==0 and (st.scroll_navigation~="browse" or (bookmark.cursor or 0)>0) and n>0 then
        local old=math.max(1,math.min(n,tonumber(bookmark.cursor) or 1))
        for distance=0,n-1 do
            local after,before=old+distance,old-distance
            if after<=n and row_selectable(st.rows[after]) then cursor=after;break end
            if before>=1 and row_selectable(st.rows[before]) then cursor=before;break end
        end
    end
    st._browse_initial_focus=nil
    st.cursor,st.top_index=cursor,top
    ensure_visible(st)
end

local function layout_ready(st)
    if st._selection_restore then
        local bookmark=st._selection_restore
        st._selection_restore=nil
        restore(st,bookmark)
    end
    if st._browse_initial_focus then
        st._browse_initial_focus=nil
        st.cursor=first_in_page(st,1)
    end
    ensure_visible(st)
end

-- Scroll one physical row when the next selectable item is outside the
-- viewport. Passive rows never acquire focus or run selection callbacks.
-- No wrapping in browse mode: the reader can reach both actual endpoints.
local function browse(st,direction)
    ensure_visible(st)
    local n,visible,max_top=bounds(st)
    if n==0 then return end
    local top=st.top_index
    local bottom=math.min(n,top+visible-1)
    local target
    if st.cursor>0 then
        for i=st.cursor+direction,direction>0 and n or 1,direction do
            if row_selectable(st.rows[i]) then target=i;break end
        end
        if target and target>=top and target<=bottom then st.cursor=target;return end
    end
    local new_top=math.max(1,math.min(max_top,top+direction))
    if new_top==top then
        -- If browsing without focus at a boundary, allow the nearest
        -- visible action to be reached without wrapping the viewport.
        if st.cursor==0 then st.cursor=first_in_page(st,max_top==1 and direction or -direction) end
        return
    end
    st.top_index=new_top
    local new_bottom=math.min(n,new_top+visible-1)
    if st.cursor>0 then
        st.cursor=target and target>=new_top and target<=new_bottom and target or 0
    else
        local entered=direction>0 and new_bottom or new_top
        st.cursor=row_selectable(st.rows[entered]) and entered or 0
    end
end

local function scroll(st,delta)
    ensure_visible(st)
    if st.scroll_navigation~="browse" then return false end
    local n,visible,max_top=bounds(st)
    local top=math.max(1,math.min(max_top,st.top_index+math.floor(tonumber(delta) or 0)))
    if top==st.top_index then return false end
    st.top_index=top
    if st.cursor<top or st.cursor>math.min(n,top+visible-1) then st.cursor=0 end
    return true
end

local function counted(st,row)
    if row.scrollbar_include~=nil then return row.scrollbar_include==true end
    return st.scrollbar_rows~="selectable" or row_selectable(row)
end

-- The viewport always measures real rows. This separate prefix count is
-- only for track visibility, thumb progress/size and the optional counter.
local function scroll_metrics(st,visible)
    visible=math.max(1,math.floor(tonumber(visible) or st.layout.visible_rows or 4))
    local n=#st.rows
    local prefix={[0]=0}
    local first,last,max_window=nil,nil,0
    for i,row in ipairs(st.rows) do
        local include=counted(st,row)
        prefix[i]=prefix[i-1]+(include and 1 or 0)
        if include then first=first or i;last=i end
        max_window=math.max(max_window,prefix[i]-prefix[math.max(0,i-visible)])
    end
    local count=prefix[n]
    local show=n>visible and count>1 and last-first+1>visible
    local limit=show and prefix[math.max(0,last-visible)] or 0
    return {prefix=prefix,count=count,visible=visible,show=show,max_window=max_window,
        viewport_limit=limit,ratio=count>0 and max_window/count or 1}
end

local function scroll_progress(st,metrics)
    local m=metrics
    if not m.show then return 0 end
    if st.scrollbar_position=="viewport" or (st.cursor or 0)<=0 then
        local top=math.max(1,math.min(#st.rows,st.top_index or 1))
        return math.max(0,math.min(1,m.prefix[top-1]/math.max(1,m.viewport_limit)))
    end
    local i=math.max(1,math.min(#st.rows,st.cursor))
    return math.max(0,math.min(1,(m.prefix[i]-1)/math.max(1,m.count-1)))
end

local function counter(st,metrics)
    local m=metrics
    if not m.show then return nil end
    if st.scrollbar_position=="viewport" or (st.cursor or 0)<=0 then
        local top=math.max(1,math.min(#st.rows,st.top_index or 1))
        local last=math.min(#st.rows,top+m.visible-1)
        local a,b=m.prefix[top-1]+1,m.prefix[last]
        if a>b then a=math.max(1,math.min(m.count,b));b=a end
        return a==b and (a.."/"..m.count) or (a.."-"..b.."/"..m.count)
    end
    local i=math.max(1,math.min(#st.rows,st.cursor))
    return math.max(1,m.prefix[i]).."/"..m.count
end

local function append_cancel(rows)
    for _, row in ipairs(rows) do
        if row.id=="cancel" or tostring(row.text or ""):lower():match("^%s*cancel%s*$") then row._auto_cancel=true; return end
    end
    rows[#rows+1]={id="cancel",text="Cancel",_auto_cancel=true}
end
local function adjust(row,delta)
    local a=row.adjust
    if type(a)~="table" then return false end
    if a.kind=="toggle" then row.value=not row.value
    elseif a.kind=="number" then
        local lo,hi=tonumber(a.min) or 0,tonumber(a.max) or 100
        if hi<lo then return false end
        local v=(tonumber(row.value) or lo)+delta*(tonumber(a.step) or 1)
        if a.wrap then if v>hi then v=lo elseif v<lo then v=hi end end
        row.value=math.max(lo,math.min(hi,v))
    elseif a.kind=="choice" and type(a.choices)=="table" and #a.choices>0 then
        local i=1; for index,v in ipairs(a.choices) do if v==row.value then i=index; break end end
        row.value=a.choices[((i-1+delta)%#a.choices)+1]
    else return false end
    return true
end
return {append_cancel=append_cancel,adjust=adjust,normalize=normalize_rows,selectable=row_selectable,
    first=first_selectable,next=next_selectable,ensure_visible=ensure_visible,initial=initial,browse=browse,
    scroll=scroll,layout_ready=layout_ready,capture=capture,restore=restore,first_in_page=first_in_page,scroll_metrics=scroll_metrics,scroll_progress=scroll_progress,counter=counter}
