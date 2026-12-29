local Flicker=require("scripts/ezlibs-custom/nebulous-liberations/liberations/panel_flicker")
local Darkloid=require("scripts/ezlibs-custom/nebulous-liberations/liberations/darkloid")
-- One human commander owns a single PlayerControl root and borrowed child
-- menus during the existing enemy phase. No new Net listeners or party state.
local Rules=require("scripts/ezlibs-custom/nebulous-liberations/liberations/commander_rules")
local Templates=require("scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_templates")
local Helpers=require("scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_helpers")
local Preloader=require("scripts/ezlibs-custom/nebulous-liberations/liberations/preloader")
local PlayerControl=require("scripts/player-interface/main")
local FreeCamera=require("scripts/ezlibs-custom/nebulous-liberations/liberations/free_camera")
local log=require("scripts/logger/logger").register("nebulous-liberations"):register_subsystem("commander")
local Selector=require("scripts/net-games/menuAPI/selector")
local INPUT_CONFIG={input_settle_seconds=.20,release_ticks_to_arm=2,allow_released_tap=true}
local C={}
local KEY="liberation:commander"
local CURSOR_TEXTURE="/server/assets/net-games/cursors/text_cursor.png"
local CURSOR_ANIM="/server/assets/net-games/cursors/text_cursor.animation"
local SELECTED="/server/assets/ezlibs-custom/nebulous-liberations/tiles/selected tile.tsx"
local ATTACK="/server/assets/ezlibs-custom/nebulous-liberations/tiles/attack indicator.tsx"
local ICON_ROOT="/server/assets/ezlibs-custom/nebulous-liberations/ui/"
local ROSTER_REFRESH_SECONDS=.35
local function action_icon(name,enabled)
    return {texture_path=ICON_ROOT..name..".png",animation_path=ICON_ROOT..name..".animation",
        anim_state="ui",width=16,height=16,scale=1.25,enabled=enabled,color_mode=2}
end
-- One authority for both the roster and the piece action menu.
local function availability(m,e,status)
    if not Rules.controlled(m,e) then return false,false end
    status=status or {}
    return not status.moved and not status.attacked and #Rules.moves(m,e)>0,
        not status.attacked and #Rules.attacks(m,e)>0
end
local function live(m)
    local p=m.commander_player
    return p and not p.disconnected and not m.disposed and not m.versus_result
        and Net.is_player(p.id) and Net.get_player_area(p.id)==m.area_id
end
local function display_name(e) return tostring(e.display_name or e.battle_name or e.template_name or "Enemy") end
local function nickname(p)
    local ok,v=pcall(Net.get_player_name,p.id)
    return tostring(ok and v or p.id):gsub("[\r\n]"," ")
end
local function clear(m)
    local c=m.commander
    if not c then return end
    for _,id in ipairs(c.objects or {}) do pcall(Net.remove_object,m.area_id,id) end
    c.objects={}
    if c.move_red then pcall(Net.remove_object,m.area_id,c.move_red);c.move_red=nil end
    c.move_marks_key=nil;c.move_cursor_key=nil
    if c.cursor then pcall(Net.remove_bot,c.cursor,false);c.cursor=nil end
end
C.clear=clear

local function private_tile(m,p,gid,red)
    if not gid then return end
    local size=red and 48 or 64
    local height=red and 24 or 32
    local id=Net.create_object(m.area_id,{x=p.x+1/32,y=p.y+1/32,z=p.z,layer=p.z,
        width=size/32,height=height/32,data={type="tile",gid=gid}})
    if id then
        for _,viewer in ipairs(m.players) do
            local ok,result=pcall(Net.exclude_object_for_player,viewer.id,id)
            if not ok or result==false then
                pcall(Net.remove_object,m.area_id,id)
                error("Unable to make commander tile private")
            end
        end
    end
    return id
end

