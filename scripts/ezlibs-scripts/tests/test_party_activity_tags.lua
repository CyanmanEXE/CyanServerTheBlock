local areas={A='hub',B='hub',C='hub',D='hub',E='remote',F='hub',G='hub'}
Net={is_player=function(p)return areas[p]~=nil end,get_player_area=function(p)return areas[p] end,get_player_position=function()return {x=1,y=1,z=0} end,get_area_custom_properties=function()return {} end,on=function()end}
require("scripts/activityAPI/authority").map.get_for_player = ({get_for_player=function()end}).get_for_player
package.loaded['scripts/ezlibs-scripts/eztriggers/eztriggers']={add_tile_interaction_trigger=function()return true end}
local P=require('scripts/activityAPI/party')
local I=require('scripts/ezlibs-scripts/ezparty-interactions')
local L=require('scripts/activityAPI/lobby')
local function make(p,a,m) return assert(P.create(p,{visibility='public',activity=a,mission_area_id=m})) end
local a=make('A','nebulous-liberations','mission_a');make('B','tournament');make('C','footbomb');make('D','nebulous-liberations','mission_b');make('E','nebulous-liberations','mission_c');make('G','social')
local function region(id,opts) assert(I.register_party_area('hub',{id=id,type='Party Area Trigger',data={type='rect'},x=0,y=0,z=0,width=3,height=3},opts)) end
region(1,{activity='nebulous-liberations',mission_area_id='mission_a'});region(2,{activity='nebulous-liberations',selector=true})
local v=I.list_visible('F','1');assert(#v==1 and v[1].party.id==a.id and v[1].joinable)
v=I.list_visible('F','2');assert(#v==3);for _,x in ipairs(v) do assert(x.party.activity=='nebulous-liberations');if x.party.leader_id=='E' then assert(not x.joinable) end end
v=I.list_visible('F');assert(#v==1 and v[1].party.activity=='social')
assert(#P.list('public','tournament')==1);assert(not L.create('footbomb',{party_id=a.id}));assert(not P.create('F',{activity='footbomb',mission_area_id='bad'}))
local menu=require('scripts/ezlibs-scripts/ezparty-menu');assert(menu.rows({{party=a}})[1].text:find('mission_a',1,true))
print('PASS: activity isolation, gate scope, selector visibility, remote admission restriction, lobby validation, mission label')
