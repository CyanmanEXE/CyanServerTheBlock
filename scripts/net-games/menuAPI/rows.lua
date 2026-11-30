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

local function ensure_visible(st)
    local total = #st.rows
    local visible = st.layout.visible_rows or 4
    if total == 0 then st.cursor, st.top_index = 0, 1; return end
    st.cursor = math.max(1, math.min(total, math.floor(tonumber(st.cursor) or 1)))
    local max_top = math.max(1, total - visible + 1)
    st.top_index = math.max(1, math.min(max_top, st.top_index or 1))
    if st.cursor < st.top_index then st.top_index = st.cursor
    elseif st.cursor > st.top_index + visible - 1 then st.top_index = st.cursor - visible + 1 end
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
return {append_cancel=append_cancel,adjust=adjust,normalize=normalize_rows, selectable=row_selectable, first=first_selectable, next=next_selectable, ensure_visible=ensure_visible}