local function mark(m,p,red,gid)
    local c=m.commander
    local id=private_tile(m,p,gid or (red and c.attack_gid or c.selected_gid),red)
    if id then c.objects[#c.objects+1]=id end
end

local function private_cursor(m,id)
    for _,viewer in ipairs(m.players) do
        local ok,result=pcall(Net.exclude_actor_for_player,viewer.id,id)
        if not ok or result==false then
            pcall(Net.remove_bot,id,false)
            m.commander.cursor=nil
            error("Unable to make commander cursor private")
        end
    end
end

local function focus(m,p,camera_position,skip_camera)
    local c=m.commander
    local center=camera_position or p
    if c.camera and not skip_camera then c.camera:slide_to(center.x+.5,center.y+.5,center.z,.18) end
    -- Reuse existing down cursor art. Lift/compensate projection just like
    -- the existing private HP bots, without changing the controlled actor.
    if c.cursor_ready then
        -- Reposition an existing cursor instead of continuously spawning
        -- bots while the D-pad is held. Same-area transfer retains its art.
        if c.cursor and Net.is_bot(c.cursor) then
            local ok,result=pcall(Net.transfer_bot,c.cursor,m.area_id,false,p.x+1.25,p.y+1.25,p.z+2)
            if ok and result~=false then
                private_cursor(m,c.cursor)
                return
            end
            pcall(Net.remove_bot,c.cursor,false);c.cursor=nil
        end
        local id=Net.create_bot({texture_path=CURSOR_TEXTURE,animation_path=CURSOR_ANIM,
            animation="CURSOR_DOWN",area_id=m.area_id,warp_in=false,solid=false,
            x=p.x+1.25,y=p.y+1.25,z=p.z+2})
        if id then
            c.cursor=id
            private_cursor(m,id)
            Net.animate_bot(id,"CURSOR_DOWN",true)
        end
    end
end

local function preview(m,p,cells,hits,camera_position,skip_camera)
    clear(m)
    if not p then return end
    local red={}
    for _,s in ipairs(hits or {}) do
        local a=s.player
        red[Rules.key(math.floor(a.x),math.floor(a.y),math.floor(a.z))]=true
    end
    for _,tile in ipairs(cells or {p}) do
        mark(m,tile,false)
        if red[Rules.key(tile.x,tile.y,tile.z)] then mark(m,tile,true) end
    end
    focus(m,p,camera_position,skip_camera)
end

-- The yellow liberation tile (first GID) marks every reachable panel.
-- Keep those objects alive while moving the red destination/arrow only.
local function movement_preview(m,e,moves,dest)
    local c=m.commander
    local keys={}
    for _,move in ipairs(moves) do keys[#keys+1]=Rules.key(move.x,move.y,move.z) end
    local signature=table.concat(keys,"|")
    local changed=signature~=c.move_marks_key
    if changed then
        clear(m)
        for _,move in ipairs(moves) do mark(m,move,false,c.liberating_gid) end
        c.move_marks_key=signature
    end
    local key=dest and Rules.key(dest.x,dest.y,dest.z)
    if not key then
        if c.move_red then pcall(Net.remove_object,m.area_id,c.move_red);c.move_red=nil end
        if c.cursor then pcall(Net.remove_bot,c.cursor,false);c.cursor=nil end
        c.move_cursor_key=nil
    elseif changed or c.move_cursor_key~=key then
        if c.move_red then pcall(Net.remove_object,m.area_id,c.move_red) end
        c.move_red=private_tile(m,dest,c.attack_gid,true)
        c.move_cursor_key=key
        focus(m,dest,e,not changed)
    end
end

local function finish_selector(m,dest)
    local c=m.commander
    local st=c and c.selector
    if not st then return end
    c.selector=nil
    st.input:close()
    if not dest then clear(m) end
    -- The input owner remains the commander root, which is what the next
    -- MenuAPI child expects. Its guarded open snapshots the accepting A.
    st.resolve(dest)
end

function C.prepare(m)
    if m.commander then return true end
    if not live(m) then return false end
    local p=m.commander_player
    local root,err=PlayerControl.begin(p.id,{owner=KEY,profile="minigame",camera="exclusive",handoff_free_camera=true})
    if not root then
        log:warn_data("Commander capture failed",{player_id=p.id,error=tostring(err)})
        return false
    end
    local c={root=root,camera=root:camera(),objects={},active=false,stopping=false}
    m.commander=c
    root:poll({})
    root:on_close(function()
        clear(m)
        -- Do not resolve a promise inside PlayerControl teardown. C.tick
        -- or C.stop resolves the pending selector after ownership is closed.
        if not c.stopping and not m.versus_result then m.versus_result="aborted" end
    end)
    local ok,error_message=pcall(function()
        local selected=Net.get_tileset(m.area_id,SELECTED)
        local attack=Net.get_tileset(m.area_id,ATTACK)
        assert(selected and selected.first_gid and attack and attack.first_gid,"missing attack/selection tilesets")
        c.liberating_gid,c.selected_gid,c.attack_gid=selected.first_gid,selected.first_gid+1,attack.first_gid
        c.cursor_ready=Preloader.ensure_paths(m.area_id,{[CURSOR_TEXTURE]="commander cursor",[CURSOR_ANIM]="commander cursor"},"commander")==true
        -- The human boss is deliberately visible to every liberator.
        if m.boss and c.camera then c.camera:move_to(m.boss.x+.5,m.boss.y+.5,m.boss.z) end
    end)
    if not ok then
        log:warn_data("Commander setup failed",{error=tostring(error_message),area=m.area_id})
        C.stop(m)
        return false
    end
    return true
end

-- Surveying borrows the existing commander root. It never unlocks the
-- boss actor or replaces the root's capture, even during the liberator phase.
local function restore_survey(m, survey)
    local c=m.commander
    if survey.returned or survey.session.survey_preempted then return end
    if not c.stopping and live(m) and c.root:is_current()
        and not m.versus_duel and (m.free_camera_suspensions or 0)==0
        and not m.free_camera_finished and not m.needs_disposal then
        if survey.session.survey_user_exit then
            -- The child has already restored native tracking of the boss.
            -- Reopen its command menu without immediately changing the view;
            -- subsequent deliberate navigation resumes normal piece preview.
            c.resume_player_view=c.active or nil
        else
            local piece=survey.piece
            if not Rules.controlled(m,piece) then piece=m.boss end
            if piece and c.camera then c.camera:move_to(piece.x+.5,piece.y+.5,piece.z) end
        end
        c.root:guard_input(.20)
        survey.returned=true
    end
end

local function finish_survey(m)
    local c=m.commander
    local survey=c and c.survey
    if not survey then return end
    c.survey=nil
    restore_survey(m,survey)
    if survey.resolve then survey.resolve(true) end
end

function C.close_free_camera(m)
    local c=m.commander
    if not c or not c.survey then return end
    -- Only this specific child is ours; do not close another activity's camera.
    local camera=PlayerControl.get_camera_controller(m.commander_id)
    if camera and camera.input_session==c.survey.session then
        PlayerControl.deactivate_free_camera(m.commander_id,true)
    end
    finish_survey(m)
end

local function can_survey(m,piece)
    local c=m.commander
    if not live(m) or not m.begin_started or m.versus_duel or not c or c.survey
        or c.stopping or not c.root:is_current() or not piece
        or m.free_camera_finished or m.needs_disposal or m.party_cleanup_requested
        or (m.free_camera_suspensions or 0)>0 or (not c.active and m.updating)
        or not Rules.controlled(m,piece)
        or (Net.is_player_battling and Net.is_player_battling(m.commander_id))
        or m.commander_player:is_battling()
        or (Net.is_player_in_widget and Net.is_player_in_widget(m.commander_id)) then return false end
    local camera=PlayerControl.get_camera_controller(m.commander_id)
    return camera and not camera.is_active and camera.exit_remaining<=0
end
local function start_survey(m,piece)
    local c=m.commander
    if not can_survey(m,piece) then return nil end
    clear(m)
    local ok,err=FreeCamera.activate_survey(m,m.commander_id,{
        parent=c.root,start_position={x=piece.x+.5,y=piece.y+.5,z=piece.z},
    })
    if not ok then
        log:warn_data("Commander free camera unavailable",{area=m.area_id,error=tostring(err)})
        return nil
    end
    local camera=PlayerControl.get_camera_controller(m.commander_id)
    local survey={piece=piece,session=camera.input_session}
    c.survey=survey
    return survey
end

local function survey_piece(m,piece)
    local survey=start_survey(m,piece)
    if not survey then return end
    local promise=Async.create_promise(function(resolve) survey.resolve=resolve end)
    Async.await(promise)
end

function C.stop(m)
    Darkloid.clear_munition(m)
    local c=m.commander
    if c then
        FreeCamera.remove_hint(m,m.commander_id)
        c.stopping=true;c.active=false;c.roster_refresh=nil
        C.close_free_camera(m)
        clear(m)
        if c.root and c.root:is_alive() then pcall(c.root.close,c.root) end
        finish_selector(m,nil)
    end
end

local function running(m)
    local c=m.commander
    return live(m) and c and c.active and not c.timed_out and c.root:is_alive()
end

local function poll_selector(m,dt)
    local c=m.commander
    local st=c.selector
    if not st then return end
    if not Rules.controlled(m,st.piece) then finish_selector(m,nil);return end
    local action,direction=st.input:poll(dt)
    if action=="cancel" then finish_selector(m,nil);return end
    if not action then return end
    -- Re-evaluate the legal destinations only when the player acts. A
    -- moving/disconnected occupant can invalidate an earlier preview.
    local moves=Rules.moves(m,st.piece)
    if #moves==0 then finish_selector(m,nil);return end
    local selected=Rules.find_move(moves,st.dest)
    if not selected then
        st.dest,st.moves=moves[1],moves
        movement_preview(m,st.piece,moves,st.dest)
        return
    end
    st.dest,st.moves=selected,moves
    if action=="navigate" then
        local next_dest=Rules.navigate(moves,selected,direction)
        if next_dest then st.dest=next_dest end
        movement_preview(m,st.piece,moves,st.dest)
        return
    end
    if action=="confirm" then finish_selector(m,selected) end
end

-- During a menu or world selector, only this exact command scope may be
-- ended by timeout/transfer/abort. No new Net/input listener is registered.
function C.tick(m,dt)
    local c=m.commander
    if not c then return end
    FreeCamera.update_hint(m,m.commander_id,not c.active and can_survey(m,m.boss),dt)
    if c.active then
        c.remaining=c.remaining-math.max(0,tonumber(dt) or 0)
        if c.remaining<=0 or not live(m) or not c.root:is_alive() then
            c.timed_out=true
            C.close_free_camera(m)
            local menu=c.menu
            if menu and menu:is_alive() then menu:close() end
            finish_selector(m,nil)
            clear(m)
            return
        end
    end
    if c.survey then
        local camera=PlayerControl.get_camera_controller(m.commander_id)
        if not live(m) or m.versus_duel or (m.free_camera_suspensions or 0)>0 or (not c.active and m.updating) then
            C.close_free_camera(m)
        elseif not camera or not camera.is_active or camera.input_session~=c.survey.session then
            -- The camera's B close (or server preemption) already relinquished the child lease.
            -- Preserve native self tracking on user exit, or restore the
            -- piece view for other closures; wait out the exit guard.
            restore_survey(m,c.survey)
            if not camera or camera.exit_remaining<=0 then finish_survey(m) end
        end
        return
    end
    if not c.active then
        -- The boss is movement-locked, so poll virtual L through the
        -- commander root rather than relying on a world tile interaction.
        if live(m) and m.begin_started and not c.stopping and c.root:is_current() then
            local events=c.root:poll({{"ShoulderL","survey",false}})
            -- Discard L pressed during a cinematic/duel rather than opening
            -- a spectator view later from a buffered edge.
            if not m.updating and not m.versus_duel and events and #events.events>0 then
                start_survey(m,m.boss)
            end
        end
        return
    end
    if c.roster_refresh then
        c.roster_elapsed=(c.roster_elapsed or 0)+math.max(0,tonumber(dt) or 0)
        if c.roster_elapsed>=ROSTER_REFRESH_SECONDS then
            c.roster_elapsed=0
            local ok,err=pcall(c.roster_refresh)
            if not ok then
                c.roster_refresh=nil
                log:warn_data("Commander roster refresh failed",{area=m.area_id,error=tostring(err)})
            end
        end
    end
    if c.selector then
        local ok,err=pcall(poll_selector,m,dt)
        if not ok then
            log:error_data("Commander movement input failed",{area=m.area_id,error=tostring(err)})
            finish_selector(m,nil)
        end
    end
end

local anchor=require("scripts/ezlibs-custom/nebulous-liberations/liberations/menu_anchor")
local function select(m,title,rows,show,block_cancel,refresh,confirm_lines,piece)
    if not running(m) then return nil end
    local c=m.commander
    local Menu=require("scripts/net-games/menuAPI/main")
    local function display(row,skip_camera)
        if show then
            local ok,err=pcall(show,row and row.id,skip_camera)
            if not ok then
                clear(m);log:warn_data("Commander preview failed",{error=tostring(err)})
            end
        end
    end
    local promise=Menu.select(m.commander_player.id,{parent_session=c.root,
        type=confirm_lines and "confirm_prompt" or "option_menu",lines=confirm_lines,
        title=title,rows=rows,visible_rows=4,auto_cancel=false,
        vertical_navigation_priority=true,replace_changed_glyphs=true,
        layout={anchor=anchor(m.commander_player.id,piece or m.boss),balance_cursor_padding=true},
        on_move=function(_,row,st)
            if refresh then refresh(st,false) end
            display(row)
        end,
        on_cancel=block_cancel and function() return true end or nil})
    local st=Menu.get_state(m.commander_player.id)
    if st and st.control_session.parent==c.root then
        local preserve=c.resume_player_view
        c.resume_player_view=nil
        c.menu=st.control_session;display(st.rows[st.cursor],preserve)
        if refresh then
            c.roster_elapsed=0
            c.roster_refresh=function()
                -- Never update a submenu, free camera or another activity.
                if Menu.get_state(m.commander_player.id)~=st or not st.control_session:is_current() then return end
                local old=st.rows[st.cursor] and st.rows[st.cursor].id
                refresh(st,true)
                local row=st.rows[st.cursor]
                if old~=(row and row.id) then display(row) end
            end
        end
    end
    local choice=Async.await(promise)
    c.roster_refresh=nil;c.menu=nil
    clear(m)
    if not running(m) then return nil end
    return choice
end

local function move_unit(m,e,plan)
    if not running(m) or not Rules.controlled(m,e) then return false end
    -- Validate the entire allowed path, then warp in one transition.
    -- The human boss and every controlled virus use the same actor policy.
    local dest=plan.path[#plan.path]
    if not dest then return false end
    for _,step in ipairs(plan.path) do
        if not Rules.vacant(m,e,step.x,step.y,step.z) then return false end
    end
    if not running(m) or not Rules.controlled(m,e) or not Rules.vacant(m,e,dest.x,dest.y,dest.z) then
        return false
    end
    Async.await(Helpers.reposition(m,e,dest.x,dest.y,dest.z,dest.direction))
    if e.x~=dest.x or e.y~=dest.y or e.z~=dest.z then return false end
    e.direction=dest.direction
    if m.commander.camera then m.commander.camera:slide_to(e.x+.5,e.y+.5,e.z,.18) end
    return true
end

local function choose_destination(m,e,previous)
    if not running(m) or not Rules.controlled(m,e) then return nil end
    local c=m.commander
    local moves=Rules.moves(m,e)
    if #moves==0 then return nil end
    local dest=Rules.find_move(moves,previous) or moves[1]
    -- MenuAPI.select's promise resolves only after closing its child. The
    -- root now owns input again; no menu is drawn in this world-pick phase.
    if not c.root:is_current() then return nil end
    local input=Selector.open(c.root,{
        axis="grid",repeat_enabled=true,cancel_first=true,input=INPUT_CONFIG,
    })
    if not input then return nil end
    local st={piece=e,moves=moves,dest=dest,input=input}
    local ok,err=pcall(movement_preview,m,e,moves,dest)
    if not ok then
        input:close()
        clear(m);log:error_data("Commander movement preview failed",{area=m.area_id,error=tostring(err)})
        return nil
    end
    local promise=Async.create_promise(function(resolve) st.resolve=resolve end)
    c.selector=st
    return Async.await(promise)
end

-- Returns (moved, back_to_roster). Change keeps the destination as the
-- initial cursor; Back and B return to Choose Piece, not the action menu.
local function move_choice(m,e)
    local previous
    while running(m) and Rules.controlled(m,e) do
        local dest=choose_destination(m,e,previous)
        if not dest or not running(m) then return false,true end
        previous=dest
        local choice=select(m,"Move "..display_name(e),{
            {id="move",text="Move"}, {id="change",text="Change"}, {id="back",text="Back"},
        },function()
            local moves=Rules.moves(m,e)
            movement_preview(m,e,moves,Rules.find_move(moves,dest))
        end,nil,nil,nil,e)
        if choice=="move" and running(m) then
            -- Confirmation never trusts a stale destination or path.
            local valid=Rules.find_move(Rules.moves(m,e),dest)
            if valid then
                local moved=move_unit(m,e,valid)
                if moved then return true,false end
            end
            -- If the move failed before changing tiles, let the player
            -- pick another legal destination without spending the action.
        elseif choice~="change" then return false,true end
    end
    return false,true
end

local function attack_choice(m,e)
    local plans=Rules.attacks(m,e)
    if e.attacks and #e.attacks>1 then
        local options,valid={},{}
        for _,p in ipairs(plans) do valid[p.attack_index]=true end
        for i,p in ipairs(e.attacks) do
            local q=p.sequence
            local unit=q and m.owUnits and m.owUnits[e] and m.owUnits[e][q.slot]
            local tag=q and q.kind=="command" and unit and (" ["..q.slot.." "..unit.left.."T]") or ""
            options[i]={id=tostring(i),text=p.name..tag,enabled=valid[i]==true}
        end
        options[#options+1]={id="back",text="Back"}
        local index=tonumber(select(m,"Choose Attack",options,nil,nil,nil,nil,e))
        if not index or not running(m) or not Rules.controlled(m,e) then return false end
        plans={}
        for _,p in ipairs(Rules.attacks(m,e)) do
            if p.attack_index==index then plans[#plans+1]=p end
        end
    end
    local rows={}
    for i,plan in ipairs(plans) do
        local _,hits=Rules.preview(m,e,plan)
        rows[#rows+1]={id=tostring(i),text=(plan.session and nickname(plan.session.player) or plan.direction)
            .." ("..#hits.." hit)"}
    end
    rows[#rows+1]={id="back",text="Back"}
    -- Keep the private cursor and the commander's camera on the same tile.
    -- The attack runner takes over only after a valid confirmation.
    local last_id,last_tile,last_plan
    local function aim(id)
        local plan=plans[tonumber(id) or 0]
        local pos=e
        if plan and plan.session then
            if Rules.target_live(m,plan.session) then
                local target=plan.session.player
                pos={x=math.floor(target.x),y=math.floor(target.y),z=math.floor(target.z)}
            else
                plan=nil
            end
        end
        local tile=Rules.key(pos.x,pos.y,pos.z)
        if id==last_id and tile==last_tile and plan==last_plan then return end
        if plan then
            local cells,hits=Rules.preview(m,e,plan)
            preview(m,pos,cells,hits)
        else
            preview(m,e)
        end
        last_id,last_tile,last_plan=id,tile,plan
    end
    local choice=select(m,"Aim "..display_name(e),rows,aim,false,function(st,periodic)
        if periodic then
            local row=st.rows[st.cursor]
            if row then aim(row.id) end
        end
    end,nil,e)
    local plan=plans[tonumber(choice) or 0]
    if not plan or not running(m) or not Rules.valid_attack(m,e,plan) then return false end
    for _,p in ipairs(m.players) do Net.slide_player_camera(p.id,e.x+.5,e.y+.5,e.z,.35) end
    Async.await(Async.sleep(.35))
    if not running(m) or not Rules.valid_attack(m,e,plan) then return false end
    Async.await(Templates.command_attack(e,plan))
    Flicker.await_placement(m)
    if m.darkloid and m.darkloid.munition==e then Darkloid.clear_munition(m) end
    return true
end

local function equipped_ability(m)
    if not m.darkloid then return end
    for _,a in ipairs(Darkloid.abilities) do
        if a.id==m.darkloid.equipped then return a end
    end
end

local function can_use(m,e,status,a)
    if a.id=="munition" and not Templates.command_attack_kind(e) then return false end
    return Darkloid.available(m,e,status,a)==true and (a.id~="step" or #Rules.moves(m,e)>0)
end

local function darkloid_choice(m,e,status,a)
    if not can_use(m,e,status,a) then return end
    local yes=select(m,"Use "..a.label.."?",{},nil,false,nil,
        {a.description, "Cost: "..Darkloid.points_label(a.cost)},e)
    if yes==true and running(m) and Rules.controlled(m,e)
        and equipped_ability(m)==a and can_use(m,e,status,a) then
        Darkloid.use(m,e,status,a)
    end
end

-- Each living controlled unit can move once and attack once in a phase.
-- Selecting another unit retains the first unit's spent actions.
function C.run(m)
    if not live(m) or not m.commander then return false end
    local c=m.commander
    C.close_free_camera(m)
    c.active=true;c.remaining=90;c.timed_out=false
    Darkloid.begin_phase(m)
    FreeCamera.update_hint(m,m.commander_id,false,0)
    local used={}
    local Menu=require("scripts/net-games/menuAPI/main")
    local ids,units,next_id={},{},0
    -- Stable IDs are necessary when a piece disappears while the roster is open.
    local function roster_rows()
        local rows,signature={},{}
        local count=0
        for _,e in ipairs(m.enemies) do
            if Rules.controlled(m,e) then
                if m.darkloid then
                    local actor=m.combat.by_entity[e]
                    if actor and not actor.controller_id then
                        actor.owner_id=actor.owner_id or m.commander_id
                        m.combat:assign(e,m.commander_id)
                    end
                end
                local id=ids[e]
                if not id then next_id=next_id+1;id=tostring(next_id);ids[e]=id end
                units[id]=e
                local label=(e.is_boss and "Boss: " or "")..display_name(e).." "..math.floor(e.health)
                rows[#rows+1]={id=id,text=label,highlight_tint=Menu.config and Menu.config.highlight_tint,
                    trailing_icons={action_icon("move",false),action_icon("attack",false)}}
                signature[#signature+1]=id..":"..#label..":"..label
                count=count+1
            end
        end
        rows[#rows+1]={id="free_camera",text="Free Camera"}
        rows[#rows+1]={id="end",text="End enemy phase"}
        return rows,table.concat(signature,"|"),count
    end
    -- Only evaluate pathfinding/attack geometry for the actual viewport.
    -- Large debug maps should not run hundreds of expensive checks every tick.
    local function update_visible(rows,first,visible)
        local changed=false
        for i=first,math.min(#rows,first+visible-1) do
            local row=rows[i]
            if row.trailing_icons then
                local e=units[row.id]
                local move,attack=availability(m,e,used[e])
                if row.trailing_icons[1].enabled~=move or row.trailing_icons[2].enabled~=attack then
                    row.trailing_icons[1].enabled=move;row.trailing_icons[2].enabled=attack
                    changed=true
                end
            end
        end
        return changed
    end
    while running(m) do
        local has_target=false
        for _,session in pairs(m.player_sessions) do if Rules.target_live(m,session) then has_target=true;break end end
        if not has_target then break end
        local rows,signature,count=roster_rows()
        if count==0 then break end
        update_visible(rows,1,4)
        local function refresh(st,full)
            if full then
                local new_rows,new_signature=roster_rows()
                if signature~=new_signature then
                    signature=new_signature
                    Menu.set_rows(m.commander_player.id,new_rows,true)
                end
            end
            local visible=(st.scroll_render_layout or st.layout or {}).visible_rows or 4
            if update_visible(st.rows,st.top_index or 1,visible) then Menu.refresh(m.commander_player.id) end
        end
        local id=select(m,"Choose Piece",rows,function(choice,skip_camera)
            preview(m,choice=="free_camera" and m.boss or units[choice],nil,nil,nil,skip_camera)
        end,true,refresh)
        local e=units[id]
        if not id or id=="end" then break end
        if id=="free_camera" then
            survey_piece(m,m.boss)
        elseif e and Rules.controlled(m,e) then
            local status=used[e] or {};used[e]=status
            -- Stay on the selected piece after moving/aiming. Back alone
            -- returns to the roster. Spent commands stay visible but disabled.
            while running(m) and Rules.controlled(m,e) do
                local can_move,can_attack=availability(m,e,status)
                local highlight=Menu.config and Menu.config.highlight_tint
                local actions={
                    {id="move",text="Move",enabled=can_move,highlight_tint=highlight},
                    {id="attack",text="Attack",enabled=can_attack,highlight_tint=highlight},
                    {id="free_camera",text="Free Camera"},
                    {id="back",text="Back"},
                }
                local ability=equipped_ability(m)
                if ability then
                    table.insert(actions,3,{id="darkloid",text=ability.label,
                        enabled=can_use(m,e,status,ability),highlight_tint=highlight})
                end
                local action=select(m,display_name(e),actions,function(_,skip_camera) preview(m,e,nil,nil,nil,skip_camera) end,nil,nil,nil,e)
                if action=="move" and not status.moved and not status.attacked then
                    local moved,back=move_choice(m,e)
                    status.moved=moved or status.moved
                    if back then break end
                elseif action=="attack" and not status.attacked then
                    status.attacked=attack_choice(m,e) or status.attacked
                    if status.attacked then status.done=true end
                elseif action=="darkloid" and ability then
                    darkloid_choice(m,e,status,ability)
                elseif action=="free_camera" then
                    survey_piece(m,e)
                else break end
            end
        end
    end
    Darkloid.clear_munition(m)
    c.active=false;c.resume_player_view=nil;clear(m)
    return live(m)
end

function C.return_to_boss(m)
    local c=m.commander
    if c and live(m) and m.boss and c.camera then c.camera:slide_to(m.boss.x+.5,m.boss.y+.5,m.boss.z,.18) end
end

C.controlled=Rules.controlled
return C
