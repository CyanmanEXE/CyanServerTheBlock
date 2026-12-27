-- Test the real authority, not a parallel asset-preparation code path.
local L=require("scripts/activityAPI/lobby")
local calls,fail={},nil
local function append(name) calls[#calls+1]=name end
local function reset() calls={};fail=nil end
local hooks={}
Net={
    on=function(_,name,fn) hooks[name]=fn end,
    is_player=function(pid) return pid=="P" or pid=="Q" end,
    is_player_battling=function() return false end,
    get_player_secret=function(pid) return pid end,
    get_player_area=function() return "hub" end,
    provide_asset_for_player=function(pid,path,hint)
        assert(pid=="P" and path=="package.zip")
        local E=require("scripts/libs/enums")
        assert(#hint==2 and hint[1]==E.AssetType.DATA and hint[2]==E.PackageType.ENCOUNTER)
        append("provide")
        if fail=="throw" then error("asset failure") end
        if fail=="false" then return false end
    end,
    initiate_encounter=function(pid,path,data)
        assert(pid=="P" and path=="package.zip" and data.value==42)
        append("native")
    end,
    initiate_pvp=function(a,b) assert(a=="P" and b=="Q");append("pvp") end,
}
Async={initiate_encounter=function(pid,path,data)
    assert(pid=="P" and path=="package.zip" and data.value==42)
    append("async");return {test_promise=true}
end}
local function prepare() append("prepare") end
local ok,result=L.initiate_encounter("P","package.zip",{value=42},{prepare=prepare})
assert(ok and result.test_promise and table.concat(calls,",")=="provide,prepare,async")
reset()
assert(L.initiate_encounter("P","package.zip",{value=42},{native=true,prepare=prepare}))
assert(table.concat(calls,",")=="provide,prepare,native")
for _,mode in ipairs({"false","throw"}) do
    reset();fail=mode
    assert(not L.initiate_encounter("P","package.zip",{value=42},{prepare=prepare}))
    assert(table.concat(calls,",")=="provide")
end
reset()
assert(L.initiate_pvp("P","Q",{native=true,prepare=prepare}))
assert(table.concat(calls,",")=="prepare,pvp")
reset()
local lobby=assert(L.start_solo("runner","P")); assert(L.commit(lobby.id))
assert(not L.initiate_encounter("P","package.zip",{value=42}))
assert(not L.initiate_encounter("P","package.zip",{value=42},{session={lobby_id=lobby.id,activity="tournament"}}))
assert(#calls==0)
assert(L.initiate_encounter("P","package.zip",{value=42},{session={lobby_id=lobby.id,activity="runner"}}))
assert(table.concat(calls,",")=="provide,async")
reset()
assert(not L.initiate_encounter("P","package.zip",{value=42},{session={lobby_id=lobby.id,activity="runner"},prepare=function() L.finish(lobby.id,"test") end}))
assert(table.concat(calls,",")=="provide")
print("PASS: exact enum hints, once per encounter, prep order, failure stops dispatch, native and Async, no PvP asset, stale reservations rejected")

-- Exercise EZEncounters itself through the same real authority. Runner's
-- launch passes the optional activity session to this exact function.
local prefix="scripts/ezlibs-scripts/"
local function mock(name,value) package.loaded[name]=value end
local logger={info=function()end};logger.register_subsystem=function()return logger end
mock("scripts/logger/logger",{register=function()return logger end})
mock(prefix.."ezwarps/main",{})
mock(prefix.."ezmemory",{})
mock(prefix.."helpers",{ensure_directory=function()end})
mock(prefix.."eztriggers/eztriggers",{})
mock(prefix.."object_registry",{register_handler=function()end})
mock(prefix.."ezconfig",{ENCOUNTERS_PATH="encounters/"})
mock(prefix.."ezencounters/rewards",{})
mock(prefix.."ezbus",{emit=function(_,name,payload)
    if name~="encounter_started" then return end
    assert(payload.encounter_data.enemies[1].scale==1)
    append("event")
    payload.encounter_data.enemies[1].scale=2
end})
mock(prefix.."ezencounters/scale_registry",{
    init=function()end,
    enrich=function(data)
        assert(data.enemies[1].scale==2)
        append("enrich");return {value=42,enriched=true,enemies=data.enemies}
    end
})
Net.list_areas=function() return {} end
async=function(fn)return fn()end
await=function(p)return p end
Async.initiate_encounter=function(pid,path,data)
    assert(pid=="P" and path=="package.zip" and data.enriched and data.results_callback==nil)
    append("async");return {test_promise=true}
end
local enc=require(prefix.."ezencounters/main")
local function encounter()
    return {path="package.zip",value=42,enemies={{name="Mettaur",scale=1}},
        results_callback=function()end}
end
reset();fail="false"
local missing=enc.begin_encounter("P",encounter())
assert(missing.missing_battle_results and table.concat(calls,",")=="provide")
reset()
local def=encounter()
local result=enc.begin_encounter("P",def)
assert(def.enemies[1].scale==1)
assert(result.test_promise and table.concat(calls,",")=="provide,event,enrich,async")
hooks.battle_exit({player_id="P"})
reset()
local runner=assert(L.start_solo("runner","P"));assert(L.commit(runner.id))
local result=enc.begin_encounter("P",encounter(),nil,{}, {activity="runner",lobby_id=runner.id})
assert(result.test_promise and table.concat(calls,",")=="provide,event,enrich,async")
print("PASS: real EZEncounters and Runner-context launch request one selected package; event and payload order preserved; failed asset clears encounter state")
