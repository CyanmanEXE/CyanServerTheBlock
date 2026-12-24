local S=require("scripts/net-games/menuAPI/settings")
local Menu,active={},nil
function Menu.get_state() return active end
function Menu.open(_,spec) active=spec;return spec end
function Menu.set_rows(_,rows,preserve) assert(preserve);active.rows=rows end
function Menu.close(_,opts)
    local old=active
    active=nil
    old.on_close(opts.reason)
end
local function act(key,delta)
    for i,row in ipairs(active.rows) do
        if row.id==key then
            if delta then return active.on_horizontal(row,i,delta,active) end
            return active.on_confirm(row,i,active)
        end
    end
    error(key)
end
local opts={{value=false,label="Own"},{value=100,label="100"},{value=200,label="200"}}
assert(select(2,S.step_choice(opts,150,-1))==100)
assert(select(2,S.step_choice(opts,150,1))==200)
assert(select(2,S.step_choice(opts,200,1,true))==false)
assert(not S.step_choice(opts,false,-1,false))
local original={hp=1,mode=false,flag=false}
local result,count,ok,finish=nil,0,true,nil
local spec={initial=original,is_current=function() return ok end,
    fields={
        {id="hp",kind="number",step=100,min=1,max=9999,grid=true,
            edit=function(_,_,_,done) finish=done end},
        {id="mode",kind="choice",choices=opts},
        {id="flag",kind="toggle"},
        {id="fixed",kind="toggle",enabled=false},
        {id="info",kind="readonly"},
        {id="reset",kind="reset",keys={"hp"}},
        {id="apply",kind="apply"},{id="cancel",kind="cancel"},
    },validate=function(d) return d.flag end}
local function done(d) count=count+1;result=d end
local first=S.open(Menu,1,spec,done)
act("hp",1);assert(active.rows[1].value==100)
act("hp");finish(9999);finish(42);act("hp",-1)
assert(active.rows[1].value==9900)
act("mode");assert(active.rows[2].value=="100")
act("fixed");act("info");act("apply");assert(active==first)
act("flag");act("hp");local stale=finish
act("cancel");assert(not result and count==1)
local second=S.open(Menu,1,spec,done)
stale(123);first.on_close("select")
assert(active==second and active.rows[1].value==1 and count==1)
act("hp");finish(10000);assert(active.rows[1].value==1)
act("hp");finish(nil);assert(active.rows[1].value==1)
act("reset");act("flag");act("apply")
assert(count==2 and result.flag and result.hp==nil and result.fixed==nil and result.mode==false)
assert(original.hp==1 and original.flag==false and original.mode==false)
S.open(Menu,1,spec,done);ok=false;act("flag")
assert(count==3 and not active and result==nil)
print("PASS: settings drafts, validation, bounds, grid, false values, reset, stale edits and cancellation")
