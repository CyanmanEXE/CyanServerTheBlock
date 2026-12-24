-- Runs the real Mission interaction methods with mocked native control.
local prefix="scripts/ezlibs-custom/nebulous-liberations/liberations/"
local function mock(name,t) package.loaded[name]=t end
local log=setmetatable({}, {__index=function()return function()end end})
log.register_subsystem=function() return log end
mock("scripts/logger/logger",{register=function()return log end})
local active,captured,widget=false,false,false
local opens,clears,selects,releases=0,0,0,0
local Control={
    is_free_camera_active=function()return false end,
    get_camera_controller=function()return {exit_remaining=0}end,
    get_active=function() return active and {} or nil end,
    has_capture=function(_,owner) assert(owner=="liberation:turn");return captured end,
    acquire_capture=function() assert(not captured); captured=true;return true end,
    release_capture=function() captured=false;releases=releases+1;return true end,
}
mock("scripts/player-interface/main",Control)
mock(prefix.."free_camera",{handle=function()return false end})
for _,name in ipairs({"player_session","enemy","enemy_helpers","dark_hole_spawns","panel_encounters","loot","preloader","enemy_config","battle_scale","numbered_properties","enemy_templates","logger","camera_sequence","points_gauge","hp_indicators"}) do mock(prefix..name,{}) end
mock(prefix.."panel_registry",{is_liberatable=function()return true end})
mock("scripts/ezlibs-scripts/ezmemory",{})
mock("scripts/ezlibs-scripts/helpers",{})
Net={is_player_in_widget=function() return widget end,is_player=function()return true end,
    get_object_by_id=function()return {x=1,y=0,z=0}end}
local Mission=require(prefix.."instance")
local pending
local player={id="P",x=0,y=0,z=0,select_mission_option=function(_,labels,title)
    assert(captured and not active);opens=opens+1;active=true
    return {and_then=function(fn)pending=fn end}
end}
local panel={x={1},y={0},z=0,visual_gid=1}
local session={player=player,ability={},is_active=function()return true end,
    selection={select_panel=function(self,p)assert(p==panel);self.root_panel=p;selects=selects+1 end,
        clear=function(self)self.root_panel=nil;clears=clears+1 end}}
local m=setmetatable({area_id="mission",player_sessions={P=session},enemies={},get_panel_at=function(_,x,y,z)if x==1 then return panel end end},{__index=Mission})
local function object()m:handle_object_interaction("P",1,0)end
local function tile()m:handle_tile_interaction("P",0,0,0,0)end
local function cancel(value) local f=assert(pending);pending=nil;active=false;f(value)end
object()
assert(opens==1 and selects==1 and captured and active)
object();tile();object()
assert(opens==1 and selects==1 and clears==0 and releases==0 and session.selection.root_panel==panel)
-- Even after the managed menu closes, the turn capture belongs to the
-- outstanding action; no native packet may steal it before the callback.
active=false;object();tile()
assert(opens==1 and captured and clears==0)
cancel(2)
assert(not captured and clears==1 and releases==1)
tile();assert(opens==2 and captured)
cancel(1);assert(not captured)
widget=true;tile();object();assert(opens==2)
widget=false;active=true;tile();object();assert(opens==2)
active=false;object();assert(opens==3);cancel(2)
print("PASS: real tile/object interaction handlers preserve existing panel selection and turn capture, reject native/managed UI overlap, and reopen after cancellation")

-- Shadowstep grace uses the real movement tick and collision restore.
local camera=require(prefix.."free_camera")
camera.poll_waiting=function()end
camera.update_hint=function()end
camera.can_activate=function()return false end
local registry=require(prefix.."panel_registry")
registry.is_shadowstep=function(gid)return gid==1 end
Net.get_player_position=function()return player end
local excluded=false
Net.exclude_object_for_player=function(_,id)assert(id==1);excluded=true end
Net.include_object_for_player=function(_,id)assert(id==1);excluded=false end
m.players={player};m.catalog_spawn_entries={};m.emote_timer=100;m.begin_started=true;m.phase=1
session.health=100;session.ability.name="Shadowstep";session.shadowsteps={}
panel.id=1;panel.x=1;panel.y=0
local current=panel
m.get_panel_at=function(_,x,y,z) if math.floor(x)==1 and math.floor(y)==0 and z==0 then return current end end
local function tick(moving,dt) player.moved=moving;m:on_tick(dt or .03) end
local function tap()
    tick(true);assert(excluded)
    m:handle_tile_interaction("P",1,0,0,0)
    assert(session.shadow_intent and not captured and not active)
end
tap();tick(true);object();tick(false)
assert(not excluded and opens==4 and session.selection.root_panel==panel)
cancel(2)
tick(true);object();assert(session.shadow_intent and not captured)
tick(false);assert(opens==5 and captured);cancel(2)
tap();tick(true,.09);object();tick(false,.04)
assert(not session.shadow_intent and not captured and opens==5)
tap();player.x=1;tick(false);player.x=0;tick(false)
tap();player.y=1;tick(false);player.y=0
tap();session.completed_turn=true;tick(false);session.completed_turn=false
tap();widget=true;tick(false);widget=false
tap();m.phase=2;tick(false)
tap();current={id=1,x=1,y=0,z=0,visual_gid=1};tick(false);current=panel
tap();m.enemies={{x=1,y=0,z=0}};tick(false);m.enemies={}
tap();session.selection.root_panel=panel;tick(false);session.selection.root_panel=nil
assert(not session.shadow_intent and not captured and opens==5)
object();assert(opens==6 and captured and not session.shadow_intent);cancel(2)
print("PASS: Shadowstep grace, collision restore, duplicate deadline, origin, turn, widget, phase, replacement, occupancy, reservation and immediate stationary input")
tap();tick(false);assert(opens==7 and captured)
current=nil;cancel(0);assert(not captured and not session.selection.root_panel)
print("PASS: confirming a vanished Shadowstep target releases input without starting a battle")
