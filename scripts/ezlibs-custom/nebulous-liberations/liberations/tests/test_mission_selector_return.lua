-- Standalone regression for Liberation Mission Selector return tiles.
-- Run from server root: lua scripts/ezlibs-custom/nebulous-liberations/liberations/tests/test_mission_selector_return.lua
local function same(actual, expected, reason)
    assert(actual == expected, tostring(reason) .. " expected " .. tostring(expected)
        .. " got " .. tostring(actual))
end

local LOG = {}
for _, name in ipairs({"info_data", "error_data", "warn_data", "debug_data", "error", "warn", "info", "debug"}) do
    LOG[name] = function() end
end
LOG.register_subsystem = function() return LOG end
package.preload["scripts/logger/logger"] = function()
    return { register = function() return LOG end }
end

local Direction = {
    to_vector = function(dir)
        local vectors = {
            ["Up"] = {x=-0.5,y=-0.5}, ["Down"] = {x=0.5,y=0.5},
            ["Left"] = {x=-0.5,y=0.5}, ["Right"] = {x=0.5,y=-0.5},
            ["Up Left"] = {x=-1,y=0}, ["Up Right"] = {x=0,y=-1},
            ["Down Left"] = {x=0,y=1}, ["Down Right"] = {x=1,y=0},
        }
        return vectors[dir]
    end,
}
package.preload["scripts/ezlibs-scripts/direction"] = function() return Direction end
local registered_event, chosen = nil, "mission:DEBUGLIB"
package.preload["scripts/ezlibs-scripts/eznpcs/eznpcs"] = function()
    return { add_event = function(event) registered_event = event end }
end
package.preload["scripts/net-games/menuAPI/main"] = function()
    return {
        select = function(_, spec)
            same(spec.type, "profile_list", "menu type")
            same(spec.profile.mug_state, "IDLE", "mugshot state")
            same(spec.profile_layout, "inline", "single profile layout")
            assert(spec.title=="Liberations - Solo" or spec.title=="Liberations","mission menu title")
            same(spec.profile.lines, nil, "no details")
            same(spec.on_move, nil, "no profile replacement on selection")
            same(spec.auto_cancel, true, "automatic Cancel")
            same(spec.scrollbar, true, "selection scrollbar")
            return chosen
        end,
    }
end

async = function(callback) return callback() end
await = function(value) return value end
local object = { id=272, x=10.25, y=20.75, z=3,
    custom_properties = {Direction="Down Left"} }
