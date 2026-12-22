-- Offline defeat recovery regression, using the real PlayerSession.
local prefix="scripts/ezlibs-custom/nebulous-liberations/"
local function mock(name,value) package.preload[name]=function() return value end end
local no_op=function() end
local writes,indicators,effects,removed={},{},0,0
local area={p="arena",q="arena"}
local sync_fails=false
Net={
    is_player=function(id) return area[id]~=nil end,
    get_player_area=function(id) return area[id] end,
    set_player_emote=no_op,unlock_player_camera=no_op,
}
Async={create_promise=function(executor)
    local value;executor(function(v) value=v end)
    return {and_then=function(callback) callback(value) end}
end}
local logger={debug_data=no_op,info_data=no_op}
logger.register_subsystem=function() return logger end
mock("scripts/logger/logger",{register=function() return logger end})
mock("scripts/player-interface/main",{acquire_capture=no_op,release_capture=no_op,get_input_controller=function() return nil end})
mock(prefix.."liberations/ability",{resolve_for_player=function() return {} end})
mock(prefix.."liberations/player_selection",{new=function() return {clear=no_op} end})
mock(prefix.."liberations/loot",{})
mock(prefix.."liberations/enemy_helpers",{})
mock(prefix.."utils/paralyze_effect",{new=function()
    return {remove=function() removed=removed+1 end}
end})
mock(prefix.."utils/recover_effect",{new=function()
    effects=effects+1
    return {remove=function() return Async.create_promise(function(r) r() end) end}
end})
mock(prefix.."liberations/constants",{})
mock("scripts/libs/emotes",{})
mock(prefix.."liberations/hp_indicators",{update_player_hp=function(_,id,hp) indicators[id]=hp end})
mock("scripts/ezlibs-scripts/ezmemory",{set_player_health_state=function(id,max,hp,persist)
    if sync_fails then return false end
    writes[id]={max=max,hp=hp,persist=persist};return true
end})
local Session=require(prefix.."liberations/player_session")
local function match(versus)
    area.p,area.q="arena","arena"
    local m={area_id="arena",phase=1,players={},player_sessions={},ready_count=0,
        commander_id=versus and "boss" or nil}
    for _,id in ipairs({"p","q"}) do
        local p={id=id,is_battling=function() return false end}
        m.players[#m.players+1]=p
        local s=Session:new(m,p)
        s.max_health,s.health=501,501
        m.player_sessions[id]=s
    end
    return m,m.player_sessions.p,m.player_sessions.q
end
local function next_turn(m,s)
    m.ready_count=0
    s:give_turn()
end
for _,versus in ipairs({false,true}) do
    local m,p,q=match(versus)
    p.health=0;p:paralyze();assert(not p.is_trapped)
    next_turn(m,p)
    assert(p.health==0 and p.completed_turn and p.paralyze_counter==1)
    next_turn(m,p)
    assert(p.health==251 and not p.completed_turn and not p.paralyze_effect)
    assert(writes.p.hp==251 and writes.p.max==501 and writes.p.persist==not versus)
    assert(indicators.p==251)
    q.health=0;q:pass_turn()
    assert(q.health==p.health,"pass and defeat recovery round identically")
end
-- Traps alone never grant a heal.
local m,p,q=match(true)
p.health=123;p:paralyze();assert(p.is_trapped)
next_turn(m,p);next_turn(m,p)
assert(p.health==123 and not p.completed_turn)
-- An already trapped player knocked to zero becomes a defeat, not a trap.
p:paralyze();p.health=0;p:paralyze();assert(not p.is_trapped)
next_turn(m,p);next_turn(m,p);assert(p.health==251)
-- A wiped side, or an ally who has left the instance, cannot revive.
m,p,q=match(true)
p.health=0;q.health=0;p:paralyze()
next_turn(m,p);next_turn(m,p);assert(p.health==0 and p.completed_turn and p.paralyze_counter==1)
q.health=501;area.q="another_area"
next_turn(m,p);assert(p.health==0 and p.completed_turn)
-- If live HP synchronization fails, stay down instead of giving a zero-HP turn.
area.q="arena";sync_fails=true
next_turn(m,p);assert(p.health==0 and p.completed_turn)
sync_fails=false
next_turn(m,p);assert(p.health==251 and not p.completed_turn)
assert(effects>0 and removed>0)
print("PASS: 50% rounded recovery, PvE/PvP health policy, trap isolation, team wipe and sync failure")
