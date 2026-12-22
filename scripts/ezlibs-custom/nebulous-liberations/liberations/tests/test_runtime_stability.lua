-- Offline regression for the three reported Liberation runtime errors.
-- Run from the server root with Lua 5.2+; no server files are written.
local prefix = "scripts/ezlibs-custom/nebulous-liberations/"
local function mock(name, value) package.preload[name] = function() return value end end
local logger = setmetatable({}, {__index=function() return function() end end})
logger.register_subsystem=function() return logger end
mock("scripts/logger/logger", {register=function() return logger end})

-- Engine-style promise: and_then(listener), NOT and_then(self, listener).
-- Model both immediate and delayed resolution and coroutine continuation.
Async = {}
function Async.create_promise(executor)
    local done, value, listeners = false, nil, {}
    local promise = {}
    promise.and_then = function(listener)
        assert(type(listener) == "function", "non-function listener")
        if done then listener(value) else listeners[#listeners+1] = listener end
    end
    executor(function(v)
        assert(not done, "promise resolved twice")
        done, value = true, v
        for _, f in ipairs(listeners) do f(v) end
        listeners={}
    end)
    return promise
end
local function resolved(v) return Async.create_promise(function(r) r(v) end) end
local timers={}
function Async.sleep()
    return Async.create_promise(function(resolve) timers[#timers+1]=resolve end)
end
function Async.await(promise)
    local finished, value = false, nil
    local current = coroutine.running()
    local waiting = false
    promise.and_then(function(v)
        value, finished = v, true
        if waiting then assert(coroutine.resume(current, v)) end
    end)
    if finished then return value end
    waiting=true
    return coroutine.yield()
end
function Async.promisify(co)
    return Async.create_promise(function(resolve)
        -- Drive an async coroutine through its final return; Async.await
        -- uses the test engine scheduler for callbacks.
        local ok, v = coroutine.resume(co)
        assert(ok,v)
        if coroutine.status(co)=="dead" then resolve(v) end
    end)
end
local function flush()
    while #timers>0 do local r=table.remove(timers,1); r() end
end
-- ezmemory startup file I/O is virtual: avoid touching actual saves.
async = function(fn) return resolved(fn()) end
await = function(p) local result; p.and_then(function(v) result=v end); return result end
Async.read_file=function(path)
    if path=="items.json" then return resolved('{"2":{"name":"HPMem","key_item":false}}') end
    return resolved("{}")
end
Async.write_file=function() return resolved(true) end
local old_open=io.open
io.open=function() return {close=function() end} end
local live, hp, max_hp, area = true, 700, 1300, "liberation_P"
local secret_reads, hp_writes, dispatches, scaled = 0,0,0,0
local function connected() assert(live,"engine call on disconnected player") end
Net = {
    on=function() end, list_areas=function() return {} end,
    is_player=function() return live end,
    get_player_area=function() connected(); return area end,
    get_player_max_health=function() connected(); return max_hp end,
    get_player_health=function() connected(); return hp end,
    set_player_max_health=function(_,v) connected(); max_hp=v end,
    set_player_health=function(_,v) connected(); hp=v; hp_writes=hp_writes+1 end,
    get_area_custom_property=function(_,key) if key=="Honor HPMem" then return true end end,
    get_player_position=function() connected(); return {x=0,y=0,z=0} end,
    get_player_mugshot=function() connected(); return {} end,
    provide_asset_for_player=function() connected() end,
    initiate_encounter=function() connected(); dispatches=dispatches+1 end,
    message_player=function() connected() end,
    question_player=function() connected() end,
    set_player_emotion=function() connected() end,
    is_bot=function() return true end, set_bot_name=function() end,
    animate_bot_properties=function(_,frames)
        assert(frames[1].properties[1].value==1.5)
        scaled=scaled+1
    end,
}
mock("scripts/ezlibs-scripts/helpers", {
    ensure_directory=function() end,
    get_safe_player_secret=function() connected(); secret_reads=secret_reads+1; return "P" end,
})
mock("scripts/ezlibs-scripts/ezconfig", {PLAYERS_PATH="players.json", ITEMS_PATH="items.json", AREA_PATH_FOLDER="areas/", PLAYER_PATH_FOLDER="players/"})
mock("scripts/ezlibs-scripts/ezbus", {emit=function() end})
mock("scripts/ezlibs-scripts/avatar_utils/main", {})
local memory=require("scripts/ezlibs-scripts/ezmemory")
io.open=old_open
assert(memory.is_loaded())
local save=memory.get_player_memory("P")
assert(save.max_health==nil and save.health==nil)
assert(memory.get_player_max_health("P")==1300)
assert(memory.set_player_max_health("P",nil,true))
assert(max_hp==1300 and hp==700 and save.max_health==1300)
assert(memory.set_player_health("P",99999) and hp==1300)
assert(memory.set_player_health_state("P",1300,0) and hp==0)
assert(not memory.set_player_health_state("P",nil,1))
assert(not memory.set_player_health_state("P",0.5,1))
assert(memory.count_player_item("P","LongSwrd")==0)
save.items["2"]=2
memory.handle_player_avatar_change("P",{max_health=1300})
assert(max_hp==1340)
memory.handle_player_avatar_change("P",{max_health=1300})
assert(max_hp==1340,"HPMem applied twice")
assert(memory.set_player_health_state("P",1340,1200) and max_hp==1340)
assert(memory.set_player_health_state("P",1340,1340,false) and save.health==1200)
local reads=secret_reads
live=false
assert(not memory.set_player_health("P",100))
assert(secret_reads==reads)
live=true
print("PASS: missing saved HP, zero HP, invalid values, HPMem cap, disconnect guard")

local no_op=function() end
mock("scripts/player-interface/main",{acquire_capture=no_op,release_capture=no_op,get_input_controller=function() return nil end})
mock("scripts/net-games/menuAPI/option_menu",{})
mock("scripts/ezlibs-scripts/ezencounters/scale_registry",{enrich=function(data) return data end})
mock(prefix.."liberations/ability",{resolve_for_player=function() return {name="Guard"} end})
mock(prefix.."liberations/player_selection",{new=function() return {clear=no_op} end})
mock(prefix.."liberations/loot",{})
mock(prefix.."liberations/enemy_helpers",{})
mock(prefix.."utils/paralyze_effect",{})
mock(prefix.."utils/recover_effect",{})
mock(prefix.."liberations/constants",{})
mock("scripts/libs/emotes",{})
mock(prefix.."liberations/hp_indicators",{update_player_hp=no_op,add_enemy=no_op})
mock(prefix.."utils/exploding_effect",{})
mock(prefix.."liberations/enemy_templates",{create=function(instance) return {id="bot",health=100,instance=instance} end})
local Player=require(prefix.."player")
local PlayerSession=require(prefix.."liberations/player_session")
local Enemy=require(prefix.."liberations/enemy")
local instance={area_id=area,players={},player_sessions={},ready_count=0}
function instance:handle_player_disconnect(id)
    local session=self.player_sessions[id]
    self.player_sessions[id]=nil
    session:handle_disconnect()
    self.players={}
end
Enemy.from(instance,{},nil,"Test",{scale=1.5})
flush()
assert(scaled==1)
Enemy.from(instance,{},nil,"Test",{scale=1.5})
instance.disposed=true
flush()
assert(scaled==1,"disposed instance scaled")
instance.disposed=false
print("PASS: engine-style deferred scaling and disposed instance")

local Lobby=require("scripts/activityAPI/lobby")
local function new_session()
    live=true
    if instance.lobby_id then Lobby.finish(instance.lobby_id,"test_reset") end
    local l=assert(Lobby.create("nebulous-liberations",{min_players=1,max_players=1}))
    assert(Lobby.join(l.id,"P",{ready=true}))
    assert(Lobby.begin(l.id,"P")); assert(Lobby.commit(l.id))
    instance.lobby_id=l.id
    local p=Player:new("P")
    local s=PlayerSession:new(instance,p)
    s.health,s.max_health=1200,1340
    p.activity=instance
    instance.player_sessions.P=s
    instance.players={p}
    return p,s
end
local p,s=new_session()
local seen=false
p:message_with_mug("Begin liberation?").and_then(function(response)
    assert(response==nil)
    assert(not s:is_active())
    s:initiate_encounter("test.zip",{}).and_then(function(result)
        assert(result.cancelled and not result.success)
        seen=true
    end)
end)
live=false
reads=secret_reads
p:handle_disconnect()
assert(seen and dispatches==0 and secret_reads==reads)
p:handle_disconnect()
print("PASS: disconnect during prompt cannot dispatch battle")
p,s=new_session()
local result
s:initiate_encounter("test.zip",{}).and_then(function(r) result=r end)
assert(dispatches==1)
local writes=hp_writes
live=false
reads=secret_reads
p:handle_disconnect()
assert(result and result.cancelled and not result.success)
assert(secret_reads==reads and hp_writes==writes)
print("PASS: disconnect during battle cannot read secret or write HP")
p,s=new_session()
result=nil
s:initiate_encounter("test.zip",{}).and_then(function(r) result=r end)
p:handle_battle_exit({reason=1,health=900,turns=1,emotion=0})
assert(result and result.success and s.health==900 and hp==900 and max_hp==1340)
print("PASS: normal victory still synchronizes actual HP")

Lobby.finish(instance.lobby_id,"test_ended")
local other=assert(Lobby.create("footbomb",{require_ready=false}))
assert(Lobby.join(other.id,"P"));assert(Lobby.begin(other.id,"P"));assert(Lobby.commit(other.id))
local before=dispatches
p:initiate_encounter("test.zip",{}).and_then(function(r) assert(r.cancelled) end)
assert(before==dispatches)
print("PASS: stale liberation session cannot dispatch into FootBomb")
