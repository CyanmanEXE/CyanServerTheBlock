-- A single waiting ActivityAPI lobby owns admission and readiness. This
-- module holds only temporary PvP role choices and exact MenuAPI handles.
-- Cooperative missions use the same ready check, without role assignment.
-- No new party registry, Net listeners, or direct battle dispatch.
local Lobby=require("scripts/activityAPI/lobby")
local Limits=require("scripts/ezlibs-custom/nebulous-liberations/liberations/constants").TeamLimits
local log=require("scripts/logger/logger").register("nebulous-liberations"):register_subsystem("team_selection")
local Settings=require("scripts/ezlibs-custom/nebulous-liberations/liberations/host_settings")
local T={}
local drafts={}
-- Match shared party roster colors; status colors are independent.
local HOST_TINT={r=18,g=112,b=56,color_mode=2}
local MEMBER_TINT={r=35,g=90,b=180,color_mode=2}
local WAITING_TINT={r=80,g=100,b=116,color_mode=2}
local function get_menu()
    return require("scripts/net-games/menuAPI/main")
end
local function counts(d,current)
    local liberators,bosses,ready=0,0,0
    local boss_id
    for _,id in ipairs(current.player_ids) do
        if d.teams[id]=="liberator" then liberators=liberators+1 end
        if d.teams[id]=="boss" then bosses=bosses+1;boss_id=id end
        if current.ready[id] and (d.cooperative or d.teams[id]) then ready=ready+1 end
    end
    return liberators,bosses,ready,boss_id
end
local function active(d)
    if d.closed or drafts[d.id]~=d then return nil end
    local current=Lobby.get(d.id)
    if not current or current.state~="open" or current.host_id~=d.host
        or #current.player_ids~=#d.ids then return nil end
    for i,id in ipairs(d.ids) do
        if current.player_ids[i]~=id or not Lobby.owns(id,d.id,"nebulous-liberations","player","open") then return nil end
    end
    return current
end
local function close(d)
    if d.closed then return end
    d.closed=true
    if drafts[d.id]==d then drafts[d.id]=nil end
    local Menu=get_menu()
    for id,st in pairs(d.menus) do
        -- Close only the exact menu opened for this lobby; never a later one.
        if Menu.get_state(id)==st then
            pcall(Menu.close,id,{reason="team_selection_finished"})
        elseif st.control_session and st.control_session:is_alive() then
            pcall(st.control_session.close,st.control_session)
        end
    end
    d.menus={}
end
local function cancel(d,reason)
    if d.closed then return end
    close(d)
    Lobby.finish(d.id,reason or "team_selection_cancelled")
