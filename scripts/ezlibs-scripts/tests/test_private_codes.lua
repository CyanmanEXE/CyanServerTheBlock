-- Run offline from the server root. Force collisions and leading zeroes.
local areas={A="hub",B="hub",C="hub",D="hub",E="hub",F="hub"}
Net={is_player=function(pid) return areas[pid]~=nil end,
    get_player_area=function(pid) return areas[pid] end,
    get_area_custom_properties=function()return {} end,on=function() end}
local P=require("scripts/activityAPI/party")
local I=require("scripts/ezlibs-scripts/ezparty-interactions")
local Menu=require("scripts/ezlibs-scripts/ezparty-menu")
local function code(pid) return P.get_for_player(pid).invite_code end
local original=math.random
math.random=function()return 0 end
local a=assert(P.create("A",{visibility="public",max_members=2}))
assert(not code("A") and P.set_visibility("A","private") and code("A")=="0000")
assert(P.create("B",{activity="tournament"}))
assert(code("B")=="0001" and not P.get(a.id).invite_code and not P.list("private")[1].invite_code)
assert(P.set_visibility("A","private") and code("A")=="0000")
local opts
Async={promisify=function(co) assert(coroutine.resume(co));return co end,
    await=function()coroutine.yield()end}
package.loaded["scripts/ezlibs-scripts/ezparty-menu"]={select=function(_,_,options)opts=options end}
local co=assert(I.browse("C",{activity="social"}))
assert(opts.get_actions()[2].text=="Join Private Party")
assert(not opts.join_private("0001") and not opts.join_private("000"))
areas.A="away";assert(not opts.join_private("0000"))
areas.A="hub";assert(opts.join_private("0000"))
assert(P.same_party("A","C") and code("C")=="0000")
local rows=Menu.rows(opts.candidates(),{player_id="C"})
assert(rows[1].text=="Invite Code:" and rows[1].right=="0000" and rows[1].selectable==false and rows[2].id==a.id)
assert(Menu.roster_rows(P.get_for_player("C"),"C")[1].right=="0000")
assert(not P.join_by_code("D","0000") and not P.join("D",a.id))
assert(coroutine.resume(co))
assert(P.kick("A","C") and code("A")=="0002" and not P.join_by_code("C","0000"))
assert(P.set_visibility("A","public") and not code("A") and not P.join_by_code("D","0002"))
assert(P.disband("B") and not P.join_by_code("D","0001"))
assert(P.create("D",{reconnect_seconds=0}) and code("D")=="0000")
P.handle_disconnect("D");assert(not P.join_by_code("E","0000"))
assert(P.create("E") and code("E")=="0000")
assert(P.leave("E") and not P.join_by_code("F","0000"))
math.random=original
print("PASS: private code lifecycle, visibility, scope, collision, capacity and kick")
