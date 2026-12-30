-- Run from the server root in a fresh Lua process.
local R="scripts/ezlibs-custom/nebulous-liberations/liberations/"
local E="scripts/ezlibs-scripts/"
local L=require(R.."linked_rooms")
local function noop() end
local function stub(key,t) package.loaded[key]=t or {} end
local logger={info=noop,info_data=noop,error_data=noop}
logger.register_subsystem=function() return logger end
stub("scripts/logger/logger",{register=function()return logger end})
stub("scripts/player-interface/main",{get_active=noop,is_free_camera_active=noop,has_capture=noop,release_capture=noop})
stub(E.."ezpress",{apply_map_property=noop})
stub(E.."ezbus",{emit=noop})
stub(E.."object_registry",{register_handler=noop})
stub(E.."eztriggers/eztriggers")
stub(E.."ezwarps/default_spawn_guard",{ensure_default_spawn=noop})
stub(E.."ezwarps/arrow_animation_factory",function()return {}end)
stub(E.."ezwarps/log_in_animation",function()return {}end)
for _,name in ipairs({"fall_in","lev_beast_in","lev_beast_out","fall_off_2"})do stub(E.."ezwarps/"..name.."_animation") end
stub(E.."json")
stub(E.."ezmemory")
stub(E.."helpers")
for _,k in ipairs({"darkloid","player_session","enemy_helpers","dark_hole_spawns","loot","enemy_templates","logger","camera_sequence","points_gauge","panel_registry","battle_scale","numbered_properties"})do stub(R..k) end
stub(R.."phase_banner",{clear=noop,wait=function(r,_,n) assert(n==2 and r.phase==1) end})
stub(R.."enemy",{is_alive=function()return false end})
stub(R.."free_camera",{close_all=noop,finish=noop})
stub(R.."panel_flicker",{preload=noop,clear=noop})
stub(R.."hp_indicators",{remove_player=noop,enter_room=noop,destroy=noop,remove_enemy=noop})
stub(R.."panel_encounters",{clear_mission_encounter_assets=noop})
local prepared={}
stub(R.."preloader",{clear=noop,forget_player=noop,prepare_player=function(area,id)
    prepared[id]=area
end})
stub(R.."enemy_config",{clear_area=noop})
stub(R.."player_selection",{new=function(_,r)return {instance=r,clear=noop}end})
local function obj(id,k,x,dest)
    return {id=id,type=k,x=x,y=1.5,z=0,custom_properties={["Target Area"]=dest,["Target Object"]="2",["Activation Radius"]="0.65"}}
end
local bases={A={obj(1,"Liberation Config"),obj(2,"Radius Warp",2.5,"B"),obj(3,"Custom Warp",4,"B")},
             B={obj(1,"Liberation Config"),obj(2,"Radius Warp",6.5,"A"),obj(3,"Interact Warp",5,"A")}}
local roster,clones={},{}
local bad=false
Net={list_areas=function()return {"A","B","public","liberation_p__room_2"} end,
    get_area_name=function(id)return id end,get_area_custom_property=function(_,k)if k=="Liberation Areas" then return "B" end end,
    list_objects=function()return {1,2,3}end,get_object_by_id=function(id,key)return bases[id][key] end,
    clone_area=function(base,id)assert(not clones[id]);clones[id]=base end,
    list_bots=function()return {}end,remove_area=function(id)if bad then bad=false;return false end;assert(clones[id]);clones[id]=nil end,
    get_player_position=function(id)return roster[id].pos end,get_player_area=function(id)return roster[id].area end,
    is_player=function(id)return roster[id]~=nil end,is_player_in_widget=noop,include_object_for_player=noop,
    get_area_custom_properties=function()return {}end,set_background=noop,set_song=noop,
    transfer_player=function(id,area,_,x,y,z)
        assert(clones[area] and prepared[id]==area,"destination art must precede transfer")
        prepared[id]=nil
        local p=roster[id]
        p.area=area;p.pos={x=x,y=y,z=z}
        L.arrived(p.activity,p,p.pos)
        assert(prepared[id]==area,"arrival retry missing")
    end}
