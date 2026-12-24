-- Managed scalar settings. Player-interface owns input, callers own permissions
-- and publish the completed draft through their game's normal validation path.
local S={}
local function copy(t)
    local out={}
    for k,v in pairs(t or {}) do out[k]=v end
    return out
end

-- Choices are ordered {value=...,label=...} pairs. Preserve false sentinels.
function S.step_choice(choices,current,delta,wrap)
    if #choices==0 or (delta~=1 and delta~=-1) then return false end
    for i,c in ipairs(choices) do
        if c.value==current then
            local j=wrap and ((i-1+delta)%#choices+1) or math.max(1,math.min(#choices,i+delta))
            return j~=i,choices[j].value
        end
    end
    -- A numeric map override can fall between the available presets.
    local first,last=1,#choices
    if delta<0 then first,last=last,first end
    if type(current)=="number" then
        for i=first,last,delta do
            local v=choices[i].value
            if type(v)=="number" and (v-current)*delta>0 then return true,v end
        end
        return true,choices[last].value
    end
    return true,choices[first].value
end

local function display(f,v,draft)
    if f.format then return f.format(v,draft) end
    if f.kind=="choice" then
        for _,c in ipairs(f.choices) do if c.value==v then return c.label end end
    end
    if f.kind=="toggle" then return v and "On" or "Off" end
    return v
end
local function build(spec,draft)
    local fields=spec.fields
    if type(fields)=="function" then fields=fields(draft) end
    local rows,index={},{}
    for _,f in ipairs(fields) do
        assert(f.id and not index[f.id],"settings fields require unique IDs")
        index[f.id]=f
        local row={id=f.id,text=f.text,enabled=f.enabled~=false,selectable=f.kind~="readonly"}
        local value=display(f,draft[f.id],draft)
        if f.kind=="choice" or f.kind=="number" or f.kind=="toggle" then
            row.value=value
            if row.enabled then
                local a={kind=f.kind,reserve=f.reserve,min=f.min,max=f.max}
                if f.kind=="choice" then
                    a.choices={}
                    for i,c in ipairs(f.choices) do a.choices[i]=c.label end
                elseif f.kind=="toggle" then
                    -- The renderer formats native booleans. Custom labels use a choice.
                    if f.format then a.kind="choice";a.choices={f.format(false,draft),f.format(true,draft)}
                    else row.value=draft[f.id]==true end
                end
                row.adjust=a
                if f.kind=="toggle" then row.single_step=true end
            end
        else row.right=value end
        rows[#rows+1]=row
    end
    return rows,index
end

function S.open(Menu,pid,spec,done)
    if Menu.get_state(pid)~=spec.parent then return nil,"Another menu owns input." end
    local draft=copy(spec.initial)
    local rows,index=build(spec,draft)
    local closed,committed,editor=false,nil,nil
    local function valid() return not spec.is_current or spec.is_current() end
    local function current(st)
        if closed or Menu.get_state(pid)~=st then return false end
        if valid() then return true end
        Menu.close(pid,{reason=spec.stale_reason or "stale_settings"})
        return false
    end
    local function refresh(st)
        if current(st) then
            rows,index=build(spec,draft)
            Menu.set_rows(pid,rows,true)
        end
    end
    local function write(st,f,value)
        if not current(st) or index[f.id]~=f or value==nil then return end
        if f.kind=="number" and (type(value)~="number" or value%1~=0 or value<f.min or value>f.max) then return end
        if f.validate and not f.validate(value,draft) then return end
        if draft[f.id]==value then return end
        draft[f.id]=value
        if spec.on_change then spec.on_change(f.id,value,copy(draft)) end
        refresh(st)
    end
    local function dispatch(row,delta,st)
        if not current(st) then return true end
        local f=index[row.id]
        if not f or f.enabled==false or f.kind=="readonly" then return true end
        local key,kind=f.id,f.kind
        local value=draft[key]
        if value==nil and f.seed then value=f.seed(draft) end
        if not delta and (f.edit or (kind=="number" and f.editor_title)) then
            local token={}
            editor=token
            local function finish(result)
                if editor~=token then return end
                editor=nil
                write(st,f,result)
            end
            if f.edit then f.edit(pid,st,value,finish,copy(draft))
            else
                Menu.open_number(pid,{title=f.editor_title,value=value,min=f.min,max=f.max,
                    is_current=valid},finish)
            end
        elseif kind=="choice" then
            local changed,v=S.step_choice(f.choices,value,delta or 1,f.wrap~=false)
            if changed then write(st,f,v) end
        elseif kind=="toggle" then write(st,f,not value)
        elseif delta then
            if kind=="number" then
                local step=f.step or 1
                assert(step>0 and step%1==0,"expected positive integer step")
                local v=value+step*delta
                if f.grid then
                    v=((delta>0 and math.floor(value/step) or math.ceil(value/step))+delta)*step
                end
                write(st,f,math.max(f.min,math.min(f.max,v)))
            end
        elseif kind=="apply" then
            if not spec.validate or spec.validate(copy(draft)) then
                committed=copy(draft)
                Menu.close(pid,{reason="select"})
            end
        elseif kind=="cancel" then Menu.close(pid,{reason="cancel"})
        elseif kind=="reset" then
            for _,id in ipairs(f.keys) do draft[id]=(spec.defaults or {})[id] end
            refresh(st)
        end
        return true
    end
    return Menu.open(pid,{
        type="option_menu",title=spec.title,rows=rows,visible_rows=spec.visible_rows or 4,
        auto_cancel=false,close_on_select=false,input_policy="settings",
        vertical_navigation_priority=true,replace_changed_glyphs=true,
        layout=spec.layout,selection_memory=spec.selection_memory,
        on_horizontal=function(row,_,delta,st) return dispatch(row,delta,st) end,
        on_confirm=function(row,_,st) return dispatch(row,nil,st) end,
        on_close=function(reason)
            if closed then return end
            closed=true
            if done then done(reason=="select" and valid() and committed or nil,reason) end
        end,
    })
end
return S
