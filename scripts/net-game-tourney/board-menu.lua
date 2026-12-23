-- Live tournament board menu; registration remains owned by TournamentManager.
local M={}
local Menu=require('scripts/net-games/menuAPI/main')
local sessions={}
local elapsed=0
local function signature(rows)
    local out={tostring(rows.title)}
    for _,r in ipairs(rows) do
        for _,k in ipairs({'id','text','right','value','enabled','selectable','scrollbar_include','roster_columns','icon_texture','icon_anim'}) do
            local v=tostring(r[k]); out[#out+1]=#v..':'..v
        end
        out[#out+1]=tostring(r.adjust and r.adjust.kind)
        local function color(cell)
            for _,field in ipairs({'tint','highlight_tint','right_tint'}) do
                local c=cell[field] or {}
                for _,k in ipairs({'r','g','b','opacity','color_mode'}) do out[#out+1]=tostring(c[k]) end
            end
        end
        color(r)
        if r.second_cell then
            color(r.second_cell)
            for _,k in ipairs({'id','text','icon_texture','icon_anim'}) do
                local v=tostring(r.second_cell[k]); out[#out+1]=#v..':'..v
            end
        end
    end
    return table.concat(out,'|')
end
Net:on('tick',function(e)
    elapsed=elapsed+(tonumber(e.delta_time) or 0)
    if elapsed<0.2 then return end
    elapsed=0
    for pid,s in pairs(sessions) do
        local ok,err=pcall(s.refresh)
        if not ok then print('[tournament-board-menu] '..tostring(err)); if Menu.get_state(pid)==s.root then Menu.close(pid,{reason='error'}) end end
    end
end)
-- opts.parent is the exact active board-menu state for a nested prompt.
-- opts.on_horizontal handles only current adjustable rows.
-- opts.selection_memory is a caller-owned MenuAPI bookmark for reopen.
function M.select(pid,build,valid,on_action,opts)
    opts=opts or {}
    return Async.create_promise(function(resolve)
        local parent=sessions[pid]
        if opts.parent then
            if not parent or parent.root~=opts.parent or Menu.get_state(pid)~=opts.parent then resolve(nil); return end
        elseif parent or Menu.is_open(pid) then resolve(nil); return end
        local s={parent=parent}; local result,finished
        local function finish(v)
            if finished then return end
            finished=true
            if sessions[pid]==s then
                sessions[pid]=parent and not parent.root._disposed and parent or nil
            end
            if parent and sessions[pid]==parent and Menu.get_state(pid)==parent.root then
                local ok,err=pcall(parent.refresh)
                if not ok then
                    print('[tournament-board-menu] '..tostring(err))
                    if Menu.get_state(pid)==parent.root then Menu.close(pid,{reason='error'}) end
                end
            end
            resolve(v)
        end
        local rows=build(); local last=signature(rows)
        s.refresh=function()
            if Menu.get_state(pid)~=s.root then return end
            if not valid() then Menu.close(pid,{reason='scope_changed'}); return end
            local next_rows=build(); local key=signature(next_rows)
            if key~=last then
                Menu.set_title(pid,next_rows.title or "Tournament board")
                Menu.set_rows(pid,next_rows,true); last=key
            end
        end
        s.root=Menu.open(pid,{type='option_menu',theme='liberation',title=rows.title or 'Tournament board',rows=rows,
            selection_memory=opts.selection_memory,
            replace_changed_glyphs=true,visible_rows=rows.visible_rows or 9,anchor='center',scrollbar=true,auto_cancel=true,close_on_select=false,
            scroll_navigation=rows.scroll_navigation,scrollbar_rows=rows.scrollbar_rows,
            input_policy=rows.input_policy,
            scrollbar_position=rows.scrollbar_position,scrollbar_thumb=rows.scrollbar_thumb,
            layout={fixed_width=180,row_advance=15,fit_all_rows=rows.fit_all_rows~=false,
                width_samples=rows.width_samples,right_width_samples=rows.right_width_samples,
                balance_cursor_padding=rows.input_policy=="settings"},
            on_horizontal=opts.on_horizontal and function(row,_,delta,st)
                if not valid() then Menu.close(pid,{reason='scope_changed'});return true end
                for _,current in ipairs(build()) do
                    if current.id==row.id and current.enabled~=false and current.selectable~=false and current.adjust then
                        opts.on_horizontal(current,delta,st)
                        s.refresh()
                        break
                    end
                end
                return true
            end or nil,
            on_confirm=function(row,_,st)
                if not valid() then Menu.close(pid,{reason='scope_changed'}); return true end
                for _,current in ipairs(build()) do
                    if current.id==row.id and current.enabled~=false and current.selectable~=false then
                        if tostring(row.id):sub(1,7)=="member:" then return true end
                        if on_action and on_action(current,st) then s.refresh(); return true end
                        result=row.id; Menu.close(pid,{reason='select'}); break
                    end
                end
                return true
            end,
            on_close=function(reason) finish(reason=='select' and result or nil) end})
        if s.root then sessions[pid]=s else finish(nil) end
    end)
end
return M
