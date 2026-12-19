local S=require("scripts/ezlibs-custom/nebulous-liberations/liberations/spawn_plan")
local objs={}
for i=1,9 do objs[i]={id=i,type="Spawn Point",x=i,y=1,z=0,custom_properties={}} end
objs[2].x=1.2 -- same tile as first
objs[9].x=9 -- occupied by boss in versus
objs[10]={id=10,type="Spawn Point",x=10,y=1,z=0,custom_properties={}}
objs[11]={id=11,type="Spawn Point",x=11,y=1,z=0,custom_properties={}}
objs[12]={id=12,type="Other",x=12,y=1,z=0}
local ids={12,11,10,9,8,7,6,5,4,3,2,1}
Net={
    list_objects=function() local c={} for i,v in ipairs(ids) do c[i]=v end return c end,
    get_object_by_id=function(_,id) return objs[id] end,
}
local inst={area_id="mission",boss={x=9,y=1,z=0,direction="Down"}}
function inst:get_spawn_position() return objs[1] end
function inst:get_next_spawn_from_object(id) return objs[id==1 and 2 or 1] end
local players={}
for i=1,9 do players[i]={id="p"..i} end
local plan,err=S.plan(inst,players,"p1")
assert(plan,err)
assert(plan[1].id=="human-boss" and plan[1].x==9.5)
local expected={1,3,4,5,6,7,8,10}
for i,v in ipairs(expected) do assert(plan[i+1].id==v) end
table.remove(players)
plan,err=S.plan(inst,players)
assert(plan,err)
assert(plan[8].id==9)
ids={12,2,1,9}
plan,err=S.plan(inst,players)
assert(not plan and err:find("found 2",1,true))
inst.boss.x="bad"
assert(not S.plan(inst,players,"p1"))
print("spawn plan: ordered distinct tiles, cyclic links, boss reservation, inadequate map, invalid coordinates passed")
