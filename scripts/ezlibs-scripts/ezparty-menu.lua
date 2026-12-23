-- Live recruitment UI. Party and Lobby remain the membership authorities.
local M={}
local own_tint={r=18,g=112,b=56,color_mode=2}
local own_highlight={r=10,g=150,b=65,color_mode=2}
local highlight={r=35,g=90,b=180,color_mode=2}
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
-- Read-only two-column roster. Colors identify the host, not the viewer.
local function member_row(id,leader,online,opts,fallback)
    local name=tostring(online and label(id) or (safe('get_player_name',id) or fallback or 'Offline')):gsub('[\r\n\f]',' ')
    if not online and name~=(fallback or 'Offline') then name='Offline: '..name end
    local tint=leader and own_tint or opts.highlight_color or highlight
    local row={id='member:'..tostring(id),text=name,selectable=false,roster=true,
        text_x=25,icon_x=13,tint=tint,highlight_tint=tint}
    if online then mugshot(row,id,opts) end
    return row
end
function M.roster_rows(party,pid,opts)
    opts=opts or {}; local cells,rows={},{}
    for i,m in ipairs(party and party.members or {}) do
        local id=type(m)=='table' and m.player_id or m
        local online=type(m)~='table' or m.online~=false
        cells[#cells+1]=member_row(id,id==party.leader_id,online,opts,'Offline # '..i)
    end
    for i=1,#cells,2 do
        local row=cells[i];row.roster_columns=2
        row.second_cell=cells[i+1]
        rows[#rows+1]=row
    end
    return rows
end
-- Waiting lobbies use the same colors, mugshots and two-column layout.
function M.lobby_roster_rows(lobby,pid,opts)
    local party={leader_id=lobby and lobby.host_id,members={}}
    for _,id in ipairs(lobby and lobby.player_ids or {}) do
        party.members[#party.members+1]={player_id=id,online=safe('is_player',id)~=false}
    end
    return M.roster_rows(party,pid,opts)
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
local member_sessions={}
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
    for _,registry in ipairs({member_sessions,sessions}) do
        for _,s in pairs(registry) do
            local ok,err=pcall(s.refresh)
            if not ok then
                print('[ezparty-menu] Refresh failed: '..tostring(err))
                if s.abort then s.abort() end
            end
        end
    end
end)

-- Return an exact waiting roster and only removable seats. No raw names are
-- ever used as identifiers. Party slots and lobby reservation tokens change
-- when a member rejoins, protecting the confirmation from stale selections.
local function kick_targets(pid,opts)
    if opts.valid and not opts.valid() then return nil end
    local Party=require('scripts/activityAPI/party')
    local Lobby=require('scripts/activityAPI/lobby')
    local targets={}
    if opts.kind=='lobby' then
        local l=Lobby.get(opts.id)
        if not l or l.state~='open' or l.host_id~=pid
            or not Lobby.is_available(pid,{lobby_id=l.id,area_id=l.area_id}) then return nil end
        for _,group in ipairs({{ids=l.player_ids,role='player'},{ids=l.spectator_ids,role='spectator'}}) do
            for _,id in ipairs(group.ids or {}) do
                local token=l.member_tokens and l.member_tokens[id]
                if id~=pid and token then targets[#targets+1]={id=id,token=token,role=group.role,online=true} end
            end
        end
        return l,targets
    end
    local p=Party.get_for_player(pid)
    if not p or p.id~=opts.id or p.leader_id~=pid then return nil end
    -- Preserve the existing recruitment rule: never alter parties while
    -- any online member is reserved for a match or otherwise busy.
    for _,m in ipairs(p.members) do
        if m.online and not Lobby.is_available(m.player_id) then return nil end
        if m.player_id~=pid then targets[#targets+1]={id=m.player_id,token=m.slot,online=m.online} end
    end
    return p,targets
end
function M.can_kick(pid,opts)
    local _,targets=kick_targets(pid,opts)
    return targets~=nil and #targets>0
end
local function target_key(t)
    return 'kick:'..tostring(t.id)..':'..tostring(t.token)
end
function M.kick_menu(pid,opts)
    opts=opts or {}
    local Menu=require('scripts/net-games/menuAPI/main')
    return Async.create_promise(function(resolve)
        local function settle(value)
            -- Optional callback allows linked ready-check owners to restore
            -- their state without assuming native vs Lua Promise method syntax.
            if opts.on_done then
                local ok,err=pcall(opts.on_done,value)
                if not ok then print('[ezparty-menu] Kick completion failed: '..tostring(err)) end
            end
            resolve(value)
        end
        if member_sessions[pid] or Menu.get_state(pid)~=opts.parent then settle(nil);return end
        if not M.can_kick(pid,opts) then settle(nil);return end
        local session={}; local st,done,result,selected,last,notice
        local committing,closed_during_commit
        local function finish()
            if done then return end
            -- Linked-lobby removal can close all owned menus synchronously
            -- from its departure event. Resolve only after mutation returns.
            if committing then closed_during_commit=true;return end
            done=true
            if member_sessions[pid]==session then member_sessions[pid]=nil end
            if opts.parent and Menu.get_state(pid)==opts.parent and opts.on_return then pcall(opts.on_return) end
            settle(result)
        end
        local function abort()
            if st and Menu.get_state(pid)==st then Menu.close(pid,{reason='scope_changed'}) end
        end
        session.abort=abort
        local function build()
            local roster,targets=kick_targets(pid,opts)
            if not roster then return nil end
            local rows={}; local target
            for _,t in ipairs(targets) do if target_key(t)==selected then target=t;break end end
            if selected and not target then selected=nil;notice='Member is no longer available.' end
            local title=target and 'Kick this member?' or 'Kick member'
            if target then
                local row=member_row(target.id,false,target.online,opts,'Offline # '..tostring(target.token))
                row.roster_columns=1;rows[#rows+1]=row
                rows[#rows+1]={id='back',text='Back'}
                rows[#rows+1]={id='confirm_kick',text='Kick member'}
            else
                if notice then rows[#rows+1]={id='notice',text=notice,selectable=false} end
                for _,t in ipairs(targets) do
                    local row=member_row(t.id,false,t.online,opts,'Offline # '..tostring(t.token))
                    row.roster=nil;row.id=target_key(t);row.selectable=true
                    -- Green is reserved for the host; the cursor identifies selection.
                    row.highlight_tint=opts.highlight_color or highlight
                    if t.role=='spectator' then row.right='Spectator' end
                    rows[#rows+1]=row
                end
                if #targets==0 then rows[#rows+1]={id='empty',text='No other members',selectable=false} end
                rows[#rows+1]={id='back',text='Back'}
            end
            return rows,title,target
        end
        local function refresh(reset)
            if done or not st or Menu.get_state(pid)~=st then return end
            local rows,title=build()
            if not rows then abort();return end
            local key=signature(rows,title)
            if key~=last or reset then
                Menu.set_title(pid,title);Menu.set_rows(pid,rows,not reset)
                last=key
                if reset and Menu.guard_inputs then Menu.guard_inputs(pid,st) end
            end
        end
        session.refresh=function()refresh(false)end
        local rows,title=build()
        if not rows then finish();return end
        last=signature(rows,title)
        st=Menu.open(pid,{type='option_menu',theme='liberation',title=title,rows=rows,
            visible_rows=4,anchor='center',scrollbar=true,counter=false,auto_cancel=false,
            -- This centered screen must hide even retained grandparent
            -- layers. The browser otherwise occupies the same glyph depth.
            hide_ancestors=true,
            close_on_select=false,vertical_navigation_priority=true,replace_changed_glyphs=true,
            layout={fixed_width=opts.width or 180,row_advance=15,row_scale=1.25},
            on_cancel=function()
                if selected then selected=nil;notice=nil;refresh(true);return true end
            end,
            on_confirm=function(row)
                local fresh,_,target=build()
                if not fresh then abort();return true end
                if row.id=='back' then
                    if selected then selected=nil;notice=nil;refresh(true)
                    else Menu.close(pid,{reason='cancel'}) end
                    return true
                end
                if row.id=='confirm_kick' and target then
                    committing=true
                    local called,ok,err=pcall(function()
                        if opts.kind=='lobby' then
                            return require('scripts/activityAPI/lobby').kick(opts.id,pid,target.id,{
                                member_token=target.token,remove_linked_party=opts.remove_linked_party,
                            })
                        end
                        return require('scripts/activityAPI/party').kick(pid,target.id)
                    end)
                    committing=false
                    if not called then err=ok;ok=false end
                    if ok then result={player_id=target.id,role=target.role} end
                    if closed_during_commit then finish();return true end
                    if ok then
                        Menu.close(pid,{reason='select'})
                    else
                        selected=nil;notice='Unable to kick member.'
                        print('[ezparty-menu] Kick failed: '..tostring(err));refresh(true)
                    end
                    return true
                end
                -- Validate the exact displayed row against the fresh roster.
                for _,r in ipairs(fresh) do
                    if r.id==row.id and r.selectable~=false and r.id:sub(1,5)=='kick:' then
                        selected=r.id;notice=nil;refresh(true);return true
                    end
                end
                refresh(true);return true
            end,
            on_close=finish,
        })
        if st and not done then member_sessions[pid]=session else finish() end
    end)
end

-- Live read-only roster + selectable actions, used by the mission Prog.
-- build returns rows with optional .title; only freshly enabled IDs resolve.
function M.overview(pid,build,valid,opts)
    opts=opts or {}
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
            rows=rows,anchor='center',visible_rows=9,counter=false,scrollbar=true,selection_memory=opts.selection_memory,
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
            return M.rows(current,config),opts.title or 'Available Parties'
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
            if own and p and M.can_kick(pid,{id=p.id,valid=opts.valid}) then
                out[#out+1]={id='__kick_member',text='Kick member',highlight_tint=opts.highlight_color or highlight}
            end
            out[#out+1]={id='cancel',text='Cancel',highlight_tint=opts.highlight_color or highlight}
            return out,id=='__create' and 'Create party?' or (own and 'Your party' or 'Party options'),p~=nil
        end
        local function abort()
            if closing or done then return end;closing=true
            -- This browser was opened as a root. If it is still in the stack,
            -- every child belongs to its interaction, including member
            -- management. Close them together rather than leaving a hidden
            -- browser registered when scope changes in the kick screen.
            for _,state in ipairs(Menu.get_stack(pid) or {}) do
                if state==root then
                    Menu.close_all(pid,{reason='scope_changed'})
                    return
                end
            end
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
            selection_memory=opts.selection_memory,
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
                        if r.id=='__kick_member' then
                            M.kick_menu(pid,{id=selected,parent=popup,valid=opts.valid,width=opts.width,
                                highlight_color=opts.highlight_color,on_return=function()refresh(false)end})
                            return true
                        end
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
