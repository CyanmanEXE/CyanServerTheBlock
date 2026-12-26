-- Controller-first, managed integer editor. No independent input listener
-- or engine text box. All resource ownership belongs to the MenuAPI stack.
local N={}

local function integer(v)
    local n=tonumber(v)
    if n and n==n and n>=0 and n<=999999999 and n==math.floor(n) then return n end
end

-- spec: title, min, max, value, layout, parent_session, is_current, silent.
-- Left/Right selects a digit; Up/Down changes it; A commits; B discards.
-- on_done(value, reason) is called once AFTER the editor's session closes.
function N.open(Menu,pid,spec,on_done)
    spec=spec or {}
    local lo=integer(spec.min==nil and 1 or spec.min)
    local hi=integer(spec.max==nil and 9999 or spec.max)
    if not lo or not hi or lo>hi then return nil,"Invalid integer editor range." end
    local initial=integer(spec.value) or lo
    initial=math.max(lo,math.min(hi,initial))
    local width=#string.format("%d",hi)
    local digits={}
    local formatted=string.format("%0"..width.."d",initial)
    for i=1,width do digits[i]=tonumber(formatted:sub(i,i)) end
    local index=1
    local function value()
        local n=0
        for _,d in ipairs(digits) do n=n*10+d end
        return n
    end
    local function display()
        local parts={}
        for i,d in ipairs(digits) do
            parts[i]=i==index and ("["..d.."]") or (" "..d.." ")
        end
        return table.concat(parts," ")
    end
    local function in_range()
        local n=value()
        return n>=lo and n<=hi
    end
    local help="A: "..(spec.confirm_label or "Save").."  B: Back"
    local function rows()
        return {
            {id="digits",text=display()},
            {id="digit_help",text="Left/Right: Digit",selectable=false},
            {id="value_help",text="Up/Down: Change",selectable=false},
            {id="help",text=in_range() and help or ("Range: "..lo.." - "..hi),selectable=false},
        }
    end
    local layout={anchor="bottom_right",balance_cursor_padding=true,
        width_samples={string.rep("[9] ",width),"Left/Right: Digit","Up/Down: Change",help,"Range: "..lo.." - "..hi}}
    for k,v in pairs(spec.layout or {}) do layout[k]=v end
    local function valid() return not spec.is_current or spec.is_current()==true end
    local committed,finished
    local function change(st,delta,vertical)
        if not valid() then Menu.close(pid,{reason="stale_number_editor"});return true end
        if Menu.get_state(pid)~=st then return true end
        if vertical then digits[index]=(digits[index]-delta)%10
        else index=math.max(1,math.min(width,index+delta)) end
        Menu.set_rows(pid,rows(),true)
        return true
    end
    return Menu.open(pid,{
        type="option_menu",title=spec.title or "Set Number",rows=rows(),layout=layout,
        visible_rows=4,auto_cancel=false,close_on_select=true,
        input_policy="settings",vertical_navigation_priority=true,replace_changed_glyphs=true,
        parent_session=spec.parent_session,silent=spec.silent,hide_ancestors=spec.hide_ancestors,
        on_horizontal=function(_,_,delta,st) return change(st,delta,false) end,
        on_vertical=function(_,_,delta,st) return change(st,delta,true) end,
        on_confirm=function()
            if not valid() then Menu.close(pid,{reason="stale_number_editor"});return true end
            if not in_range() then return true end
            committed=value()
        end,
        on_close=function(reason)
            if finished then return end
            finished=true
            if on_done then
                local result
                if reason=="select" and valid() then result=committed end
                on_done(result,reason)
            end
        end,
    })
end

return N
