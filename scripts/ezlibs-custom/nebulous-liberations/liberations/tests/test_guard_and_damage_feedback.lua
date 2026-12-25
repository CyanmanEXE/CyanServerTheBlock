-- Offline test of real Guard, PlayerSession and HPIndicators modules.
local prefix="scripts/ezlibs-custom/nebulous-liberations/"
local function mock(name,value) package.preload[name]=function() return value end end
local noop=function() end
local log={debug_data=noop,info_data=noop,warn_data=noop}
log.register_subsystem=function() return log end
mock("scripts/logger/logger",{register=function() return log end})
mock("scripts/player-interface/main",{})
mock(prefix.."liberations/ability",{resolve_for_player=function(player) return player.ability end})
mock(prefix.."liberations/player_selection",{new=function() return {} end})
mock(prefix.."liberations/loot",{})
mock(prefix.."liberations/enemy_helpers",{})
mock(prefix.."utils/paralyze_effect",{})
mock(prefix.."utils/recover_effect",{})

mock("scripts/libs/emotes",{})
local sync_fails,assets_fail,fail_digit=false,false,false
mock("scripts/ezlibs-scripts/ezmemory",{set_player_health_state=function() return not sync_fails end})
local private,bots,events,callbacks={},{},{},{}
local excluded,included={},{}
local function record(kind,id,value) events[#events+1]={kind=kind,id=id,value=value} end
mock("scripts/net-games/main",{
    add_map_element=function(name,viewer,texture,animation,state,x,y,z)
        private[viewer..name]={x=x,y=y,z=z,texture=texture}
    end,
    remove_map_element=function(name,viewer) private[viewer..name]=nil end,
    move_map_element=function(name,viewer,x,y,z)
        local cell=assert(private[viewer..name])
        cell.x,cell.y,cell.z=x,y,z
    end,
})
mock(prefix.."liberations/preloader",{ensure_paths=function(area,paths)
    assert(paths["/server/assets/ezlibs-custom/nebulous-liberations/bots/effects/barrier.png"])
    record("provide",area); return not assets_fail
end})
local pos={p={x=5.5,y=5.5,z=0},g={x=4.5,y=5.5,z=0}}
local areas={p="arena",g="arena"}
local next_id=0
Net={
    get_player_position=function(id) return pos[id] end,
    get_player_area=function(id) return areas[id] end,
    is_player=function(id) return areas[id]~=nil end,
    provide_asset=noop,provide_asset_for_player=noop,
    exclude_actor_for_player=function(viewer,id) excluded[viewer..":"..id]=true end,
    include_actor_for_player=function(viewer,id) included[viewer..":"..id]=true;excluded[viewer..":"..id]=nil end,
    on=function(_,name,callback) callbacks[name]=callback end,
    create_bot=function(args)
        if fail_digit and args.texture_path:find("digit_5") then return nil end
        next_id=next_id+1;local id="bot"..next_id
        bots[id]=args;record("create",id,args);return id
    end,
    animate_bot=function(id,state,loop)
        assert(bots[id]);bots[id].state=state;bots[id].loop=loop;record("animate",id,state)
    end,
    remove_bot=function(id) assert(bots[id],"double removal: "..id);bots[id]=nil;record("remove",id) end,
    animate_player_properties=function(id,frames) record("player_move",id,frames) end,
    animate_bot_properties=function(id,frames) assert(bots[id]);record("bot_move",id,frames) end,
    animate_player=noop,play_sound_for_player=noop,
}
local clock,timers=0,{}
Async={sleep=function(seconds)
    return {and_then=function(callback)
        timers[#timers+1]={at=clock+seconds,callback=callback}
    end}
end}
local function advance(delta)
    local ending=clock+delta
    while true do
        local first
        for i,t in ipairs(timers) do
            if t.at<=ending+1e-9 and (not first or t.at<timers[first].at) then first=i end
        end
        if not first then break end
        local t=table.remove(timers,first);clock=t.at;t.callback()
    end
    clock=ending
end
local HP=require(prefix.."liberations/hp_indicators")
local Guard=require(prefix.."liberations/guard_interception")
local FX=require(prefix.."liberations/guard_effect")
local Session=require(prefix.."liberations/player_session")
local m={area_id="arena",players={},player_sessions={}}
for _,id in ipairs({"p","g"}) do
    local p={id=id,ability={name=id=="g" and "Guard" or "Other"}}
    for k,v in pairs(pos[id]) do p[k]=v end
    m.players[#m.players+1]=p
    m.player_sessions[id]=Session:new(m,p)
end
local p,g=m.player_sessions.p,m.player_sessions.g
HP.register(m)
local function check_digits(key,value,red)
    local prefix=red and "fonts_gradient_red_digit_" or "fonts_gradient_digit_"
    for i=1,#value do
        assert(private[key..i].texture:find(prefix..value:sub(i,i)..".png",1,true))
    end
    assert(not private[key..(#value+1)])
end
local key="glibhp_player_player_p_"
check_digits(key,"100",false)
HP.update_player_hp(m,"p",24)
check_digits(key,"24",true)
HP.update_player_hp(m,"p",25)
check_digits(key,"25",false)
p.max_health=101
HP.update_player_hp(m,"p",25)
check_digits(key,"25",true)
p.max_health=100
HP.update_player_hp(m,"p",p.health)
local enemy={id="e",health=99,max_health=400,x=1,y=2,z=0}
HP.add_enemy(m,enemy)
check_digits("plibhp_enemy_e_","99",true)
HP.hide_enemy(m,enemy)
enemy.health=100
HP.update_enemy_hp(m,enemy)
assert(not private.plibhp_enemy_e_1)
HP.show_enemy(m,enemy)
check_digits("plibhp_enemy_e_","100",false)
enemy.max_health=500
HP.update_enemy_hp(m,enemy)
check_digits("plibhp_enemy_e_","100",true)
HP.remove_enemy(m,enemy)
print("PASS: player and enemy gradients, max HP changes, healing and warp visibility")
local boss={id="boss",x=6,y=5,z=0,is_boss=true,ow_damage_multiplier=1}
local function damage(id)
    local entry=m.hp_indicator_state.damage["player_"..id]
    assert(entry,"missing damage for "..id)
    local value=""
    for _,bot in ipairs(entry.bots) do
        assert(bots[bot] and not bots[bot].solid and not bots[bot].warp_in)
        assert(bots[bot].texture_path:find("fonts_gradient_red_digit_"))
        value=value..assert(bots[bot].texture_path:match("digit_(%d)%.png"))
    end
    return tonumber(value),entry
end
local records=Guard.prepare_attack(m,boss,{p},.5)
assert(records[1].damage_session==g and records[1].redirected)
local barrier=m.guard_effects.g.bot
assert(bots[barrier].state=="Active" and bots[barrier].loop)
assert(bots[barrier].z==pos.g.z)
assert(bots[barrier].x==pos.g.x-1/32 and bots[barrier].y==pos.g.y-1/32)
local create,pm,bm
for i,e in ipairs(events) do
    if e.kind=="create" and e.id==barrier then create=i end
    if e.kind=="player_move" then pm=i end
    if e.kind=="bot_move" then bm=i end
end
assert(create<pm and pm<bm,"barrier must exist before player movement")
for i,frame in ipairs(events[pm].value) do
    local copy=events[bm].value[i]
    assert(frame.duration==copy.duration)
    for j,prop in ipairs(frame.properties) do
        local expected=prop.value-((prop.property=="X" or prop.property=="Y") and 1/32 or 0)
        assert(copy.properties[j].value==expected)
    end
end
advance(.5);Guard.apply_damage(records,40,boss)
assert(g.health==100 and p.health==100 and damage("g")==0)
local _,hit=damage("g")
assert(hit.position.x==pos.p.x and hit.position.y==pos.p.y,"number at interception, not guard origin")
advance(.24);assert(bots[barrier].state=="Disappear")
advance(.151);assert(not bots[barrier])
advance(.42);assert(not m.hp_indicator_state.damage.player_g)
local D=require(prefix.."liberations/darkloid")
m.commander_id="boss";m.commander_player={id="boss"}
D.init(m,{["Darkloid Damage Per Point"]=50})
local minion={id="v"}
D.enemy(m,boss,true);D.enemy(m,minion,true)
m.combat:register(g,{team="liberators"})
m.combat:register(p,{team="liberators"})
-- Self defense: two overlapping hits share one bot, no motion.
events={}
Guard.prepare_attack(m,boss,{g},.5)
barrier=m.guard_effects.g.bot
advance(.2)
Guard.prepare_attack(m,boss,{g},.5)
assert(m.guard_effects.g.bot==barrier)
for _,e in ipairs(events) do assert(e.kind~="player_move") end
advance(.3)
assert(g:hurt(25,boss)==0 and damage("g")==0)
advance(.25);assert(bots[barrier].state=="Active")
advance(.2);assert(bots[barrier].state=="Disappear")
advance(.16);assert(not bots[barrier])
-- Ordinary OW attacks still hurt Guard users. Damage is actual HP lost.
p.invincible=true
assert(p:hurt(40,minion)==0 and p.health==100 and damage("p")==0)
p.invincible=false
assert(p:hurt(35,minion)==35 and p.health==65 and damage("p")==35)
assert(m.darkloid.progress==35 and m.darkloid.team.points==0)
local _,first=damage("p")
local first_digit=bots[first.bots[1]]
local last_digit=bots[first.bots[2]]
local normal=assert(private["glibhp_player_player_p_1"])
local function px(a) return (a.x-a.y)*32 end
local function py(a) return (a.x+a.y)*16-a.z*16 end
assert(math.abs((px(first_digit)+px(last_digit)+8)/2-px(pos.p))<1e-6)
assert(py(first_digit)==py(last_digit) and py(normal)-py(first_digit)==12)
assert(first_digit.z-normal.z==1)
assert(px(last_digit)-px(first_digit)==8)
local function check_center(first,count,origin)
    assert(px(first)+count*8/2==px(origin),"row center X")
    assert(math.abs(py(first)+11/2-py(origin))<=0.5,"row center Y")
end
check_center(normal,2,pos.p)
local sample={id="sample",x=7,y=2,z=1,health=1500,max_health=1500}
HP.add_enemy(m,sample)
for _,value in ipairs({1500,1111,888,10,1,0}) do
    sample.health=value
    HP.update_enemy_hp(m,sample)
    local first=private.plibhp_enemy_sample_1
    check_center(first,#tostring(value),{x=7.5,y=2.5,z=1})
    for i=1,#tostring(value) do
        local cell=assert(private["plibhp_enemy_sample_"..i])
        assert(cell.x*32%1==0 and cell.y*32%1==0)
        assert(py(cell)==py(first) and px(cell)==px(first)+(i-1)*8)
    end
end
sample.health=1500
HP.update_enemy_hp(m,sample)
sample.x,sample.y,sample.z=4,8,2
HP.update_enemy_position(m,sample)
check_center(private.plibhp_enemy_sample_1,4,{x=4.5,y=8.5,z=2})
HP.hide_enemy(m,sample)
sample.x,sample.y=3,6
HP.show_enemy(m,sample)
check_center(private.plibhp_enemy_sample_1,4,{x=3.5,y=6.5,z=2})
HP.remove_enemy(m,sample)
print("PASS: fixed eight-pixel cells, exact common baseline and centered HP after movement and warp")
advance(.3)
assert(p:hurt(5,{})==5 and damage("p")==5)
local _,second=damage("p")
assert(second~=first and not bots[first.bots[1]])
advance(.51);assert(damage("p")==5,"old timer removed new damage")
advance(.3);assert(not m.hp_indicator_state.damage.player_p)
-- Failed HP synchronization does not report damage or change HP.
sync_fails=true;assert(p:hurt(25,minion)==nil and p.health==60 and not m.hp_indicator_state.damage.player_p)
sync_fails=false
-- Optional visual asset failure must not disable Guard.
assets_fail=true;assert(g:hurt(25,boss)==0 and g.health==100 and damage("g")==0)
assert(not m.guard_effects.g)
assets_fail=false
-- Partial digit creation is rolled back; no leaked temporary bot.
fail_digit=true
assert(not HP.show_damage(m,"player","p",15,pos.p))
assert(not m.hp_indicator_state.damage.player_p)
fail_digit=false
-- A free camera hides only the chosen viewer's current HP and shared
-- damage feedback. Updates retain live values; nested suppression releases
-- restore only on the last release, and never in another area.
assert(HP.show_damage(m,"player","g",12,pos.g))
local current=m.hp_indicator_state.damage.player_g
local teammate_key="glibhp_player_player_p_1"
local own_view="plibhp_player_player_g_1"
assert(private[own_view] and private[teammate_key])
local release_one=HP.suppress_viewer(m,"p")
local release_two=HP.suppress_viewer(m,"p")
assert(not private[own_view] and private[teammate_key])
for _,id in ipairs(current.bots) do assert(excluded["p:"..id] and not excluded["g:"..id]) end
HP.update_player_hp(m,"g",75)
assert(not private[own_view] and private[teammate_key])
assert(HP.show_damage(m,"player","g",25,pos.g))
local new=m.hp_indicator_state.damage.player_g
for _,id in ipairs(new.bots) do assert(excluded["p:"..id] and not excluded["g:"..id]) end
release_one(true)
assert(not private[own_view])
release_two(true)
assert(private[own_view].texture:find("digit_7") and private[teammate_key])
for _,id in ipairs(new.bots) do assert(included["p:"..id] and not included["g:"..id]) end
release_two(true) -- idempotent
local gone=HP.suppress_viewer(m,"p")
areas.p="other";gone(false)
HP.update_player_hp(m,"g",74)
assert(not private[own_view],"departing survey recreated HP in destination")
areas.p="arena"
-- This simulated return is a new viewer registration; reset all private
-- indicators exactly as a real mission would on new registration.
HP.register(m)
print("PASS: per-viewer HP/damage suppression, live state, nested release, transfer")
-- Transfer and mission teardown immediately remove barrier/damage actors.
Guard.prepare_attack(m,boss,{g},.5);barrier=m.guard_effects.g.bot
assert(g:hurt(25,boss)==0)
areas.g="other";callbacks.player_area_transfer({player_id="g"})
assert(not bots[barrier] and not m.hp_indicator_state.damage.player_g)
assert(not private[key.."1"] and not private[own_view],"transfer left private HP behind")
HP.update_player_hp(m,"p",45)
assert(not private[key.."1"],"late update crossed areas")
areas.g="arena";callbacks.player_area_transfer({player_id="g"})
check_digits(key,"45",false)
assert(p:hurt(100,minion)==60 and p.health==0 and damage("p")==60)
assert(m.darkloid.progress==45 and m.darkloid.team.points==1)
check_digits(key,"0",true)
Guard.prepare_attack(m,boss,{g},.5)
HP.destroy(m)
assert(not next(bots) and not next(private) and not m.guard_effects)
-- The queued KO path is outside this visual test; stop it from creating a
-- paralysis effect in the mock while checking all stale cleanup timers.
p.health=1
advance(5);assert(not next(bots))
print("PASS: Guard pre-impact spawn, mirrored motion, self guard, overlap, actual loss/0, projection, cleanup, visual failure")
