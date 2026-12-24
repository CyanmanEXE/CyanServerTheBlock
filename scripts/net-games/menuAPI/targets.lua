-- Presentation only. A caller supplies fresh rows plus opaque target objects.
-- Keep targets outside the renderer so live actor/session graphs are never copied.
local T={}
function T.open(Menu,pid,spec)
    local current,targets,focused,focus_id,ending
    local function same(a,b)
        if spec.same_target then return spec.same_target(a,b) end
        return a==b
    end
    local function build(st)
        local rows,map=spec.candidates()
        local seen,available={},false
        for _,row in ipairs(rows or {}) do
            assert(row.id and not seen[row.id],"target rows need unique, stable IDs")
            seen[row.id]=true
            if row.enabled~=false and row.selectable~=false and row.id~="cancel" then
                assert(map and map[row.id]~=nil,"missing target")
                available=true
            end
        end
        -- Never hand a pending action to the next occupant of a roster slot.
        if st and focus_id and focus_id~="cancel" then
            local found=false
            for _,row in ipairs(rows or {}) do
                if row.id==focus_id and row.enabled~=false and row.selectable~=false then
                    found=map[focus_id]~=nil and same(focused,map[focus_id])
                    break
                end
            end
            if not found then
                ending="target_lost"
                if spec.on_lost then spec.on_lost(focused,st) end
                return nil
            end
        end
        if not available then ending="no_targets";return nil end
        targets=map
        if focus_id then focused=map[focus_id] end
        return rows
    end
    local function preview(row,st)
        if not row or current~=st or not st.view:is_current() then return end
        local target=targets[row.id]
        local changed=focus_id==nil or focused==nil or target==nil or not same(focused,target)
        focus_id,focused=row.id,target
        if changed and spec.on_preview then
            local ok,err=pcall(spec.on_preview,target,row,st)
            if not ok then
                st.view:close("preview_error")
                error(err)
            end
        end
    end
    if spec.is_valid and not spec.is_valid() then return nil,"scope_changed" end
    local rows=build()
    if not rows then return nil,"no_targets" end
    local st,err=Menu.live(pid,{
        type="option_menu",title=spec.title or "Choose target",layout=spec.layout,
        rows=rows,build_rows=build,refresh_interval=spec.refresh_interval or .3,
        parent_session=spec.parent_session,is_valid=spec.is_valid,visible_rows=spec.visible_rows or 4,
        auto_cancel=false,vertical_navigation_priority=true,close_on_select=false,
        on_move=function(_,row,state) preview(row,state) end,
        on_confirm=function(row,_,state)
            if state~=current or not state.view:is_current() or row.id~=focus_id then return true end
            if row.id=="cancel" then state.view:close("cancel")
            elseif spec.on_confirm then
                local keep=spec.on_confirm(focused,row,state)
                if keep~=true then state.view:close("select") end
            end
            return true
        end,
        on_close=function(reason,state)
            if current~=state then return end
            current=nil
            if reason=="cancel" and spec.on_cancel then
                local ok,err=pcall(spec.on_cancel,focused,state)
                if not ok then print("[MenuAPI] Target cancel failed: "..tostring(err)) end
            end
            if spec.on_close then spec.on_close(ending or reason,state,focused) end
        end,
    })
    if not st then return nil,err end
    current=st
    local ok,why=pcall(preview,st.rows[st.cursor],st)
    if not ok or not current or not st.view:is_current() then return nil,why or "preview_closed" end
    return st
end
return T
