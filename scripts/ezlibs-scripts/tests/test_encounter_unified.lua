-- Run with Lua from the server root. No client, player data or disk writes.
local base="scripts/ezlibs-scripts/"
local lib=base.."ezencounters/"
local Results=require(lib.."results")
local Snapshot=require(lib.."snapshot")
local Cache=require(base.."ezbattle_results")
local Life=require(lib.."lifecycle")
local Packages=require(lib.."registry")
local expected={[0]="draw","win","loss","escape","panic"}
for reason,kind in pairs(expected) do
    local stats={reason=reason,health=100,won=true}
    assert(Results.outcome(stats)==kind and Results.won(stats)==(reason==1))
end
for _,s in ipairs({{reason=1,cancelled=true},{reason=1,fled=true},{health=100},
    {reason=1,missing_battle_results=true},{timed_out=true,reason=1}}) do assert(not Results.won(s)) end
local old=assert(Life.claim("P",{}))
assert(not Life.claim("P",{}))
assert(Life.cancel("P","transfer",old.token))
local new=assert(Life.claim("P",{}))
assert(not Life.cancel("P","late",old.token) and Life.current("P")==new)
assert(Life.detach("P",new.token))
local events,handlers,objects={}, {}, {}
local reasons={};local payouts=0
local def={name="One",path="package.zip",enemies={{name="Mettaur",rank=1,max_hp=100}},
    rewards={money=10},effects={"PLAYER_REGEN"},freedom_mission={turn_count=3}}
local log={info=function()end}
log.register_subsystem=function()return log end
package.loaded["scripts/logger/logger"]={register=function()return log end}
package.loaded[base.."ezwarps/main"]={}
local hidden=0
package.loaded[base.."ezmemory"]={object_is_hidden_from_player=function()return false end,
    hide_object_from_player=function()hidden=hidden+1 end,
    hide_object_from_player_till_disconnect=function()end}
package.loaded[base.."helpers"]={ensure_directory=function()end}
package.loaded[base.."ezconfig"]={ENCOUNTERS_PATH="encounters/"}
package.loaded[base.."ezbus"]={emit=function(_,event,data)
    if event=="encounter_started" and data.encounter_data.enemies then
        data.encounter_data.enemies[1].scale=2
    end
end}
package.loaded[base.."object_registry"]={register_handler=function(name,fn)handlers[name]=fn end}
local entered
package.loaded[base.."eztriggers/eztriggers"]={add_radius_trigger=function()
    return {on=function(_,_,fn)entered=fn end}
end}
package.loaded[lib.."scale_registry"]={init=function()end,enrich=function(data)return data end}
package.loaded[lib.."rewards"]={finish=function(_,_,_,data,evt,opts)
    if Results.won(evt) and not opts.disable_rewards and not data.no_battle_rewards then
        payouts=payouts+1
        return {},{money=10}
    end
end}
package.loaded["encounters/base"]={encounters={def},bosses={{name="Boss",path="b.zip"}}}
Net={on=function(_,event,f)events[event]=f end,list_areas=function()return {"base"}end,
    get_player_area=function()return "clone"end,is_player=function()return true end,
    is_player_battling=function()return false end,provide_asset=function()end,
    provide_asset_for_player=function()end,get_player_secret=function(pid)return pid end,
    get_object_by_id=function(_,id)return objects[id] end}
local sent
async=function(f)return f()end
await=function(v)return v end
Async={sleep=function()end,await=await,promisify=function(co)
    local ok,value=coroutine.resume(co);assert(ok,value);return value
end,initiate_encounter=function(pid,path,data)
    sent=data
    assert(not data.rewards and not data._base_area_id)
    local e={player_id=pid,reason=table.remove(reasons,1) or 1,turns=1,health=200}
    events.battle_results(e);events.battle_results(e)
    Cache.store(pid,e);Cache.consume(pid);events.battle_exit(e)
    return e
end}
Net.initiate_pvp=function(a,b)
    local t=Cache.ticket(a)
    assert(t==Cache.ticket(b))
    Cache.store(a,{player_id=a,reason=1});Cache.store(b,{player_id=b,reason=2})
    Cache.store(b,{player_id=b,reason=1})
    Cache.consume(a);Cache.consume(b)
end
local api=require(lib.."main")
local req={player_id="P",source={name="One",area_id="base"},modifiers={enemy_hp_multiplier=2}}
local result=api.start(req)
assert(result.won and result.reward_totals.money==10 and payouts==1)
assert(sent.enemies[1].scale==2 and sent.enemies[1].max_hp==200)
assert(def.enemies[1].max_hp==100 and not def.enemies[1].scale)
assert(not api.inspect({source={definition=def,path="bad"}}))
assert(not api.inspect({source={definition=def},modifiers={slots={{rank=0}}}}))
assert(not api.inspect({source={definition=def},battlefield={positions={{1}}}}))
assert(not api.inspect({source={area_id="missing",name="One"}}))
local mission=Snapshot.copy(req)
mission.mode="liberation"
mission.context={terrain="surrounded",persistent_enemy={template_name="Mettaur",health=22,max_health=300,battle_rank=0}}
assert(api.start(mission).won and payouts==1)
assert(sent.no_battle_rewards and sent.freedom_mission.player_can_flip and sent.enemies[1].health==22)
assert(sent.enemies[1].max_hp==300 and sent.enemies[1].rank_override==0)
assert(not def.freedom_mission.player_can_flip)
assert(api.start({player_id="P",mode="custom",source={path="native.zip"},data={opaque={n=3}}}).won)
assert(sent.opaque.n==3 and not sent.parser and payouts==1)
local duel=api.start({player_id="P",opponent_id="Q",mode="pvp"})
assert(duel.won and duel.participants.Q.lost and duel.participants.Q.fight_id==duel.fight_id)
reasons={1,0,1}
local chain=api.chain({req,req,req},true)
assert(#chain==2 and chain[2].outcome=="draw" and payouts==1)
objects[2]={type="Encounter Config",custom_properties={["Base Area"]="base",["Encounter Pool"]=3,Modifier=4}}
objects[3]={type="Encounter Pool",custom_properties={Names="One"}}
objects[4]={type="Encounter Modifier",custom_properties={Scale=3}}
local obj={id=1,custom_properties={["Encounter Config"]=2,Once=true}}
local q=assert(api.resolve_trigger("P","clone",obj))[1]
assert(api.inspect(q).enemies[1].scale==3)
handlers["Radius Encounter"]("clone",obj)
reasons={0,1}
entered({player_id="P",object=obj});assert(hidden==0)
entered({player_id="P",object=obj});assert(hidden==1)
assert(Packages.runner_path({path="custom.zip",enemies={{name="Fishy"}}})=="custom.zip")
assert(not Packages.supports_effect("/other/ezencounters.zip","PLAYER_INVINCIBLE_FIRST_TURN"))
print("PASS unified results, tokens, payloads, clone lookup, HP, PvP, chains, Tiled pools and Once")

-- Exercise an actual pending gate instead of a synchronous fake result.
Async.create_promise=function(executor)
    local p={}
    executor(function(v)p.value=v end)
    return p
end
local late
await=function(p)
    assert(Life.cancel("P","exit without results"))
    return p.value
end
local c=assert(Life.claim("P",{}))
local missing=Life.wait(c,{and_then=function(f)late=f end})
assert(Results.outcome(missing)=="missing")
local retry=assert(Life.claim("P",{}))
late({reason=1})
assert(Life.current("P")==retry and not Results.won(missing))
Life.detach("P",retry.token)
print("PASS pending promise, missing exit result and late completion after retry")
