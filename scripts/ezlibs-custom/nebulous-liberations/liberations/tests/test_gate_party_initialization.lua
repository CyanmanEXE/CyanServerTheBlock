-- Exercise the real Liberation plugin initialization with cached regions and
-- waiting-map config discovered before/after gates.
local logger = {}
for _,k in ipairs({"debug_data","warn_data","error_data","info_data","warn","info"}) do logger[k]=function() end end
logger.register_subsystem=function() return logger end
package.loaded["scripts/logger/logger"]={register=function() return logger end}
package.loaded["scripts/ezlibs-scripts/helpers"]={}
package.loaded["scripts/ezlibs-scripts/object_registry"]={register_handler=function() end}
package.loaded["scripts/ezlibs-custom/nebulous-liberations/liberations/validation"]={report=function() end}
package.loaded["scripts/ezlibs-custom/nebulous-liberations/liberations/panel_registry"]={register=function() end}
package.loaded["scripts/ezlibs-custom/nebulous-liberations/liberations/mission_selector"]={register=function() end}
package.loaded["scripts/ezlibs-custom/nebulous-liberations/liberations/tileset_embedder"]={
    run=function() return {and_then=function(fn) fn() end} end
}
local question, reply
package.loaded["scripts/ezlibs-custom/nebulous-liberations/player"]={new=function(_,id)
    return {id=id,question_with_mug=function(_,text)
        question=text; return {and_then=function(fn) reply=fn end}
    end}
end}
package.loaded["scripts/ezlibs-custom/nebulous-liberations/liberations/instance"]={}
local Cache=require("scripts/ezlibs-scripts/ezcache")
local Region={id=10,type="Party Area Trigger",x=5,y=5,z=3,width=3,height=3,data={type="rect"}}
Cache.cache.hub={["10"]=Region,
 ["11"]={id=11,type="NPC",custom_properties={["Party Area Trigger"]="12"}},
 ["12"]={id=12,type="Party Area Trigger",x=20,y=20,z=3,width=3,height=3,data={type="rect"}}}
local objects={
    hub={[1]={id=1,type="Liberation Gate",custom_properties={
        ["Liberation Map File Name"]="mission",["Party Area"]=false,["Party Area Trigger"]="10"
    }}},
    wide={[2]={id=2,class="Liberation Gate",custom_properties={
        ["Liberation Map File Name"]="mission",["Party Area"]="true",["Party Area Trigger"]="0"
    }}},
    mission={[3]={id=3,type="Liberation Config",custom_properties={
        ["Waiting Area"]="hub",["Respawn Area"]="hub"
    }}},
}
local current_area="hub"; local current_pos={x=6,y=6,z=3}
Net={
    list_areas=function() return {"mission","hub","wide"} end,
    get_area_name=function(a) return a end,
    get_area_custom_properties=function(a)
        -- A later legacy property must also not promote the regional map.
        if a=="wide" then return {["Waiting Area"]="hub"} end
        return {}
    end,
    list_objects=function(a) local ids={} for id in pairs(objects[a] or {}) do ids[#ids+1]=id end return ids end,
    get_object_by_id=function(a,id) return (objects[a] or {})[id] end,
    is_player=function(id) return id=="P" end,
    get_player_area=function() return current_area end,
    get_player_position=function() return current_pos end,
    on=function() end,
}
local Plugin=require("scripts/ezlibs-custom/nebulous-liberations/main")
local Recruit=require("scripts/ezlibs-scripts/ezparty-interactions")
assert(not Recruit.is_party_area("hub"),"Waiting/Respawn Area must not promote a regional gate")
assert(Recruit.is_player_in_party_region("P",10),"cached gate-linked rectangle registered")
current_pos.z=0; assert(not Recruit.is_player_in_party_area("P")); current_pos.z=3
current_pos.x=8; assert(not Recruit.is_player_in_party_area("P")); current_pos.x=6
current_pos.x=21; current_pos.y=21; assert(Recruit.is_player_in_party_region("P",12),"cached Mission Prog region registered"); current_pos.x=6; current_pos.y=6
assert(Recruit.is_party_area("wide"),"explicit whole-area gate registered")
Plugin.handle_player_request("P")
local launched
Plugin.start_game_for_player=function(pid,destination) launched={pid,destination} end
Plugin.handle_object_interaction("P",1,0)
assert(question=="Start mission?" and reply)
reply(1); assert(launched[1]=="P" and launched[2]=="mission","regional gate launches original mission")
launched=nil; Plugin.handle_object_interaction("P",1,0); current_area="wide"; reply(1)
assert(not launched,"stale gate response after transfer")
Plugin.handle_object_interaction("P",2,0); reply(1)
assert(launched[2]=="mission","whole-area gate launches original mission")
print("PASS: actual Liberation initialization, waiting-area isolation, cached regional and whole-area gates, original start route, stale transfer guard")
