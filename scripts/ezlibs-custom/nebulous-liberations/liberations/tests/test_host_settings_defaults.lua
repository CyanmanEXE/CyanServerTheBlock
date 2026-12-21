-- Test actual EnemyConfig resolution without spawning a boss or booting ONB.
local P="scripts/ezlibs-custom/nebulous-liberations/liberations/"
package.loaded[P.."logger"]={config={debug_data=function() end},map_problems={error_data=function() end,warn_data=function() end}}
package.loaded[P.."enemy_templates"]={TestBoss={max_health=1200}}
local objects={
    [1]={id=1,type="Boss Dark Panel",custom_properties={["Bot Config"]=2}},
    [2]={id=2,type="Bot Config",custom_properties={["Enemy Template"]="TestBoss",["Max HP"]=1400}},
}
local area={}
Net={
    list_objects=function() return {1,2} end,
    get_object_by_id=function(_,id) return objects[id] end,
    get_area_custom_property=function(_,name) return area[name] end,
}
local H=require(P.."host_settings")
local C=require(P.."enemy_config")
local defaults=H.defaults("fixture")
assert(defaults.boss_hp==1400 and defaults.liberator_hp==nil)
assert(H.label("boss_hp",nil,defaults)=="Map 1400")
assert(H.label("liberator_hp",nil,defaults)=="Own HP")
assert(H.label("boss_hp",987,defaults)=="987")
area["Versus Boss HP"]="2100";area["Versus Liberator HP"]="750"
defaults=H.defaults("fixture")
assert(defaults.boss_hp==2100 and defaults.liberator_hp==750)
area["Versus Boss HP"]="0";area["Versus Liberator HP"]="10000"
objects[1].custom_properties["Boss Health Override"]="1600"
defaults=H.defaults("fixture")
assert(defaults.boss_hp==1600 and defaults.liberator_hp==nil)
objects[1].custom_properties["Boss Health Override"]=nil
objects[2].custom_properties["Max HP"]=nil
C.clear_area("fixture")
assert(H.defaults("fixture").boss_hp==1200)
objects[2].custom_properties["Enemy Template"]="Missing"
assert(H.label("boss_hp",nil,H.defaults("fixture"))=="Map HP")
print("PASS: true map HP properties, Bot Config HP, legacy override, template fallback, own HP, unresolved default")
