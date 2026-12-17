-- Shared recruitment browser. The caller owns eligibility and final admission.
local M={}
local function safe(name,...)
    local f=Net and Net[name]; if type(f)~='function' then return nil end
    local ok,v=pcall(f,...); if ok then return v end
end
local function label(pid)
    return tostring(safe('get_player_name',pid) or 'Player'):gsub('[\r\n]',' ')
end
function M.rows(candidates,opts)
    opts=opts or {}; local rows={}
    for _,item in ipairs(candidates) do
        local p=item.party
        local mug=safe('get_player_mugshot',p.leader_id) or {}
        local full=#p.members>=p.max_members
        local text=label(p.leader_id).."'s Party"
        if p.mission_area_id then text=text.." ["..p.mission_area_id.."]" end
        local row={id=p.id,text=text,right=#p.members..'/'..p.max_members,
            enabled=true,highlight_tint=opts.highlight_color or {r=35,g=90,b=180,color_mode=2},
            text_x=opts.text_x or 25}
        if type(mug.texture_path)=='string' and mug.texture_path~='' then
            row.icon_texture=mug.texture_path; row.icon_anim=mug.animation_path
            row.icon_state=opts.mugshot_state or 'IDLE'; row.icon_scale=opts.mugshot_scale or 0.5
            row.icon_width=opts.mugshot_width or 40; row.icon_height=opts.mugshot_height or 40
            -- Align the mugshot center with the THICK font and selection cursor.
            row.icon_y_offset=opts.mugshot_y_offset or -2
        end
        rows[#rows+1]=row
    end
    if #rows==0 then rows[1]={id='__empty',text='No parties nearby',enabled=false} end
    for _,row in ipairs(opts.actions or {}) do rows[#rows+1]=row end
    return rows
end
-- A single polling registry; redraw only when displayed data changes.
local sessions={}
local function signature(rows)
    local parts={}
    for _,r in ipairs(rows) do
        for _,k in ipairs({'id','text','right','enabled','icon_texture','icon_anim','icon_state'}) do
            local v=tostring(r[k]); parts[#parts+1]=#v..':'..v
        end
    end
    return table.concat(parts,'|')
end
local elapsed=0
Net:on('tick',function(e)
    elapsed=elapsed+(tonumber(e.delta_time) or 0)
    if elapsed<0.2 then return end
    elapsed=0
    for pid,session in pairs(sessions) do
        local ok,err=pcall(session.refresh)
        if not ok then print('[ezparty-menu] Refresh failed: '..tostring(err)) end
    end
end)
function M.select(pid,candidates,opts)
    opts=opts or {}
    local Menu=require('scripts/net-games/menuAPI/main')
    return Async.create_promise(function(resolve)
        if Menu.is_open(pid) then resolve(nil); return end
        local root,done,result,last,popup
        local session={}
        local function finish(v)
            if done then return end
            done=true
            if sessions[pid]==session then sessions[pid]=nil end
            resolve(v)
        end
        local function rows()
            local current=opts.candidates and opts.candidates() or candidates
            local config={}; for k,v in pairs(opts) do config[k]=v end
            if opts.get_actions then config.actions=opts.get_actions() end
            return M.rows(current,config)
        end
        local function refresh()
            if done or not root then return end
            if opts.valid and not opts.valid() then
                if popup and Menu.get_state(pid)==popup then Menu.close(pid,{reason='scope_changed'}) end
                if Menu.get_state(pid)==root then Menu.close(pid,{reason='scope_changed'}) end
                return
            end
            if Menu.get_state(pid)~=root then return end
            local next_rows=rows(); local key=signature(next_rows)
            if key~=last then Menu.set_rows(pid,next_rows,true); last=key end
        end
        session.refresh=refresh
        local initial=rows(); last=signature(initial)
        root=Menu.open(pid,{type='option_menu',theme='liberation',title=opts.title or 'Available parties',
            rows=initial,visible_rows=4,anchor=opts.anchor or 'center',scrollbar=true,auto_cancel=true,
            hide_on_suspend=false,row_tint=opts.default_color,layout={row_advance=opts.row_advance or 15,fixed_width=opts.width or 180},
            close_on_select=false,
            on_confirm=function(row,_,st)
                local selected=row.id
                local choices=opts.options_for and opts.options_for(selected) or {}
                if not opts.options_for and (not opts.can_join or opts.can_join(selected)) then choices[1]={id="join",text="Join party"} end
                choices[#choices+1]={id='cancel',text='Cancel'}
                for _,r in ipairs(choices) do r.highlight_tint=opts.highlight_color or {r=35,g=90,b=180,color_mode=2} end
                local L=st.scroll_render_layout or st.layout
                local x=L.x+(opts.popup_offset_x or 30)
                local y=L.y+(L.row_y or 0)+(st.cursor-st.top_index)*(L.row_advance or 15)+(opts.popup_offset_y or 8)
                local choice
                popup=Menu.open(pid,{type='option_menu',theme='liberation',title=selected=='__create' and 'Create party?' or 'Party options',
                    x=x,y=y,z=(L.z or 220)+30,rows=choices,row_tint=opts.default_color,visible_rows=4,
                    auto_cancel=true,close_on_select=true,
                    on_confirm=function(r)
                        if r.id=='cancel' then return false end
                        if not opts.apply then return false end
                        local ok, applied, err=pcall(opts.apply,selected,r.id)
                        if not ok or not applied then
                            local reason=tostring(ok and (err or 'Party action failed.') or applied)
                            print('[ezparty-menu] Action failed: '..reason)
                            local errors={}
                            -- Keep messages short enough for the small popup.
                            local line=''
                            for word in reason:gmatch('%S+') do
                                if #line+#word+1>26 and line~='' then
                                    errors[#errors+1]={id='error_'..#errors,text=line,enabled=false}; line=''
                                end
                                line=line=='' and word or line..' '..word
                            end
                            if line~='' then errors[#errors+1]={id='error_'..#errors,text=line,enabled=false} end
                            errors[#errors+1]={id='cancel',text='Cancel'}
                            Menu.set_rows(pid,errors,false)
                            return true
                        end
                        choice='applied'
                        Menu.close(pid,{reason='select'})
                        return true
                    end,
                    on_select=function(r) choice=r.id end,
                    on_close=function(reason)
                        popup=nil
                        if Menu.get_state(pid)~=st then return end
                        if reason=='select' and choice and choice~='cancel' then
                            if opts.apply then refresh()
                            elseif not opts.can_join or opts.can_join(selected) then result=selected; Menu.close(pid,{reason='select'}) end
                        else refresh() end
                    end})
                return true
            end,
            on_close=function(reason) finish(reason=='select' and result or nil) end})
        if not root then finish(nil) else sessions[pid]=session end
    end)
end
return M
