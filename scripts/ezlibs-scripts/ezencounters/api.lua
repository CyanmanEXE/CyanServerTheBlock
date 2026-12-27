local S=require("scripts/ezlibs-scripts/ezencounters/snapshot")
local R=require("scripts/ezlibs-scripts/ezencounters/results")
local Packages=require("scripts/ezlibs-scripts/ezencounters/registry")
local Dispatch=require("scripts/ezlibs-scripts/ezencounters/dispatch")
local Lobby=require("scripts/activityAPI/lobby")
local API={}
local modes={standard=true,random=true,endless_runner=true,liberation=true,custom=true}
local facings={Auto=true,Left=true,Right=true,TowardPlayer=true,TowardNearestOpponent=true}
local function integer(n,min,max)
    return type(n)=="number" and n%1==0 and n>=min and n<=max
end
local function effects(list,enemy,record)
    if list==nil then return end
    assert(type(list)=="table","effects must be a list")
    for _,item in ipairs(list) do
        local name=type(item)=="table" and item.name or item
        assert(type(name)=="string" and not (enemy and name:match("^PLAYER_")),"invalid effect target")
        if record and record.manifest then assert(record.effects[name],"unsupported effect "..name) end
        if type(item)=="table" then
            for _,k in ipairs({"amount","interval_frames"}) do
                if item[k]~=nil then assert(integer(item[k],1,2147483647),"invalid effect "..k) end
            end
            if item.duration~=nil then
                if name:match("_FIRST_TURN$") then assert(item.duration==1,"invalid first-turn duration")
                else assert(item.duration=="battle" or integer(item.duration,1,2147483647),"invalid effect duration") end
            end
        end
    end
