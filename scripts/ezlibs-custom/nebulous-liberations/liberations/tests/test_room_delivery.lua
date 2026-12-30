-- Exercise actual per-player provisioning using the installed sprites.
local root='scripts/ezlibs-custom/nebulous-liberations/liberations/'
local art='/server/assets/ezlibs-custom/nebulous-liberations/bots/'
local arrow=art..'attacks/arrow'
local impact=art..'attacks/arrow_impact'
local thunder=art..'attacks/thunder'
local cloud=art..'npcs/thunder_cloud'
local requests,occupants={},{}
local reject=true
Net={
    list_players=function(area)return occupants[area] or {} end,
    provide_asset=function() return true end,
    provide_asset_for_player=function(id,p)
        requests[id]=requests[id] or {}
        local record=requests[id]
        record[p]=(record[p] or 0)+1
        if id=='A' and p==arrow..'.png' and reject then return false end
        if p:match('%.animation$') then
            assert(record[p:gsub('%.animation$','.png')],'animation before texture')
        end
    end,
}
package.loaded[root..'logger']={spawning={warn_data=function()end}}
local P=require(root..'preloader')
assert(P.provide_profile('clone1',{stages={{effect='arrow'},{effect='arrow_impact'}}},'Piranha'))
assert(P.provide_profile('clone2',{sequence={kind='spawn',control='auto',skin='cloud',
    phases={{effect='thunder'},{effect='snowball'}}}},'Cloud'))
assert(not next(requests))
assert(not P.prepare_player('clone1','A'))
local a=requests.A
assert(a[arrow..'.png']==1 and not a[arrow..'.animation'])
assert(a[impact..'.animation']==1 and not a[thunder..'.png'])
reject=false
assert(P.prepare_player('clone1','A'))
assert(a[arrow..'.png']==2 and a[arrow..'.animation']==1 and a[impact..'.png']==1)
assert(P.prepare_player('clone2','B'))
local b=requests.B
assert(b[cloud..'.animation']==1 and b[thunder..'.animation']==1 and not b[arrow..'.png'])
assert(b[art..'attacks/snowball.animation']==1)
occupants.clone1={'A'}
assert(P.provide_profile('clone1',{stages={{effect='arrow'}}},'Piranha'))
assert(a[arrow..'.animation']==1)
assert(P.provide_profile('clone1',{sequence={kind='command',phases={{effect='fireball'}}}},'Relay'))
assert(a[art..'attacks/fireball.animation']==1)
assert(P.prepare_player('clone1','B'))
assert(b[art..'attacks/fireball.animation']==1 and b[arrow..'.animation']==1)
P.forget_player('clone1','A')
assert(P.prepare_player('clone1','A') and a[arrow..'.animation']==2)
P.clear('clone1')
assert(P.prepare_player('clone1','C') and not requests.C)
assert(P.prepare_player('clone2','B') and b[cloud..'.png']==1)
print('PASS: room provisioning, retry, late arrival, cache isolation and cleanup')
