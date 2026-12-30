-- From the server root, run this file with Lua 5.2+.
local R="scripts/ezlibs-custom/nebulous-liberations/liberations/"
local function noop() end
local function stub(name,t)package.loaded[R..name]=t end
local log=setmetatable({},{__index=function()return noop end})
stub("logger",setmetatable({},{__index=function()return log end}))
for _,n in ipairs({"enemy_actor","guard_interception","ai/attack_runtime","constants","ai/patterned_attack"})do stub(n,{}) end
stub("enemy_selection",{new=function()return {set_shape=noop} end})
stub("enemy_helpers",{find_closest_player_session=noop})
local prepared
stub("preloader",{provide_template=function(_,v)prepared=v end})
Net={list_objects=function()return {}end,set_bot_minimap_color=noop,create_bot=function(t)
 assert(t.texture_path==prepared.texture_path and t.animation_path==prepared.animation_path)
 return 1
end}
local T=require(R.."enemy_templates")
local C=require(R.."enemy_config")
local L=require("scripts/ezlibs-scripts/ezencounters/liberation")
for name,expected in pairs({Cannodumb={[1]=50,[2]=80,[3]=140,[4]=190},Quaker={[1]=80,[2]=110,[3]=200,[4]=230,[8]=450},
 Piranha={[1]=70,[2]=120,[3]=150,[4]=180,[6]=140,[7]=210,[8]=300}}) do
 for i,hp in pairs(expected) do
  local v=T[name].ranks[i]
  local cfg=C.resolve("clone",{custom_properties={Spawns=name,["Battle Rank"]=i,["OW Attack Range"]=6}})
  assert(cfg.battle_rank==i-1)
  local bot=T.create({area_id="clone"},{x=1,y=1,z=0},"Up Left",name,{battle_rank=cfg.battle_rank})
  C.apply(bot,cfg)
  assert(prepared==v and bot.health==hp and bot.attack_profile.name==v.profile_key)
  assert(bot.attack_profile.stages[1].range==6 and v.attack_profile.stages[1].range~=6)
  if name=="Piranha" then assert(bot.attack_profile.stages[2].offset_y==5 and bot.attack_profile.stages[2].range==1) end
  local data=L.build({enemies={{name=name,rank=1}}},{},bot)
  assert(data.enemies[1].rank_override==i-1 and data.enemies[1].max_hp==hp)
 end
 assert(C.resolve("clone",{custom_properties={Spawns=name,["Battle Rank"]=5}}).battle_rank==0)
end
print("PASS ranked bot handoff")
local captured
require(R.."enemies/ranked_template")("Piranha",{body="npcs/fish"},{
 [1]={tier="V1",hp=70},[2]={tier="V2",hp=120,body="npcs/fish2",windup_state="CHARGE",hold_state="HOLD"},
 [8]={tier="NM",hp=300,texture="npcs/n.png",animation="npcs/other.animation"}
},function() return {stages={{effect="arrow"}}} end)({register=function(_,v)captured=v.ranks end})
assert(captured[1].texture_path:match("npcs/fish%.png$"))
assert(captured[2].animation_path:match("npcs/fish2%.animation$") and captured[2].windup_state=="CHARGE" and captured[2].hold_state=="HOLD")
assert(captured[8].texture_path:match("npcs/n%.png$") and captured[8].animation_path:match("npcs/other%.animation$"))