end
function API.validate(d,path)
    local r=Packages.inspect(path)
    if r then
        assert(not r.error,r.error)
        assert(r.parsers[d.parser or "standard"],"unsupported parser for "..path)
        if d.no_battle_rewards then assert(r.suppress_rewards,"package cannot suppress rewards") end
    end
    effects(d.effects,false,r)
    for i,e in ipairs(d.enemies or {}) do
        assert(type(e.name)=="string" and e.name~="","missing alias at slot "..i)
        if r then assert(r.aliases[e.name],"unsupported enemy "..e.name.." in "..path) end
        if e.rank~=nil then assert(integer(e.rank,1,8),"rank must be 1-8") end
        if e.rank_override~=nil then assert(integer(e.rank_override,0,7),"rank_override must be 0-7") end
        if e.facing then assert(facings[e.facing],"invalid facing") end
        if e.max_hp then assert(integer(e.max_hp,1,2147483647),"invalid maximum HP") end
        if e.starting_hp then assert(integer(e.starting_hp,1,e.max_hp or 2147483647),"invalid starting HP") end
        if e.scale then assert(tonumber(e.scale)>0 and tonumber(e.scale)<math.huge,"invalid scale") end
        effects(e.effects,true,r)
    end
    local limits={teams=2,positions=#(d.enemies or {}),player_positions=18,
        obstacle_positions=#(d.obstacles or {}),tiles=255}
    local occupied={}
    for _,key in ipairs({"teams","tiles","positions","player_positions","obstacle_positions"}) do
        local matrix=d[key]
        if matrix then
            assert(#matrix==3,key.." needs three rows")
            for y=1,3 do
                assert(#matrix[y]==6,key.." needs six columns")
                for x=1,6 do
                    local n=matrix[y][x]
                    assert(integer(n,0,limits[key]),key.." invalid reference at "..x..","..y)
                    if n>0 and key~="teams" and key~="tiles" then
                        local slot=y*6+x
                        assert(not occupied[slot],"overlapping spawn at "..x..","..y)
                        occupied[slot]=true
                    end
                end
            end
        end
    end
    return true
end
local function resolve(api,q)
    local src=q.source
    assert(type(src)=="table","provide one source")
    local mode=q.mode or "standard"
    assert(modes[mode],"unknown encounter mode")
    local area=src.area_id or (q.player_id and Net.get_player_area(q.player_id))
    assert((src.name and 1 or 0)+(src.definition and 1 or 0)+(src.path and 1 or 0)==1,"choose one source")
    local base=src.definition
    if src.name then
        base=assert(api.get_encounter_by_name(src.name,area),"unknown encounter "..tostring(area).."/"..src.name)
    elseif src.path then base={path=src.path} end
    local d=S.merge(base,q.runtime_data)
    d.path=base.path or Packages.standard
    assert(type(d.path)=="string" and d.path:match("%S"),"empty package path")
    if mode=="custom" then
        assert(src.path and (q.data==nil or type(q.data)=="table"),"custom requires a path and optional data table")
        d.no_battle_rewards=true
    else
        d.parser=mode=="standard" and (d.parser or mode) or mode
        if mode=="endless_runner" then d.path=Packages.runner_path(d) end
        if mode=="liberation" and not base.path then error("missing Liberation package") end
        local ctx=q.context or {}
        local mods=q.modifiers or {}
        for i,enemy in ipairs(d.enemies or {}) do
            if mods.enemy_hp_multiplier then
                local n=mods.enemy_hp_multiplier
                assert(n>0 and enemy.max_hp,"HP multiplier needs positive factor and explicit max_hp")
                for _,k in ipairs({"max_hp","starting_hp","health"}) do
                    if enemy[k] then enemy[k]=math.max(1,math.floor(enemy[k]*n+0.5)) end
                end
            end
            if mods.scale then enemy.scale=mods.scale end
            if mods.slots and mods.slots[i] then d.enemies[i]=S.merge(enemy,mods.slots[i]) end
        end
        if ctx.terrain then d.terrain=ctx.terrain end
        for _,k in ipairs({"teams","positions","player_positions","obstacle_positions","tiles","obstacles"}) do
            if q.battlefield and q.battlefield[k] then d[k]=S.copy(q.battlefield[k]) end
        end
        if mode=="liberation" then
            local path=d.path
            d=require("scripts/ezlibs-scripts/ezencounters/liberation").build(d,nil,ctx.persistent_enemy)
            d.path=path
        elseif d.terrain=="surrounded" and d.enemies then
            assert(require("scripts/ezlibs-scripts/ezencounters/surrounded_formation")(d),"insufficient surrounded slots")
        end
        for _,list in ipairs({q.effects or {},ctx.pending_effects or {}}) do
            for _,fx in ipairs(list) do
                local name=type(fx)=="table" and fx.name or fx
                assert(Packages.supports_effect(d.path,name),"unverified effect "..tostring(name))
                d.effects=d.effects or {}
                d.effects[#d.effects+1]=S.copy(fx)
            end
        end
        if q.rewards==false then d.no_battle_rewards=true end
        API.validate(d,d.path)
    end
    d._base_area_id=area
    return d
end
function API.install(api,launch)
    api.packages=Packages
    api.inspect=function(q)
        local ok,d=pcall(resolve,api,q)
        if not ok then return nil,tostring(d) end
        return d
    end
    api.preview=function(q)
        local d,why=api.inspect(q)
        if not d then return nil,why end
        local aliases={}
        for i,enemy in ipairs(d.enemies or {}) do aliases[i]=enemy.name end
        return {area_id=d._base_area_id,name=d.name,package=d.path,parser=d.parser,
            aliases=aliases,verified=Packages.inspect(d.path)~=nil,
            reward_policy=(d.no_battle_rewards or d.no_results) and "disabled" or "configured"}
    end
    api.start=function(q)
        return async(function()
            if type(q)~="table" or not q.player_id then return R.failure("missing player") end
            if q.mode=="pvp" then
                if q.source or not q.opponent_id then return R.failure("PvP needs an opponent only") end
                local ok,p,_,ticket=Dispatch.initiate_pvp(q.player_id,q.opponent_id,
                    {session=q.session,mode="pvp",native=true})
                if not ok then return R.failure(p) end
                Dispatch.drain(ticket,tonumber(q.timeout_seconds) or 600)
                local participants={}
                for _,pid in ipairs(ticket.players) do
                    local raw=ticket.results[pid]
                    local reason=ticket.closed[pid]
                    if not raw and reason=="timeout" then raw={timed_out=true}
                    elseif not raw and (reason=="transfer" or reason=="disconnect" or reason=="replaced") then
                        raw={cancelled=true,error=reason}
                    end
                    local side=R.normalize(raw,ticket.fight_id)
                    side.player_id,side.mode=pid,"pvp"
                    participants[pid]=side
                end
                local result=S.copy(participants[q.player_id])
                result.participants=participants
                return result
            end
            local d,why=api.inspect(q)
            if not d then return R.failure(why) end
            local request={source={area_id=d._base_area_id,name=d.name,path=d.path},
                mode=q.mode or "standard",data=S.copy(q.data),timeout_seconds=tonumber(q.timeout_seconds)}
            return await(launch(q.player_id,d,q.trigger,nil,q.session,request))
        end)
    end
    api.chain=function(requests,final_only)
        return async(function()
            local results={}
            local origin=requests[1] and Net.get_player_area(requests[1].player_id)
            for i,req in ipairs(requests) do
                local q={}
                for k,v in pairs(req) do q[k]=v end
                if i>1 and (q.player_id~=requests[1].player_id or
                    Net.get_player_area(q.player_id)~=origin) then
                    results[i]=R.failure("chain participant or area changed") break
                end
                if i>1 then
                    local ok,why=await(Lobby.wait_for_battle({q.player_id},q.session,8))
                    if not ok then results[i]=R.failure(why) break end
                end
                if final_only and i<#requests then q.rewards=false end
                results[i]=await(api.start(q))
                if not R.won(results[i]) then break end
            end
            return results
        end)
    end
end
return API
