-- Live recruitment UI. Party and Lobby remain the membership authorities.
local M={}
local own_tint={r=18,g=112,b=56,color_mode=2}
local own_highlight={r=10,g=150,b=65,color_mode=2}
local highlight={r=35,g=90,b=180,color_mode=2}
local muted={r=110,g=110,b=110,color_mode=2}
local function safe(name,...)
    local f=Net and Net[name]; if type(f)~='function' then return nil end
    local ok,v=pcall(f,...); if ok then return v end
end
local function label(pid)
    return tostring(safe('get_player_name',pid) or 'Player'):gsub('[\r\n\f]',' ')
end
local function mugshot(row,pid,opts)
    local mug=safe('get_player_mugshot',pid)
    if type(mug)~='table' or type(mug.texture_path)~='string' or mug.texture_path=='' then return end
    row.icon_texture=mug.texture_path; row.icon_anim=mug.animation_path
    row.icon_state=opts.mugshot_state or 'IDLE'; row.icon_scale=opts.mugshot_scale or 0.5
    row.icon_width=opts.mugshot_width or 40; row.icon_height=opts.mugshot_height or 40
    row.icon_y_offset=opts.mugshot_y_offset or -2
end
function M.is_own(item,pid)
    if item.is_own~=nil then return item.is_own end
    if not pid then return false end
    for _,m in ipairs(item.party.members or {}) do
        if (type(m)=='table' and m.player_id or m)==pid then return true end
    end
    return false