end
local function rows(d,pid,current)
    local n,b,r,boss_id=counts(d,current)
    if d.cooperative then
        local list={
            {id="ready",text=d.editing and "Host Editing" or (current.ready[pid] and "Not Ready" or "Ready"),
                right=r.."/"..#d.ids,enabled=not d.editing},
        }
        for _,id in ipairs(d.ids) do
            local ok,name=pcall(Net.get_player_name,id)
            if not ok or type(name)~="string" or name=="" then name="Player" end
            list[#list+1]={id="member:"..id,text=name:gsub("[\r\n\f]"," "):sub(1,18),
                tint=id==d.host and HOST_TINT or MEMBER_TINT,
                right=current.ready[id] and "Ready" or "Waiting",
                right_tint=current.ready[id] and HOST_TINT or WAITING_TINT,selectable=false}
        end
        if pid==d.host and #d.ids>1 then
            list[#list+1]={id="kick_member",text="Kick member",enabled=not d.editing}
        end
        list[#list+1]={id="cancel",text="Cancel"}
        return list
    end
    local team=d.teams[pid]
    local name=team=="boss" and "Boss" or (team=="liberator" and "Liberator" or "None")
    local boss_name="Empty"
    if boss_id then
        local ok,v=pcall(Net.get_player_name,boss_id)
        if ok and type(v)=="string" and v~="" then boss_name=v:gsub("[\r\n]"," "):sub(1,18)
        else boss_name="Reserved" end
    end
    local settings=current.settings or {}
    local list={
        {id="boss_hp",text="Boss Max HP",right=Settings.label("boss_hp",settings.boss_hp,d.defaults),selectable=false},
        {id="liberator_hp",text="Liberator Max HP",right=Settings.label("liberator_hp",settings.liberator_hp,d.defaults),selectable=false},
        {id="your_team",text="Your team: "..name,selectable=false},
        {id="liberator",text="Liberators",right=n.."/"..Limits.Liberators,enabled=team=="liberator" or n<Limits.Liberators},
        {id="boss",text="Boss",right=b.."/"..Limits.Boss,enabled=team=="boss" or b<Limits.Boss},
        {id="boss_name",text="Boss: "..boss_name,selectable=false},
        {id="ready",text=d.editing and "Host Editing" or (current.ready[pid] and "Not Ready" or "Ready"),right=r.."/"..#d.ids,enabled=team~=nil and not d.editing},
    }
    if pid==d.host then
        list[#list+1]={id="edit_rules",text="Edit Rules"}
        list[#list+1]={id="kick_member",text="Kick member",enabled=not d.editing and #current.player_ids>1}
    end
    list[#list+1]={id="cancel",text="Cancel"}
    return list
end
local function refresh(d,current,guard)
    local Menu=get_menu()
    for id,st in pairs(d.menus) do
        if Menu.get_state(id)==st then
            Menu.set_rows(id,rows(d,id,current),true)
            if guard then Menu.guard_inputs(id,st) end
        end
    end
end
-- The host's settings screen is a child of the existing team-selection
-- menu. Guests keep their own menus and roles; no launch is allowed while
-- this draft is open. Publishing a changed draft resets shared readiness.
local function edit_rules(d,pid,current)
    if d.cooperative or pid~=d.host or d.editing then return end
    local Menu=get_menu()
    local parent=d.menus[pid]
    if Menu.get_state(pid)~=parent then return end
    local token={}
    local revision=current.revision
    d.editing=token
    refresh(d,current,true)
    local function is_current()
        local now=active(d)
        return d.editing==token and now~=nil and now.revision==revision
    end
    local function done(result,reason)
        if d.editing~=token then return end
        d.editing=nil
        if d.closed then return end
        local now=active(d)
        if not now then cancel(d,"roster_changed");return end
        if result and now.revision==revision then
            local settings=now.settings or {}
            local changed=tonumber(settings.boss_hp)~=result.boss_hp
                or tonumber(settings.liberator_hp)~=result.liberator_hp
            if changed then
                settings.boss_hp=result.boss_hp
                settings.liberator_hp=result.liberator_hp
                if not Lobby.set_settings(d.id,d.host,settings) then cancel(d,"roster_changed");return end
                now=active(d)
                if not now then cancel(d,"roster_changed");return end
            end
        end
        -- Flush both the host's returning input and any guest A edge from
        -- the previous rule revision before a new ready-up is accepted.
        refresh(d,now,true)
    end
    local ok,st,err=pcall(Settings.open,pid,{
        mission=current.settings.mission,allow_pvp=true,edit_only=true,
        initial=current.settings,defaults=d.defaults,parent=parent,is_current=is_current,
    },done)
    if not ok or not st then
        log:error_data("Unable to open host rules",{lobby_id=d.id,player_id=pid,error=tostring(not ok and st or err)})
        if d.editing==token then done(nil,"open_failed") end
    end
end

local function apply(d,pid,choice)
    local current=active(d)
    if not current then cancel(d,"roster_changed");return end
    if not Lobby.is_available(pid,{lobby_id=d.id,area_id=current.area_id}) then cancel(d,"roster_changed");return end
    if get_menu().get_state(pid)~=d.menus[pid] then return end
    if choice=="cancel" then cancel(d,"team_selection_cancelled");return end
    if choice=="edit_rules" then edit_rules(d,pid,current);return end
    if choice=="kick_member" then
        if pid~=d.host or d.editing or #d.ids<2 then return end
        local PartyMenu=require("scripts/ezlibs-scripts/ezparty-menu")
        local parent=d.menus[pid]
        local token={}
        d.editing=token;refresh(d,current,true)
        -- A linked ready check has a frozen roster: successful removal closes
        -- it and releases everyone's reservations, so the host can relaunch
        -- with the remaining party. Never silently launch a changed roster.
        PartyMenu.kick_menu(pid,{
            kind="lobby",id=d.id,parent=parent,remove_linked_party=true,
            valid=function() return d.editing==token and active(d)~=nil end,
            on_done=function()
                if d.editing~=token then return end
                d.editing=nil
                if d.closed then return end
                local now=active(d)
                if not now then cancel(d,"roster_changed");return end
                refresh(d,now,true)
            end,
        })
        return
    end
    local n,b=counts(d,current)
    if not d.cooperative and (choice=="liberator" or choice=="boss") then
        -- Even if two confirmations originate from the same tick, this
        -- synchronous check reserves the unique seat before refreshing UI.
        if d.teams[pid]~=choice then
            if (choice=="liberator" and n>=Limits.Liberators)
                or (choice=="boss" and b>=Limits.Boss) then refresh(d,current);return end
            d.teams[pid]=choice
            if not Lobby.set_ready(d.id,pid,false) then cancel(d,"roster_changed");return end
        end
    elseif choice=="ready" and (d.cooperative or d.teams[pid]) and not d.editing then
        if not Lobby.set_ready(d.id,pid,not current.ready[pid]) then cancel(d,"roster_changed");return end
    else return end

    current=active(d)
    if not current then cancel(d,"roster_changed");return end
    local liberators,bosses,ready,boss_id=counts(d,current)
    if not d.editing and ready==#d.ids and (d.cooperative or
        (bosses==1 and liberators>=1 and liberators<=Limits.Liberators and liberators+bosses==#d.ids)) then
        -- Close every owned menu before launch. Only PvP needs to publish
        -- its final role assignment, which resets readiness before begin.
        close(d)
        if not d.cooperative then
            local settings=current.settings or {}
            settings.mode="versus";settings.commander_id=boss_id
            if not Lobby.set_settings(d.id,d.host,settings) then Lobby.finish(d.id,"roster_changed");return end
            for _,id in ipairs(d.ids) do
                if not Lobby.set_ready(d.id,id,true) then Lobby.finish(d.id,"roster_changed");return end
            end
        end
        local ok,result=pcall(d.on_ready)
        if not ok or result==false then
            Lobby.finish(d.id,"start_rejected")
            if not ok then log:error_data("Mission launch callback failed",{lobby_id=d.id,error=tostring(result)}) end
        end
    else refresh(d,current) end
end

function T.open(lobby,on_ready)
    local cooperative=lobby and lobby.settings and lobby.settings.mode=="cooperative"
    if not lobby or lobby.activity~="nebulous-liberations" or lobby.state~="open"
        or #lobby.player_ids<(cooperative and 1 or 2) or #lobby.player_ids>(cooperative and Limits.Liberators or Limits.Total)
        or type(on_ready)~="function" or drafts[lobby.id] then return false,"Invalid or already-open mission ready lobby." end
    local Menu=get_menu()
    local d={id=lobby.id,host=lobby.host_id,ids=lobby.player_ids,teams={},menus={},on_ready=on_ready,opening=true,
        cooperative=cooperative,defaults=not cooperative and Settings.defaults(lobby.settings and lobby.settings.mission)}
    drafts[d.id]=d
    for _,pid in ipairs(d.ids) do
        local id=pid
        local current=active(d)
        if not current then
            cancel(d,"team_selection_failed")
            return false,"Lobby roster changed while opening team selection."
        end
        local spec={
            type="option_menu",title=cooperative and "Mission Ready Check" or "Choose Your Team",visible_rows=6,close_on_select=false,auto_cancel=false,
            -- PvE has no adjustable fields. A held movement axis must not veto Ready.
            input_policy=not cooperative and "settings" or nil,
            vertical_navigation_priority=true,replace_changed_glyphs=true,
            scroll_navigation="browse",scrollbar_rows="all",
            layout={anchor="bottom_right",width_samples=cooperative and {"123456789012345678","Host Editing","Kick member"}
                    or {"Your team: Liberator","Boss: 123456789012345678","Host Editing","Liberator Max HP"},
                -- These are plain right-column labels. aligned_values is a
                -- table of legacy adjustable field descriptors, not a boolean.
                right_width_samples=cooperative and {"8/8","Waiting","Ready"} or {"9/9","Map 9999","Own HP"},balance_cursor_padding=true},
            rows=rows(d,id,current),
            on_select=function(row)
                if not d.closed then apply(d,id,row.id) end
                return true
            end,
            on_cancel=function() cancel(d,"team_selection_cancelled");return true end,
            on_close=function(reason)
                if d.closed then return end
                -- MenuAPI can emit on_close("draw_error") synchronously
                -- during open. Let the opener handle that failure once,
                -- preserving the actual renderer error returned to it.
                if d.opening then
                    d.open_close_reason=reason or "closed"
                    return
                end
                if reason=="draw_error" then
                    log:error_data("Team selection render failed",{lobby_id=d.id,player_id=id,reason=reason})
                    cancel(d,"team_selection_render_failed")
                else
                    cancel(d,"team_selection_cancelled")
                end
            end,
        }
        local ok,st,err=pcall(Menu.open,id,spec)
        local visible=Menu.get_state(id)
        if not ok or not st or d.closed or d.open_close_reason or visible~=st then
            local failure=not ok and st or err or d.open_close_reason or "Menu did not become active."
            -- In case an exception occurred after a state was pushed, close
            -- only this call's menu, never another activity's menu.
            if visible and ((type(st)=="table" and visible==st) or visible.on_close==spec.on_close) then
                d.menus[id]=visible
                if d.closed then pcall(Menu.close,id,{reason="team_selection_failed"}) end
            end
            log:error_data("Unable to open team selection",{lobby_id=d.id,player_id=id,error=tostring(failure)})
            cancel(d,"team_selection_failed")
            return false,tostring(failure)
        end
        d.menus[id]=st
    end
    d.opening=false
    return true
end

-- Timeout, party/area change, disconnect, and other waiting-lobby closures
-- release the exact UI handles even if no one is currently pressing A or B.
Lobby.events:on("settings_changed",function(id)
    local d=drafts[id]
    local current=d and active(d)
    if current then refresh(d,current,true) end
end)
Lobby.events:on("closed",function(id)
    local d=drafts[id]
    if d then close(d) end
end)
return T