local player_areas = {P="default"}
local transfer_events = {}
Net = {
    on=function() end,
    list_areas = function() return {"default", "DEBUGLIB", "LiberationEasyMode", "liberation_clone"} end,
    get_area_name = function(area) return area end,
    list_objects = function(area)
        return area ~= "default" and {"config", "spawn", "boss", "hole"} or {} end,
    get_object_by_id = function(area, id)
        if area == "default" and id == 272 then return object end
        if area ~= "default" and id == "config" then return {
            type="Liberation Config", custom_properties={
                ["Liberation Tileset"] = "test.tsx", ["Target Phase Count"] = "10", ["Target Player Count"] = "3", ["Minimum Target Phase Count"] = "1", ["Max Order Points"] = "40"
            }
        } end
        if area ~= "default" and id == "spawn" then
            return { name="Spawn", type="Spawn Point" }
        end
        if id == "boss" then return {type="Boss Dark Panel"} end
        if id == "hole" then return {type="Dark Hole"} end
        return nil
    end,
    get_player_area = function(id) return player_areas[id] end,
    get_player_position = function() return {x=1,y=2,z=3} end,
    is_player = function() return true end,
    get_spawn_position = function() return {x=90.5,y=91.5,z=0} end,
    transfer_player = function(id, area, warp, x, y, z)
        transfer_events[#transfer_events+1] = {player=id,area=area,x=x,y=y,z=z}
        player_areas[id] = area
        return true
    end,
}

local shared_instances = {}
local EzMapInstance = {
    create = function(base, name)
        local record = {id=name, area_id=name, base_area_id=base}
        shared_instances[name] = record
        return record
    end,
    transfer_player = function(area, id, x,y,z,warp,direction)
        return Net.transfer_player(id,area,warp,x,y,z,direction)
    end,
    remove = function(name) shared_instances[name]=nil; return true end,
    get_for_player = function() return nil end,
}
package.preload["scripts/activityAPI/map"] = function() return EzMapInstance end
local auto_ready=true
local pending_ready={}
local messages={}
package.preload["scripts/ezlibs-custom/nebulous-liberations/player"] = function()
    return {new = function(_, id) return { id=id, disconnected=false,
       say=function(_,msg) messages[#messages+1]=msg end,
       question_with_mug=function() return {and_then=function(cb)
           if auto_ready then cb(1) else pending_ready[id]=cb end
       end} end,
    } end}
end
local latest_instance
package.preload["scripts/ezlibs-custom/nebulous-liberations/liberations/instance"] = function()
    return {new = function(_, base, area, players, _, _, commander, settings)
        latest_instance = {
            area_id = area, base_area_id = base, players=players,
            pending_transfer_players = {},
            get_spawn_position = function() return {id=20,x=5.5,y=6.5,z=0} end,
            get_next_spawn_from_object = function(_,id) if id>=27 then return {id=20,x=5.5,y=6.5,z=0} end;return {id=id+1,x=5.5+(id-19),y=6.5,z=0} end,
            get_players = function(self)
                local roster={}
                for _,p in ipairs(self.players) do roster[#roster+1]=p end
                if self.commander_player then roster[#roster+1]=self.commander_player end
                return roster
            end,
            commander_player=commander,commander_id=commander and commander.id,
            boss_definitions=commander and {{}} or {},
            boss=commander and {id=commander.id,player_id=commander.id,x=8,y=9,z=0,direction="Down Left"},
            versus_settings=settings,
            prepare_versus_cleanup=function() end,
            clean_up = function() return {
                and_then = function(callback) callback() end
            } end,
        }
        return latest_instance
    end}
end
local EzParty=require("scripts/activityAPI/party")
package.preload["scripts/ezlibs-custom/nebulous-liberations/liberations/validation"] =
    function() return {report=function() end} end
package.preload["scripts/ezlibs-custom/nebulous-liberations/liberations/panel_registry"] =
    function() return {register=function() end} end
package.preload["scripts/ezlibs-custom/nebulous-liberations/liberations/tileset_embedder"] = function()
    return { run = function() return { and_then = function() end } end }
end

local Selector = require("scripts/ezlibs-custom/nebulous-liberations/liberations/mission_selector")
-- Real rendered overview is covered by test_input_owner; this fixture drives
-- the NPC launch flow synchronously and therefore stubs the overview promise.
local PartyMenu=require("scripts/ezlibs-scripts/ezparty-menu")
PartyMenu.overview=function(pid,build,valid)
    assert(valid())
    local rows=build()
    local party=EzParty.get_for_player(pid)
    local roster=rows[1]
    if party and party.visibility=="private" then
        assert(rows[1].text=="Invite Code:" and rows[1].right==party.invite_code and rows[1].selectable==false)
        roster=rows[2]
    end
    assert(roster.roster and roster.selectable==false)
    for _,row in ipairs(rows) do
        if row.id=="missions" then
            if row.enabled then return "missions" end
            assert(row.text=="Host selects mission");return nil
        end
    end
end

local missions = Selector.available_missions()
same(#missions, 2, "base missions only")
same(missions[1].id, "LiberationEasyMode", "sorted missions")
same(missions[2].max_order_points, 40, "configured OP")
same(missions[2].boss_panels, 1, "boss count")
same(missions[2].dark_holes, 1, "dark hole count")
same(missions[2].configured_phases, 10, "configured phases")
local reference_npc = {placeholder_id=272, x=99, y=99, z=0,
    direction="Up Right", placeholder_custom_properties={Direction="Up Right"}}
local cases = {
    ["Up"] = {-1,-1}, ["Down"] = {1,1},
    ["Left"] = {-1,1}, ["Right"] = {1,-1},
    ["Up Left"] = {-1,0}, ["Up Right"] = {0,-1},
    ["Down Left"] = {0,1}, ["Down Right"] = {1,0},
}
for dir, step in pairs(cases) do
    object.custom_properties.Direction = dir
    local dest, err = Selector.return_destination_for_npc(reference_npc, "default")
    assert(dest, err)
    same(dest.area_id, "default", "return area " .. dir)
    same(dest.x, 10.5 + step[1], "return x " .. dir)
    same(dest.y, 20.5 + step[2], "return y " .. dir)
    same(dest.z, 3, "return z " .. dir)
end
object.custom_properties.Direction = "Invalid"
local no_return = Selector.return_destination_for_npc(reference_npc, "default")
same(no_return, nil, "invalid direction must use fallback")
object.custom_properties.Direction = "Down Left"

local Menu=require("scripts/net-games/menuAPI/main")
local menus,mode_specs={},{}
local guarded={}
Menu.get_state=function(id) return menus[id] end
Menu.open=function(id,spec)
    mode_specs[#mode_specs+1]=spec
    local parent=menus[id]
    local st={spec=spec,rows=spec.rows,parent=parent}
    local session={alive=true}
    st.control_session=session
    function session:is_alive() return self.alive end
    function session:close()
        if not self.alive then return true end
        while menus[id] and menus[id]~=st do
            menus[id].control_session:close()
        end
        if menus[id]~=st then return false end
        menus[id]=parent;self.alive=false
        if spec.on_close then spec.on_close(st.reason or "closed",st) end
        return true
    end
    menus[id]=st
    return st
end
-- Exercise the production live view with the test's simulated menu stack.
Menu.live=function(id,spec)
    spec.rows,spec.title=spec.build_rows()
    if not spec.rows then return nil end
    local st=Menu.open(id,spec)
    if not st then return nil end
    st.player_id,st.cursor=id,1
    function st.control_session:is_current() return menus[id]==st end
    st.view=require("scripts/net-games/menuAPI/live").new(Menu,st,spec)
    return st
end
Menu.set_title=function(id,title) assert(menus[id]);menus[id].spec.title=title;return true end
Menu.set_rows=function(id,rows) assert(menus[id]);menus[id].rows=rows;return true end
Menu.guard_inputs=function(id,st) assert(menus[id]==st);guarded[id]=(guarded[id] or 0)+1;return true end
Menu.close=function(id,opts)
    local st=menus[id];if not st then return false end
    st.reason=opts and opts.reason
    return st.control_session:close()
end
Menu.open_settings=function(id,spec,done)
    return require("scripts/net-games/menuAPI/settings").open(Menu,id,spec,done)
end
Menu.open_number=function(id,spec,done)
    return require("scripts/net-games/menuAPI/number_editor").open(Menu,id,spec,done)
end
local function row(id,choice)
    for _,r in ipairs(assert(menus[id]).rows) do if r.id==choice then return r end end
    error("missing row "..choice)
end
local function select_row(id,choice,stale)
    local st=assert(menus[id])
    local r=row(id,choice)
    assert(stale or r.enabled~=false,"disabled row")
    if st.spec.on_confirm then
        local handled=st.spec.on_confirm(r,1,st)
        if handled then return end
    end
    if st.spec.on_select then st.spec.on_select(r,1,st) end
    if menus[id]==st and st.spec.close_on_select then Menu.close(id,{reason="select"}) end
end
local function adjust(id,choice,delta)
    local st=assert(menus[id])
    assert(st.spec.on_horizontal(row(id,choice),1,delta,st))
end

local Plugin = require("scripts/ezlibs-custom/nebulous-liberations/main")
same(registered_event.name, "Liberation Mission Selector", "event registration")
Plugin.handle_player_request("P")
chosen = nil
registered_event.action(reference_npc, "P")
same(latest_instance, nil, "cancel must not launch")
local original_list = Net.list_areas
Net.list_areas = function() return {"default"} end
registered_event.action(reference_npc, "P")
same(latest_instance, nil, "empty list must not launch")
Net.list_areas = original_list
chosen = "mission:DEBUGLIB"
registered_event.action(reference_npc, "P")
assert(menus.P.spec.title=="Mission Ready Check" and not latest_instance,"solo waits for ready")
select_row("P","ready")
same(latest_instance.return_destination.area_id, "default", "instance destination")
same(latest_instance.return_destination.x, 10.5, "instance return x")
same(latest_instance.return_destination.y, 21.5, "instance return y")
same(latest_instance.return_destination.z, 3, "instance return z")
-- Inspect only the local cleanup callback to test the existing teardown
-- without introducing a new runtime export/API.
local remove_instance
for idx=1,30 do
    local name, value = debug.getupvalue(Plugin.on_tick,idx)
    if not name then break end
    if name == "remove_instance" then remove_instance=value break end
end
assert(type(remove_instance)=="function", "Could not access cleanup callback")
remove_instance("liberation_P")
local returned = transfer_events[#transfer_events]
same(returned.area,"default","selector return area")
same(returned.x,10.5,"selector return center x")
same(returned.y,21.5,"selector return center y")
same(returned.z,3,"selector return elevated z")

-- Gates and other existing launchers pass no return override, and therefore
-- must keep the original spawn-based return flow.
player_areas.P = "default"
Plugin.start_game_for_player("P", "DEBUGLIB")
select_row("P","ready")
same(latest_instance.return_destination, nil, "gate has no override")
remove_instance("liberation_P")
returned = transfer_events[#transfer_events]
same(returned.area,"default","gate return area")
same(returned.x,90.5,"gate fallback x")
same(returned.y,91.5,"gate fallback y")
same(returned.z,0,"gate fallback z")

-- If the selector source area disappears, keep the old configured/fallback
-- respawn logic instead of transferring into an unloaded area.
player_areas.P = "default"
Plugin.start_game_for_player("P", "DEBUGLIB", {
    area_id="missing-source", x=33.5, y=34.5, z=1,
})
select_row("P","ready")
remove_instance("liberation_P")
returned = transfer_events[#transfer_events]
same(returned.area,"default","missing source fallback area")
same(returned.x,90.5,"missing source fallback x")

-- Party launches share the selector's captured return tile and all present
-- members return there, without relying on global mutable return settings.
player_areas.P = "default"
player_areas.Q = "default"
Plugin.handle_player_request("Q")
local invite=assert(EzParty.invite("P","Q",{area_id="default"}))
assert(EzParty.accept("Q",invite.id))
local before_guest=#transfer_events
registered_event.action(reference_npc,"Q")
assert(#transfer_events==before_guest,"guest Prog action cannot launch")
registered_event.action(reference_npc,"P")
assert(#transfer_events==before_guest)
select_row("P","ready");assert(#transfer_events==before_guest)
select_row("Q","ready")
same(#latest_instance.players,2,"party player count")
remove_instance("liberation_P")
local n = #transfer_events
same(transfer_events[n].player,"Q","party second return player")
same(transfer_events[n].x,10.5,"party second return x")
same(transfer_events[n-1].player,"P","party first return player")
same(transfer_events[n-1].y,21.5,"party first return y")

-- Actual readiness callbacks must not transfer before all accept or after cancellation.
local EzLobby=require("scripts/activityAPI/lobby")
player_areas.P="default"; player_areas.Q="default"
auto_ready=false
local count=#transfer_events
assert(not Plugin.start_game_for_player("Q","DEBUGLIB"),"guest cannot launch")
assert(Plugin.start_game_for_player("P","DEBUGLIB"))
assert(#transfer_events==count and EzLobby.get_for_player("P").state=="open")
select_row("Q","cancel")
assert(#transfer_events==count and not EzLobby.get_for_player("P"))
assert(Plugin.start_game_for_player("P","DEBUGLIB"))
local stale=menus.Q.spec.on_select
EzLobby.on_tick(121)
assert(not EzLobby.get_for_player("P") and not menus.P and not menus.Q)
stale({id="ready"}); assert(#transfer_events==count)
assert(Plugin.start_game_for_player("P","DEBUGLIB"))
assert(row("P","ready").right=="0/2" and row("Q","member:P").right=="Waiting")
assert(row("Q","member:P").selectable==false)
select_row("Q","ready")
assert(row("P","ready").right=="1/2" and row("P","member:Q").right=="Ready")
select_row("Q","ready")
select_row("P","ready")
assert(#transfer_events==count and row("Q","member:P").right=="Ready")
select_row("Q","ready"); assert(#transfer_events==count+2 and not menus.P and not menus.Q)
remove_instance("liberation_P")
assert(not EzLobby.get_for_player("P") and EzParty.same_party("P","Q"))
print("Mission Selector return and readiness tests passed (8 directions + solo/party/gate/fallback teardown + cancel/timeout/ready toggling)")

-- Solo mission selection with a stale, unrelated party and waiting queue.
player_areas.P="default";player_areas.Q="default"; auto_ready=true
local previous=assert(EzParty.create("P",{activity="tournament",visibility="public"}))
assert(EzParty.join("Q",previous.id))
local board=assert(EzLobby.create("tournament",{persistent=true,require_ready=false}))
assert(EzLobby.join(board.id,"P"))
assert(Plugin.start_game_for_player("P","DEBUGLIB"))
select_row("P","ready")
assert(#latest_instance.players==1 and not EzParty.get_for_player("P"))
assert(EzParty.get(previous.id).leader_id=="Q")
assert(#EzLobby.get(board.id).player_ids==0)
remove_instance("liberation_P");EzLobby.finish(board.id)
print("Cross-activity solo Liberation admission passed")

-- Versus uses actual ActivityAPI admission, moves the selected player to the
-- boss, and retains the usual Spawn chain for the remaining liberators.
package.loaded["scripts/ezlibs-custom/nebulous-liberations/liberations/versus_battle"]={
    valid_hp=function(v) local n=tonumber(v);if n and n>0 and n<=9999 and n==math.floor(n) then return n end end,
    snapshot=function() return true end,
}
player_areas.P="default";player_areas.Q="default"
Net.get_player_name=function(id) return id end
auto_ready=false
local versus_party=assert(EzParty.create("P",{activity="nebulous-liberations",max_members=9,visibility="public"}))
assert(EzParty.join("Q",versus_party.id))
count=#transfer_events
assert(Plugin.start_game_for_player("P","LiberationEasyMode",nil,{commander_id="Q",boss_hp=1600,liberator_hp=600}))
assert(#transfer_events==count)
pending_ready.Q(1)
assert(#transfer_events==count+2)
same(#latest_instance.players,1,"one liberator")
same(latest_instance.commander_id,"Q","human boss")
same(latest_instance.versus_settings.boss_hp,1600,"boss HP passed to instance")
same(transfer_events[count+1].x,5.5,"liberator uses Spawn")
same(transfer_events[count+2].x,8.5,"boss uses authored boss tile")
same(transfer_events[count+2].y,9.5,"boss uses authored boss tile Y")
assert(EzLobby.owns("Q",latest_instance.lobby_id,"nebulous-liberations","player","active"))
remove_instance("liberation_P")
assert(not EzLobby.get_for_player("P") and not EzLobby.get_for_player("Q"))
print("Versus launch regression passed: real ActivityAPI, separate roles, boss spawn and HP settings")

-- Host mode selection and self-assigned teams: use real ActivityAPI with
-- an in-memory MenuAPI fixture (no client assets needed).
local function create_players(prefix,count)
    local ids={}
    for i=1,count do
        local id=prefix..i
        ids[i]=id;player_areas[id]="default";Plugin.handle_player_request(id)
    end
    local party=assert(EzParty.create(ids[1],{activity="nebulous-liberations",max_members=9,visibility="public"}))
    for i=2,count do assert(EzParty.join(ids[i],party.id)) end
    return ids,party
end
local ids,party=create_players("N",9)
local host=ids[1]
count=#transfer_events
assert(not Plugin.start_game_for_player(host,"LiberationEasyMode"),"9-player cooperative blocked")
assert(#transfer_events==count and not EzLobby.get_for_player(host))
-- Area overrides are real Tiled string properties; the editor starts from
-- the resolved default without manufacturing an HP override.
Net.get_area_custom_property=function(area,key)
    if area=="LiberationEasyMode" then
        if key=="Versus Boss HP" then return "1700" end
        if key=="Versus Liberator HP" then return "500" end
    end
end
mode_specs={}
assert(Plugin.choose_mode_for_player(host,"LiberationEasyMode"))
assert(#mode_specs==1 and mode_specs[1].title=="Liberation Setup")
same(row(host,"mode").value,"PvP","9-player mode forced to PvP")
adjust(host,"mode",-1)
same(row(host,"mode").value,"PvP","cannot switch full party to PvE")
same(row(host,"boss_hp").value,"Map 1700","resolved boss default")
same(row(host,"liberator_hp").value,"Map 500","resolved liberator default")
adjust(host,"boss_hp",1);adjust(host,"liberator_hp",1)
same(row(host,"boss_hp").value,"1800","quick boss adjustment")
same(row(host,"liberator_hp").value,"600","quick liberator adjustment")
-- Opening exact editor and canceling must preserve the draft, not publish.
select_row(host,"boss_hp")
same(menus[host].spec.title,"Set Boss Max HP","precise editor")
Menu.close(host,{reason="cancel"})
same(row(host,"boss_hp").value,"1800","cancel exact edit retains value")
select_row(host,"continue")
for _,id in ipairs(ids) do assert(menus[id] and menus[id].spec.title=="Choose Your Team") end
local l=EzLobby.get_for_player(host)
same(l.max_players,9,"versus lobby capacity")
assert(not l.ready[host] and not l.settings.commander_id,"no automatic host role or ready")
assert(#transfer_events==count)
-- A second player confirms an already occupied boss row from a stale view.
select_row(ids[2],"boss")
assert(row(ids[3],"boss").enabled==false)
select_row(ids[3],"boss",true)
same(row(ids[3],"your_team").text,"Your team: None","no second boss")
-- The current boss can change sides, freeing that seat for the host.
select_row(ids[2],"liberator")
select_row(host,"boss")
for i=3,9 do select_row(ids[i],"liberator") end
same(row(host,"liberator").right,"8/8","full liberation team")
assert(row(host,"liberator").enabled==false)
for i=2,9 do select_row(ids[i],"ready") end
assert(#transfer_events==count,"must wait on host ready")
-- Only the host can edit the live lobby. Stale guest actions cannot open it.
menus[ids[2]].spec.on_select({id="edit_rules"})
assert(menus[ids[2]].spec.title=="Choose Your Team")
-- A ready player can unready and has to confirm again.
select_row(ids[2],"ready")
select_row(host,"ready")
assert(#transfer_events==count)
select_row(ids[2],"ready")
assert(#transfer_events==count+9)
same(latest_instance.commander_id,host,"host chose boss")
same(#latest_instance.players,8,"8 liberators")
same(latest_instance.versus_settings.boss_hp,1800,"host boss HP")
same(latest_instance.versus_settings.liberator_hp,600,"host liberator HP")
same(transfer_events[count+1].x,8.5,"host boss spawn")
same(transfer_events[count+2].x,5.5,"first liberator spawn")
same(transfer_events[count+9].x,12.5,"eighth liberator spawn")
for _,id in ipairs(ids) do assert(not menus[id]);assert(EzLobby.owns(id,latest_instance.lobby_id,"nebulous-liberations","player","active")) end
remove_instance("liberation_"..host)
for _,id in ipairs(ids) do assert(not EzLobby.get_for_player(id));player_areas[id]="default" end

-- Once the ninth member leaves, the exact same party can launch co-op
-- with all eight members, no player boss and all eight spawn points.
assert(EzParty.leave(ids[9]))
auto_ready=true;count=#transfer_events
assert(Plugin.choose_mode_for_player(host,"LiberationEasyMode"))
same(row(host,"mode").value,"PvE","cooperative initial mode")
same(row(host,"continue").text,"Ready Check","PvE action label")
select_row(host,"continue")
for i=1,8 do
    local id=ids[i]
    assert(menus[id].spec.title=="Mission Ready Check")
    assert(row(id,"ready").right=="0/8")
    for _,r in ipairs(menus[id].rows) do
        assert(r.id~="liberator" and r.id~="boss" and r.id~="boss_hp" and r.id~="liberator_hp" and r.id~="edit_rules")
    end
end
assert(#transfer_events==count)
-- Forged PvP choices cannot acquire a role or open a host-rule editor.
menus[host].spec.on_select({id="boss"})
menus[host].spec.on_select({id="edit_rules"})
assert(menus[host].spec.title=="Mission Ready Check")
for i=2,8 do select_row(ids[i],"ready") end
assert(#transfer_events==count and row(host,"ready").right=="7/8")
select_row(host,"ready")
for i=1,8 do assert(not menus[ids[i]]) end
same(#latest_instance.players,8,"8-player co-op")
assert(latest_instance.commander_id==nil and #transfer_events==count+8)
same(transfer_events[count+8].x,12.5,"eighth co-op spawn")
remove_instance("liberation_"..host)
print("PASS: host mode menu, 9-player Versus, unique boss role, ready toggling, eight-player Cooperative")

-- Two players can join either team. All-ready without a boss never starts;
-- changing a team resets that player's own readiness.
local duo=create_players("D",2)
local h,q=duo[1],duo[2]
count=#transfer_events
assert(Plugin.start_game_for_player(h,"LiberationEasyMode",nil,{mode="versus"}))
select_row(h,"liberator");select_row(q,"liberator")
select_row(h,"ready");select_row(q,"ready")
assert(#transfer_events==count)
select_row(q,"boss")
assert(EzLobby.get_for_player(h).ready[h] and not EzLobby.get_for_player(q).ready[q])
select_row(q,"ready")
assert(#transfer_events==count+2 and latest_instance.commander_id==q)
remove_instance("liberation_"..h)
player_areas[h]="default";player_areas[q]="default"
count=#transfer_events
assert(Plugin.start_game_for_player(h,"LiberationEasyMode",nil,{mode="versus",boss_hp=2000,liberator_hp=800}))
select_row(h,"boss");select_row(q,"liberator");select_row(q,"ready")
assert(EzLobby.get_for_player(q).ready[q])
select_row(h,"edit_rules")
assert(menus[h].spec.title=="Versus Rules" and row(q,"ready").enabled==false)
select_row(q,"ready",true)
assert(EzLobby.get_for_player(q).ready[q],"stale ready while editing cannot change readiness")
adjust(h,"boss_hp",1)
same(EzLobby.get_for_player(q).settings.boss_hp,2000,"draft remains private")
Menu.close(h,{reason="cancel"})
assert(EzLobby.get_for_player(q).ready[q],"cancelled draft preserves readiness")
same(row(q,"boss_hp").right,"2000","cancelled draft preserves HP")
select_row(h,"edit_rules")
adjust(h,"boss_hp",1)
adjust(h,"increment",-1)
adjust(h,"liberator_hp",1)
select_row(h,"continue")
local edited=EzLobby.get_for_player(q)
same(edited.settings.boss_hp,2100,"published boss HP")
same(edited.settings.liberator_hp,810,"published liberator HP")
assert(not edited.ready[q] and not edited.ready[h],"settings reset all readiness")
assert(guarded[h] and guarded[q],"each participant input guarded on publication")
same(row(q,"boss_hp").right,"2100","guest live rule summary")
same(row(h,"liberator_hp").right,"810","host live rule summary")
same(row(h,"your_team").text,"Your team: Boss","host role retained")
select_row(h,"ready");assert(#transfer_events==count)
select_row(q,"ready");assert(#transfer_events==count+2)
same(latest_instance.versus_settings.boss_hp,2100,"edited HP reaches instance")
remove_instance("liberation_"..h)
player_areas[h]="default";player_areas[q]="default"
count=#transfer_events
assert(Plugin.start_game_for_player(h,"LiberationEasyMode",nil,{mode="versus"}))
select_row(h,"edit_rules")
select_row(h,"boss_hp")
assert(menus[h].spec.title=="Set Boss Max HP")
EzLobby.on_tick(121)
assert(not menus[h] and not menus[q] and not EzLobby.get_for_player(h),"nested editor destroyed on timeout")
assert(Plugin.start_game_for_player(h,"LiberationEasyMode",nil,{mode="versus"}))
local old_menu=menus[q]
select_row(h,"boss");select_row(q,"cancel")
assert(not menus[h] and not menus[q] and not EzLobby.get_for_player(h))
old_menu.spec.on_select({id="boss"})
assert(#transfer_events==count)
assert(Plugin.start_game_for_player(h,"LiberationEasyMode",nil,{mode="versus"}))
EzLobby.on_tick(121)
assert(not menus[h] and not menus[q] and not EzLobby.get_for_player(h) and #transfer_events==count)
assert(Plugin.start_game_for_player(h,"LiberationEasyMode",nil,{mode="versus"}))
EzLobby.handle_disconnect(q)
assert(not menus[h] and not menus[q] and not EzLobby.get_for_player(h))
print("PASS: two-player teams, empty boss blocked, role switch resets ready, cancel/timeout/disconnect cleanup")


-- MenuAPI may synchronously call on_close("draw_error") while opening.
-- The initiating host gets one failure message, not a cancellation plus
-- a second opening-error textbox. No recruit menu or reservation survives.
local retry_duo=create_players("R",2)
local rh,rq=retry_duo[1],retry_duo[2]
local normal_open=Menu.open
Menu.open=function(id,spec)
    if id==rq then
        spec.on_close("draw_error")
        return nil,"injected menu renderer error"
    end
    return normal_open(id,spec)
end
local before_messages=#messages
count=#transfer_events
assert(not Plugin.start_game_for_player(rh,"LiberationEasyMode",nil,{mode="versus"}))
assert(#messages==before_messages+1,"opening failure must report exactly one textbox")
same(messages[#messages],"Unable to open team selection. Please try again.","opening failure message")
assert(not menus[rh] and not menus[rq] and not EzLobby.get_for_player(rh) and not EzLobby.get_for_player(rq))
assert(#transfer_events==count)
before_messages=#messages
assert(not Plugin.start_game_for_player(rh,"LiberationEasyMode"))
assert(#messages==before_messages+1)
same(messages[#messages],"Unable to open ready check. Please try again.","PvE opening failure message")
assert(not menus[rh] and not menus[rq] and not EzLobby.get_for_player(rh) and not EzLobby.get_for_player(rq))
assert(#transfer_events==count)
Menu.open=normal_open
assert(Plugin.start_game_for_player(rh,"LiberationEasyMode",nil,{mode="versus"}))
assert(menus[rh] and menus[rq])
select_row(rq,"cancel")
assert(not menus[rh] and not menus[rq] and not EzLobby.get_for_player(rh))
print("PASS: opening failure emits one host message, releases all reservations and can be retried")

-- The cooperative ready lobby is cancelled on disconnect, not silently
-- shortened. All participants' menu/session handles are released.
assert(Plugin.start_game_for_player(rh,"LiberationEasyMode"))
select_row(rh,"ready")
EzLobby.handle_disconnect(rq)
assert(not menus[rh] and not menus[rq] and not EzLobby.get_for_player(rh) and #transfer_events==count)
print("PASS: cooperative ready check disconnect cleanup")

-- Use the real shared kick menu and ActivityAPI mutation with fake drawing.
Async=Async or {}
Async.create_promise=function(run) run(function() end);return {} end
local kick_duo=create_players("K",2)
local kh,kq=kick_duo[1],kick_duo[2]
count=#transfer_events
assert(Plugin.start_game_for_player(kh,"LiberationEasyMode"))
select_row(kq,"ready")
select_row(kh,"kick_member")
assert(menus[kh].spec.title=="Kick member" and row(kq,"ready").enabled==false)
select_row(kh,"back")
assert(menus[kh].spec.title=="Mission Ready Check" and row(kq,"ready").enabled~=false)
assert(row(kh,"member:"..kq).right=="Ready")
select_row(kh,"kick_member")
local target=menus[kh].rows[1].id
assert(target:sub(1,5)=="kick:")
select_row(kh,target)
assert(menus[kh].spec.title=="Kick this member?")
select_row(kh,"confirm_kick")
assert(not menus[kh] and not menus[kq] and not EzLobby.get_for_player(kh) and not EzLobby.get_for_player(kq))
assert(not EzParty.same_party(kh,kq) and #transfer_events==count)
assert(Plugin.start_game_for_player(kh,"LiberationEasyMode"))
select_row(kh,"ready")
assert(#transfer_events==count+1)
remove_instance("liberation_"..kh)
print("PASS: cooperative kick submenu cancel, confirmed removal, frozen lobby cleanup, and solo retry")