end
-- Read-only roster rows compatible with MenuAPI's existing two-column renderer.
-- Asterisks identify the leader; You: identifies the viewer. Offline slots
-- remain visible even when the native name/mugshot cannot be resolved.
function M.roster_rows(party,pid,opts)
    opts=opts or {}; local cells,rows={},{}
    for i,m in ipairs(party and party.members or {}) do
        local id=type(m)=='table' and m.player_id or m
        local online=type(m)~='table' or m.online~=false
        local self=id==pid
        local leader=id==party.leader_id
        local name=online and label(id) or (safe('get_player_name',id) or ('Offline # '..i))
        if not online and name~=('Offline # '..i) then name='Offline: '..name end
        local row={id='member:'..tostring(id or i),text=(leader and '* ' or '')..(self and 'You: ' or '')..name,
            selectable=false,roster=true,text_x=25,icon_x=13,tint=not online and muted or (self and own_tint or nil)}
        if online then mugshot(row,id,opts) end
        cells[#cells+1]=row
    end
    local columns=2 -- Fixed roster grid, including single-member parties.
    for i=1,#cells,columns do
        local row=cells[i];row.roster_columns=columns
        row.second_cell=cells[i+1] -- Odd member counts leave the last right cell empty.
        rows[#rows+1]=row
    end
    return rows
end
function M.rows(candidates,opts)
    opts=opts or {}; local rows={}
    -- Own party first regardless of creation time/public status. Otherwise
    -- preserve the caller's existing order.
    local function add(item)
        local p=item.party
        local own=M.is_own(item,opts.player_id)
        local text=(own and 'Your party: ' or '')..label(p.leader_id)..(own and '' or "'s Party")
        if p.mission_area_id then text=text.." ["..p.mission_area_id.."]" end
        local row={id=p.id,text=text,right=#p.members..'/'..p.max_members,enabled=true,
            highlight_tint=own and own_highlight or opts.highlight_color or highlight,
            tint=own and own_tint or nil,right_tint=own and own_tint or nil,
            text_x=opts.text_x or 25}
        mugshot(row,p.leader_id,opts)
        rows[#rows+1]=row
    end
    for _,item in ipairs(candidates or {}) do if M.is_own(item,opts.player_id) then add(item) end end
    for _,item in ipairs(candidates or {}) do if not M.is_own(item,opts.player_id) then add(item) end end
    if #rows==0 then rows[1]={id='__empty',text='No parties nearby',enabled=false} end
    for _,row in ipairs(opts.actions or {}) do rows[#rows+1]=row end
    return rows
end
local sessions={}
local function signature(rows,title)
    local parts={tostring(title or rows.title)}
    local function value(v)
        v=tostring(v);parts[#parts+1]=#v..':'..v
    end
    local function cell(r)
        for _,k in ipairs({'id','text','right','enabled','selectable','roster','roster_columns','icon_texture','icon_anim','icon_state','icon_scale'}) do value(r[k]) end
        for _,k in ipairs({'tint','right_tint','highlight_tint'}) do
            local c=r[k] or {};for _,key in ipairs({'r','g','b','opacity','color_mode'}) do value(c[key]) end
        end
    end
    for _,r in ipairs(rows) do cell(r);if r.second_cell then cell(r.second_cell) end end
    return table.concat(parts,'|')
end
local elapsed=0
Net:on('tick',function(e)
    elapsed=elapsed+(tonumber(e.delta_time) or 0)
    if elapsed<0.2 then return end
    elapsed=0
    for pid,s in pairs(sessions) do
        local ok,err=pcall(s.refresh)
        if not ok then
            print('[ezparty-menu] Refresh failed: '..tostring(err))
            if s.abort then s.abort() end
        end
    end
end)

-- Live read-only roster + selectable actions, used by the mission Prog.
-- build returns rows with optional .title; only freshly enabled IDs resolve.
function M.overview(pid,build,valid)
    local Menu=require('scripts/net-games/menuAPI/main')
    return Async.create_promise(function(resolve)
        if sessions[pid] or Menu.is_open(pid) or not valid() then resolve(nil);return end
        local s={};local root,done,result,last
        local function finish(v)
            if done then return end;done=true
            if sessions[pid]==s then sessions[pid]=nil end
            resolve(v)
        end
        local function abort()
            if root and Menu.get_state(pid)==root then Menu.close(pid,{reason='scope_changed'}) end
        end
        s.abort=abort
        s.refresh=function()
            if done or not root or Menu.get_state(pid)~=root then return end
            if not valid() then abort();return end
            local rows=build();local key=signature(rows)
            if key~=last then
                Menu.set_title(pid,rows.title or 'Your party')
                Menu.set_rows(pid,rows,true);last=key
            end
        end
        local rows=build();last=signature(rows)
        root=Menu.open(pid,{type='option_menu',theme='liberation',title=rows.title or 'Your party',
            rows=rows,anchor='center',visible_rows=9,counter=false,scrollbar=true,
            auto_cancel=true,close_on_select=false,replace_changed_glyphs=true,vertical_navigation_priority=true,
            layout={fixed_width=180,row_advance=14,row_scale=1.25},
            on_confirm=function(row)
                if not valid() then abort();return true end
                for _,current in ipairs(build()) do
                    if current.id==row.id and current.selectable~=false and current.enabled~=false then
                        result=current.id;Menu.close(pid,{reason='select'});return true
                    end
                end
                s.refresh();return true
            end,
            on_close=function(reason) finish(reason=='select' and result or nil) end})
        if root and not done then sessions[pid]=s else finish(nil) end
    end)
end

function M.select(pid,candidates,opts)
    opts=opts or {}
    local Menu=require('scripts/net-games/menuAPI/main')
    return Async.create_promise(function(resolve)
        if sessions[pid] or Menu.is_open(pid) or (opts.valid and not opts.valid()) then resolve(nil); return end
        local root,done,result,last,popup,selected,popup_key,popup_error,closing
        local session={}
        local function finish(v)
            if done then return end
            done=true
            if sessions[pid]==session then sessions[pid]=nil end
            resolve(v)
        end
        local function current_items() return opts.candidates and opts.candidates() or candidates or {} end
        local function rows()
            local current=current_items()
            local config={}; for k,v in pairs(opts) do config[k]=v end
            config.player_id=pid
            if opts.get_actions then config.actions=opts.get_actions() end
            local title=opts.title or 'Available parties'
            for _,item in ipairs(current) do
                if M.is_own(item,pid) then
                    local p=item.party
                    title='Your party '..#p.members..'/'..p.max_members..(p.leader_id==pid and ' - Host' or ' - Member')
                    break
                end
            end
            return M.rows(current,config),title
        end
        local function choices(id)
            local p,own
            for _,item in ipairs(current_items()) do
                if item.party.id==id then p=item.party;own=M.is_own(item,pid);break end
            end
            local out=p and M.roster_rows(p,pid,opts) or {}
            local actions=opts.options_for and opts.options_for(id) or {}
            if not opts.options_for and (not opts.can_join or opts.can_join(id)) then actions[1]={id='join',text='Join party'} end
            for _,r in ipairs(actions) do
                r.highlight_tint=opts.highlight_color or highlight;out[#out+1]=r
            end
            out[#out+1]={id='cancel',text='Cancel',highlight_tint=opts.highlight_color or highlight}
            return out,id=='__create' and 'Create party?' or (own and 'Your party' or 'Party options'),p~=nil
        end
        local function abort()
            if closing or done then return end;closing=true
            if popup and Menu.get_state(pid)==popup then Menu.close(pid,{reason='scope_changed'}) end
            if root and Menu.get_state(pid)==root then Menu.close(pid,{reason='scope_changed'}) end
        end
        session.abort=abort
        local function refresh(reset_cursor)
            if closing or done or not root then return end
            if opts.valid and not opts.valid() then abort();return end
            if popup and Menu.get_state(pid)==popup then
                if popup_error then return end
                local next_rows,title=choices(selected)
                local key=signature(next_rows,title)
                if key~=popup_key then
                    Menu.set_title(pid,title);Menu.set_rows(pid,next_rows,true);popup_key=key
                end
                return
            end
            if Menu.get_state(pid)~=root then return end
            local next_rows,title=rows(); local key=signature(next_rows,title)
            if key~=last then Menu.set_title(pid,title);Menu.set_rows(pid,next_rows,not reset_cursor);last=key end
        end
        session.refresh=function() refresh(false) end
        local initial,title=rows(); last=signature(initial,title)
        root=Menu.open(pid,{type='option_menu',theme='liberation',title=title,
            rows=initial,visible_rows=4,anchor=opts.anchor or 'center',scrollbar=true,counter=false,auto_cancel=true,
            hide_on_suspend=false,row_tint=opts.default_color,layout={row_advance=opts.row_advance or 15,fixed_width=opts.width or 180},
            close_on_select=false,replace_changed_glyphs=true,vertical_navigation_priority=true,
            on_confirm=function(row,_,st)
                if opts.valid and not opts.valid() then abort();return true end
                selected=row.id
                local child_rows,child_title,roster=choices(selected)
                popup_error=false;popup_key=signature(child_rows,child_title)
                local L=st.scroll_render_layout or st.layout
                local x=L.x+(opts.popup_offset_x or 30)
                local y=L.y+(L.row_y or 0)+(st.cursor-st.top_index)*(L.row_advance or 15)+(opts.popup_offset_y or 8)
                local choice,reset
                popup=Menu.open(pid,{type='option_menu',theme='liberation',title=child_title,
                    x=x,y=y,z=(L.z or 220)+30,rows=child_rows,row_tint=opts.default_color,
                    visible_rows=roster and 9 or 4,counter=false,scrollbar=roster,auto_cancel=true,
                    layout=roster and {fixed_width=opts.width or 180,row_advance=14,row_scale=1.25} or nil,
                    replace_changed_glyphs=true,vertical_navigation_priority=true,close_on_select=true,
                    on_confirm=function(r)
                        if opts.valid and not opts.valid() then abort();return true end
                        if r.id=='cancel' then return false end
                        if not opts.apply then return false end
                        local ok, applied, err=pcall(opts.apply,selected,r.id)
                        if not ok or not applied then
                            local reason=tostring(ok and (err or 'Party action failed.') or applied)
                            print('[ezparty-menu] Action failed: '..reason)
                            local errors={};local line=''
                            for word in reason:gmatch('%S+') do
                                if #line+#word+1>26 and line~='' then
                                    errors[#errors+1]={id='error_'..#errors,text=line,enabled=false}; line=''
                                end
                                line=line=='' and word or line..' '..word
                            end
                            if line~='' then errors[#errors+1]={id='error_'..#errors,text=line,enabled=false} end
                            errors[#errors+1]={id='cancel',text='Cancel'}
                            popup_error=true;Menu.set_rows(pid,errors,false)
                            return true
                        end
                        choice='applied';reset=r.id=='join' or r.id=='create'
                        Menu.close(pid,{reason='select'});return true
                    end,
                    on_select=function(r) choice=r.id end,
                    on_close=function(reason)
                        popup=nil;popup_error=false
                        if closing or Menu.get_state(pid)~=st then return end
                        if reason=='select' and choice and choice~='cancel' then
                            if opts.apply then refresh(reset)
                            elseif not opts.can_join or opts.can_join(selected) then result=selected; Menu.close(pid,{reason='select'}) end
                        else refresh(false) end
                    end})
                return true
            end,
            on_close=function(reason) finish(reason=='select' and result or nil) end})
        if root and not done then sessions[pid]=session else finish(nil) end
    end)
end
return M
