local root="scripts/net-game-tourney/"
local H=require(root.."host-settings")
local N=require(root.."tournament-npcs")
local V=require(root.."npc-versions")
package.loaded["scripts/activityAPI/lobby"]={events={on=function()end}}
local S=require(root.."tournament-state")
local list=N.NPC_LIST
local function resolve(tokens)
    return H.resolve({board_type="hosted"},{allowed_npc_ids=tokens})
end
local base=resolve(nil)
assert(#base.allowed_npc_ids==20)
local all=V.edit(list,{},nil,nil,true)
local function pick(tokens)
    assert(H.validate("allowed_npc_ids",tokens))
    local rules=resolve(tokens)
    return assert(N.get_unique_random_npcs(nil,#rules.allowed_npc_ids,rules.npc_versions))
end
local n=0
for _,npc in ipairs(list) do
    local id=npc.id
    assert(N.encounter(npc).enemies[1].rank==tonumber(V.default(id)))
    for i=1,#V.available(id) do
        local rows=H.npc_rows(base,1,{id=id,index=i})
        local pos
        for j,row in ipairs(rows) do if row.navi==id then pos=j end end
        local cell=rows[pos]
        assert(cell.rank==tonumber(V.available(id):sub(i,i)))
        assert(rows[pos+1].text=="Done" and #cell.right_parts==#V.available(id))
        local changed=resolve(V.edit(list,{},id,cell.rank,true))
        assert(H.npc_rows(changed,1,{id=id,index=i})[pos+1].right:match(" On$"))
        local empty=resolve(V.edit(list,changed.npc_versions,id,cell.rank,false))
        assert(#empty.allowed_npc_ids==0 and #H.npc_rows(empty,1)==25)
    end
    for r=1,8 do
        local token={id.."@"..r}
        if V.has(V.available(id),r) then
            local selected=pick(token)[1]
            local tid,state=S.create_tournament({})
            assert(S.add_participant(tid,selected))
            local stored=state.participants[1]
            assert(stored.rank==r and stored.id==id)
            for i=1,3 do
                local data=N.encounter(stored,900)
                assert(data.enemies[1].rank==r and data.enemies[1].max_hp==900 and data.no_battle_rewards)
            end
            assert(N.encounter(npc).enemies[1].rank==tonumber(V.default(id)))
            n=n+1
        else
            assert(not H.validate("allowed_npc_ids",token))
            assert(not N.encounter({id=id,rank=r}))
        end
    end
end
for _,r in ipairs(V.order) do
    local only=V.edit(list,{},nil,r,true)
    local without=V.edit(list,all,nil,r,false)
    print(V.labels[r],#only)
    for _,p in ipairs(pick(only)) do assert(p.rank==r) end
    for _,p in ipairs(pick(without)) do assert(p.rank~=r) end
    assert(#V.edit(list,only,nil,r,false)==0)
end
local config=resolve(V.edit(list,{},'npc:colonel',nil,true))
assert(H.npcs_needed(config,1)==6 and not N.get_unique_random_npcs(nil,2,config.npc_versions))
assert(not H.validate("allowed_npc_ids",{"npc:airman@11"}))
assert(not H.validate("allowed_npc_ids",{"npc:airman","npc:airman@2"}))
assert(#H.version_rows(base,nil)==15 and #H.npc_rows(base,1)==25)
assert(#resolve({}).allowed_npc_ids==0)
for i=1,100 do
    local seen={}
    for _,npc in ipairs(pick(all)) do assert(not seen[npc.id]);seen[npc.id]=true end
end
print("PASS all versions",n)
