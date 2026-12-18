-- From server root: lua scripts/ezlibs-custom/footbomb/tests/test_powerups.lua
local Powers = require("scripts/ezlibs-custom/footbomb/powerups")
local Config = require("scripts/ezlibs-custom/footbomb/constants")
local Timeline = require("scripts/ezlibs-custom/footbomb/result_timeline")
-- Native ONB uses a dot-call closure with a single listener argument.
-- The server's standalone utility Async instead defines a colon method;
-- using that as this fixture previously hid the live runtime error.
Async = {}
function Async.create_promise(executor)
    local p = {state="pending"}
    local listeners = {}
    p.and_then = function(listener, ...)
        assert(type(listener) == "function", "native promise listener must be a function")
        assert(select("#", ...) == 0, "native promise one-listener contract")
        if p.state=="fulfilled" then listener(table.unpack(p.value,1,p.value.n))
        else listeners[#listeners+1]=listener end
    end
    executor(function(...)
        if p.state~="pending" then return end
        p.state="fulfilled"; p.value=table.pack(...)
        for _, listener in ipairs(listeners) do listener(...) end
    end)
    return p
end
local rules = Powers.normalize_rules({})
assert(rules.powerups_enabled and rules.small_bomb_points==1 and rules.big_bomb_points==3)
local adjusted = Powers.normalize_rules({small_bomb_points=4,big_bomb_points=8,powerups_enabled=false})
assert(adjusted.small_bomb_points==4 and adjusted.big_bomb_points==8 and not adjusted.powerups_enabled)
assert(Powers.normalize_rules({small_bomb_points=-1,big_bomb_points=10000}).big_bomb_points==99)
assert(Powers.normalize_rules({small_bomb_points=0/0}).small_bomb_points==1)

-- Exhaust all 225 role/direction combinations and verify original directions,
-- visual catch lane, scoring, counters, and bomb size.
local directions = {"Left","Up","Right"}
local redirects = {Left="Up", Up="Left", Right="Up"}
local count=0
for _, k in ipairs(Powers.catalog.Kicker) do
    for _, d in ipairs(Powers.catalog.Defender) do
        for ki, kick in ipairs(directions) do
            for di, guard in ipairs(directions) do
                count=count+1
                local out=Powers.resolve(rules,k.id,d.id,kick,guard)
                local shot = k.id=="trick_shot" and kick==guard and d.id~="wide_guard"
                    and redirects[kick] or kick
                local covered = shot==guard or d.id=="wide_guard" and math.abs(ki-di)<=1
                if k.id=="power_kick" and d.id~="power_guard" then covered=false end
                local expected = covered and "Defender" or "Kicker"
                local points = k.id=="big_bomb" and d.id~="bomb_guard" and 3 or 1
                if covered and d.id=="bonus_catch" or not covered and k.id=="bonus_point" then points=points+1 end
                assert(out.winner==expected and out.points==points)
                assert(out.kick_direction==shot and out.defender_direction==(covered and shot or guard))
                assert(out.chosen_kick==kick and out.chosen_guard==guard)
                assert(out.big_bomb==(k.id=="big_bomb"))
                local off=Powers.resolve(adjusted,k.id,d.id,kick,guard)
                assert(off.winner==(ki==di and "Defender" or "Kicker") and off.points==4 and not off.big_bomb)
            end
        end
    end
end
assert(count==225)
assert(Powers.resolve({small_bomb_points=4,big_bomb_points=8},"big_bomb","standard_guard","Up","Up").points==8)
assert(Powers.resolve({small_bomb_points=4,big_bomb_points=8},"big_bomb","bomb_guard","Left","Right").points==4)

math.randomseed(123)
for _, role in ipairs({"Kicker","Defender"}) do
    local seen={}
    for _=1,200 do
        local offer=Powers.offer(role)
        assert(#offer==3 and offer[1].id~=offer[2].id and offer[1].id~=offer[3].id and offer[2].id~=offer[3].id)
        local rows=Powers.menu_rows(offer,rules)
        assert(#rows==3)
        for i,item in ipairs(offer) do assert(Powers.get(role,item.id) and rows[i].id==item.id); seen[item.id]=true end
    end
    for _, item in ipairs(Powers.catalog[role]) do assert(seen[item.id]) end
end

-- NPC choices are automatic from their own independent three-offer set.
for _,role in ipairs({"Kicker","Defender"}) do
    local picked={}
    for _=1,100 do
        local choice,offers=Powers.choose_npc(role)
        assert(Powers.get(role,choice) and Powers.is_offered(offers,choice))
        assert(#offers==3)
        picked[choice]=true
    end
    for _, item in ipairs(Powers.catalog[role]) do assert(picked[item.id]) end
end

-- Both menus are already open. The second can answer first. No result
-- commits until both are selected; nil/invalid choice fails fast.
local function deferred()
    local resolve
    local p=Async.create_promise(function(r) resolve=r end)
    return p,resolve
end
local function barrier()
    local kick, select_kick = deferred()
    local guard, select_guard = deferred()
    local choice, feedback = {},{}
    local valid=true
    local p=Powers.collect_choices({
        {role="Kicker",offers=Powers.offer("Kicker",function(a) return a end),promise=kick,
            on_choice=function(id) feedback.Kicker=id end},
        {role="Defender",offers=Powers.offer("Defender",function(a) return a end),promise=guard,
            on_choice=function(id) feedback.Defender=id end},
    },choice,function() return valid end)
    return p,choice,select_kick,select_guard,function() valid=false end,feedback
end
local p,c,k,d,invalidate,feedback=barrier()
d("wide_guard")
assert(p.state=="pending" and c.Defender=="wide_guard" and not c.Kicker)
assert(feedback.Defender=="wide_guard")
k("big_bomb")
assert(p.value[1]==true and c.Kicker=="big_bomb" and feedback.Kicker=="big_bomb")
p,c,k,d=barrier(); d(nil)
assert(p.value[1]==false); k("big_bomb"); assert(not c.Kicker)
p,c,k,d=barrier(); k("not_offered"); assert(p.value[1]==false)
p,c,k,d,invalidate=barrier(); invalidate(); d("wide_guard"); assert(p.value[1]==false)

-- Real VS NPC flow: server picks NPC role first, human menu only. Repeat
-- after roles swap. Immediate native resolution must also work.
for _, npc_role in ipairs({"Kicker","Defender"}) do
    local human_role=npc_role=="Kicker" and "Defender" or "Kicker"
    local selected={[npc_role]=Powers.choose_npc(npc_role)}
    local human_menu,choose=deferred()
    local offers=Powers.offer(human_role)
    local result=Powers.collect_choices({
        {role=human_role,offers=offers,promise=human_menu},
    },selected,function() return true end)
    assert(Powers.get(npc_role,selected[npc_role]) and result.state=="pending")
    choose(offers[1].id)
    assert(result.value[1]==true and selected[human_role]==offers[1].id)
    local already=Powers.collect_choices({
        {role=human_role,offers=offers,promise=human_menu},
    },{},function() return true end)
    assert(already.value[1]==true)
end
local broken=Powers.collect_choices({
    {role="Kicker",offers={},promise={and_then=function() error("bad listener registration") end}},
},{},function() return true end)
assert(broken.value[1]==false)

-- Fast uncaught kick goes past the defender before the contact clock but
-- waits for the full authored pose; catches never use the fast exception.
local args={bomb_start={x=0,y=0},bomb_target={x=5,y=5},catch_target={x=2,y=2},
    bomb_speed=9, jump_movement_duration=.38, jump_animation_duration=.42,
    flight_duration=Config.GAMEPLAY.RESULT_FLIGHT_SECONDS,
    response_duration=Config.GAMEPLAY.RESULT_RESPONSE_SECONDS,
    fast_goal_duration=Config.GAMEPLAY.POWER_KICK_FLIGHT_SECONDS}
local plan=assert(Timeline.plan_response(args))
assert(plan.bomb_duration==.18 and plan.defender_delay==0 and plan.response_duration==.48)
args.matching_jump=true
plan=assert(Timeline.plan_response(args))
assert(plan.bomb_duration==.30 and plan.defender_end>=.42)

print("PASS: 225 power combinations, disabled rules, bounded settings, 400 unique offer sets, 200 NPC choices, native dot-call promise barrier, fast goal clock")
