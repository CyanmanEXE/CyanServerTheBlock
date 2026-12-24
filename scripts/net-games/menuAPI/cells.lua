-- Pure row packing and focus resolution. No player or activity state.
local C={}
local function enabled(c)
    return c and c.enabled~=false and c.selectable~=false
end
function C.rows(items,opts)
    opts=opts or {}
    local n=opts.columns or 2
    assert(type(n)=="number" and n>=1 and n%1==0,"expected positive column count")
    local rows,seen={},{}
    for i=1,#items,n do
        local row={roster=true,roster_columns=n,cells={},selectable=false,
            scrollbar_include=opts.scrollbar_include}
        for j=i,math.min(i+n-1,#items) do
            local c=items[j]
            assert((type(c.id)=="string" or type(c.id)=="number") and not seen[c.id],"expected unique cell IDs")
            seen[c.id]=true
            row.cells[#row.cells+1]=c
            if opts.interactive and enabled(c) then row.selectable=true end
        end
        row.id=row.cells[1].id
        if opts.legacy then
            -- Preserve existing passive roster consumers without mutating cells.
            local first=row.cells[1]
            for k,v in pairs(first) do if row[k]==nil then row[k]=v end end
            row.second_cell=row.cells[2]
        end
        rows[#rows+1]=row
    end
    return rows
end
function C.focus(st)
    local row=st.rows[st.cursor]
    if not row or not row.cells or not enabled(row) then return row end
    local preferred=st.cell_column or 1
    local best
    for j,c in ipairs(row.cells) do
        if enabled(c) and (not best or math.abs(j-preferred)<math.abs(best-preferred)) then best=j end
    end
    if best then return row.cells[best],best end
end
function C.move(st,delta)
    local _,j=C.focus(st)
    if not j then return false end
    local cells=st.rows[st.cursor].cells
    for k=j+delta,delta>0 and #cells or 1,delta do
        if enabled(cells[k]) then st.cell_column=k;return true end
    end
    return false
end
function C.find(st,id)
    if id==nil then return end
    for i,row in ipairs(st.rows) do
        if row.cells and enabled(row) then
            for j,c in ipairs(row.cells) do
                if c.id==id and enabled(c) then return i,j end
            end
        end
    end
end
return C
