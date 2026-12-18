-- Live tournament board menu; registration remains owned by TournamentManager.
local M={}
local Menu=require('scripts/net-games/menuAPI/main')
local sessions={}
local elapsed=0
local function signature(rows)
    local out={tostring(rows.title)}
    for _,r in ipairs(rows) do
        for _,k in ipairs({'id','text','right','enabled','selectable','roster_columns','icon_texture','icon_anim'}) do
            local v=tostring(r[k]); out[#out+1]=#v..':'..v
        end
        if r.second_cell then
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
function M.select(pid,build,valid,on_action)
    return Async.create_promise(function(resolve)
        if sessions[pid] or Menu.is_open(pid) then resolve(nil); return end
        local s={}; local result,finished
        local function finish(v)
            if finished then return end
            finished=true; if sessions[pid]==s then sessions[pid]=nil end; resolve(v)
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
            replace_changed_glyphs=true,visible_rows=rows.visible_rows or 9,anchor='center',scrollbar=true,auto_cancel=true,close_on_select=false,
            layout={fixed_width=180,row_advance=15,fit_all_rows=rows.fit_all_rows~=false},
            on_confirm=function(row)
                if not valid() then Menu.close(pid,{reason='scope_changed'}); return true end
                for _,current in ipairs(build()) do
                    if current.id==row.id and current.enabled~=false and current.selectable~=false then
                        if tostring(row.id):sub(1,7)=="member:" then return true end
                        if on_action and on_action(current) then s.refresh(); return true end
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
