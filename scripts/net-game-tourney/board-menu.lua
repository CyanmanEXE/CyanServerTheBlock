-- Live tournament board menu; registration remains owned by TournamentManager.
local M={}
local Menu=require('scripts/net-games/menuAPI/main')
local sessions={}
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
                sessions[pid]=parent and parent.root.view:is_alive() and parent or nil
            end
            resolve(v)
        end
        local ok,rows=pcall(build)
        if not ok or not rows then finish(nil); return end
        s.root=Menu.live(pid,{build_rows=build,is_valid=valid,type='option_menu',theme='liberation',title=rows.title or 'Tournament board',rows=rows,
            selection_memory=opts.selection_memory,
            replace_changed_glyphs=true,visible_rows=rows.visible_rows or 9,anchor='center',scrollbar=true,auto_cancel=true,close_on_select=false,
            scroll_navigation=rows.scroll_navigation,scrollbar_rows=rows.scrollbar_rows,
            input_policy=rows.input_policy,
            scrollbar_position=rows.scrollbar_position,scrollbar_thumb=rows.scrollbar_thumb,
            layout={fixed_width=180,row_advance=15,fit_all_rows=rows.fit_all_rows~=false,
                width_samples=rows.width_samples,right_width_samples=rows.right_width_samples,
                balance_cursor_padding=rows.input_policy=="settings"},
            on_cancel=opts.on_cancel and function(st)
                if valid() and opts.on_cancel(st) then st.view:refresh();return true end
                return false
            end or nil,
            on_horizontal=opts.on_horizontal and function(row,_,delta,st)
                if not valid() then Menu.close(pid,{reason='scope_changed'});return true end
                for _,current in ipairs(build()) do
                    if current.id==row.id and current.enabled~=false and current.selectable~=false and current.adjust then
                        opts.on_horizontal(current,delta,st)
                        s.root.view:refresh()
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
                        if on_action and on_action(current,st) then s.root.view:refresh(); return true end
                        result=row.id; s.root.view:close('select'); break
                    end
                end
                return true
            end,
            on_close=function(reason) finish(reason=='select' and result or nil) end})
        if s.root then sessions[pid]=s else finish(nil) end
    end)
end
return M