async=function(f)return f() end
local pending={}
Async={promisify=function(co) pending[#pending+1]=co end,create_promise=function(f)local p={};f(function()p.resolved=true end);return p end}
stub("scripts/activityAPI/map",{remove=function(id)Net.remove_area(id);return true end})
local Mission=require(R.."instance")
local warps=require(E.."ezwarps/main")
local function room(base,id)
    return setmetatable({base_area_id=base,area_id=id,area_name=base,shared_instance={},players={},player_sessions={},
        points_gauges={},order_points=3,MAX_ORDER_POINTS=9,ready_count=0,begin_started=true,phase=1,target_phase=9,
        panels={},enemies={},boss_definitions={{object_id=10}},combat={register=noop,remove=noop},on_tick=noop},{__index=Mission})
end
local function launch(id)
    local m=room("A",id)
    clones[id]="A"
    L.attach(m,L.plan("A"),room)
    return m,m.linked.list[2]
end
assert(not pcall(L.plan,"A",true))
local props=bases.A[2].custom_properties
props["Target Area"]="public";assert(not pcall(L.plan,"A"));props["Target Area"]="B"
props["Target Object"]="999";assert(not pcall(L.plan,"A"));props["Target Object"]="2"
local a,b=launch("liberation_p")
local c,d=launch("liberation_q")
assert(b.area_id~="liberation_p__room_2" and b.area_id~=d.area_id)
local function join(m,id)
    local p={id=id,area=m.area_id,activity=m,is_battling=noop,message=function()return {and_then=noop}end}
    roster[id]=p;m.players[#m.players+1]=p
    local s={player=p,health=72,invincible=true,instance=m,shadowsteps={},selection={clear=noop},is_active=function()return true end,
        emote_state=noop,give_turn=function(self)self.completed_turn=false end}
    m.player_sessions[id]=s
    return p,s
end
local p,s=join(a,"p")
local q,t=join(a,"q")
local z=join(c,"z")
a.panel_marker="cleared";b.enemy_hp=77
L.move(a,"p",2.5,1.5,0)
assert(p.activity==b and p.pos.x==6.5 and s.instance==b and s.selection.instance==b and s.health==72 and s.invincible)
L.move(b,"p",6.5,1.5,0);assert(p.activity==b)
b:set_order_points(8);assert(a.order_points==8 and c.order_points==3)
assert(#L.members(a)==2 and #b.players==1 and #a.players==1)
local turns=0
local function enemy(r)turns=turns+1;r.updating=true end
b.weather_turns=3
b.ready_count=1;s.completed_turn=true;L.tick(a,.1,enemy);assert(turns==0 and b.weather_turns==3)
L.use(b,"p",3,"Interact Warp");assert(p.activity==b)
a.ready_count=1;t.completed_turn=true;L.tick(a,.1,enemy);assert(turns==2 and b.weather_turns==2)
a.updating=false;L.tick(a,.1,enemy);assert(s.completed_turn)
b.updating=false;L.tick(a,.1,enemy)
assert(#pending==2 and s.completed_turn and t.completed_turn)
assert(coroutine.resume(pending[1]))
L.tick(a,.1,enemy)
assert(a.phase==1 and b.phase==1 and #pending==2)
assert(coroutine.resume(pending[2]))
L.tick(a,.1,enemy);assert(not s.completed_turn and not t.completed_turn and b.phase==2 and a.phase==2 and b.weather_turns==2)
b.weather_turns=nil
L.use(b,"p",3,"Interact Warp");assert(p.activity==a and a.panel_marker=="cleared")
warps.handle_custom_warp("p",3);assert(p.activity==b and b.enemy_hp==77)
warps.handle_custom_warp("z",3);assert(z.activity==d and d.enemy_hp==nil)
L.move(b,"p",8,1.5,0);L.move(b,"p",6.5,1.5,0);assert(p.activity==a)
assert(not a:handle_boss_defeated({boss_definition=a.boss_definitions[1]}))
assert(not a.linked.done)
assert(b:handle_boss_defeated({boss_definition=b.boss_definitions[1]}) and a.linked.done)
bad=true
assert(not a:clean_up().resolved and clones[b.area_id])
assert(a:clean_up().resolved and not clones[b.area_id] and not clones[a.area_id] and not L.rooms[b.area_id])
assert(clones[d.area_id] and L.rooms[d.area_id]==d)
assert(c:clean_up().resolved)
local fail=room("A","broken");clones.broken="A"
assert(not pcall(L.attach,fail,L.plan("A"),function()error("test failure")end))
assert(fail:clean_up().resolved and not next(clones) and not next(L.rooms))
print("PASS linked room graph, three warp kinds, split phase barrier, isolated parties, shared points, victory, removal retry, initialization rollback")
