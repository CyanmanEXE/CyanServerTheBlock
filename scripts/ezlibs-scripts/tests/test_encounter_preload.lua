-- Run from server root. Optionally pass the directory containing the eight
-- shared packages to test the real static ZIP registry instead of a fixture.
local p="scripts/ezlibs-scripts/ezencounters/"
local reg=require(p.."registry")
local config=require(p.."preload_config")
local enums=require("scripts/libs/enums")
local root="/server/assets/ezlibs-assets/ezencounters/"
local normal=root.."ezencounters-liberation-liberationnormalmode.zip"
-- Fixture tests multiple paths independently of production preload policy.
local runner=root.."ezencounters-runner.zip"
config.priority={"ezencounters.zip", "ezencounters-liberation-liberationnormalmode.zip", "ezencounters-runner.zip"}
local debug_path=root.."ezencounters-liberation-debuglib.zip"
local hard=root.."ezencounters-liberation-liberationhardmode.zip"
local areas={hub={[reg.standard]=true},other={[reg.standard]=true},normal={[normal]=true},
    hard={[hard]=true},debug={[debug_path]=true},bad={[root.."ezencounters-bad.zip"]=true,
        [root.."com_louise_Cragger.zip"]=true,["/server/assets/custom.zip"]=true}}
if arg[1] then
    -- Legacy multi-package fixture requires the original archive set.
    require(p.."scale_registry").init(arg[1])
else
    reg.inspect=function(path)
        if path:find("bad") then return {error="invalid"} end
        return {verified=true,parsers={standard=true}}
    end
end
local area,busy,requests,live={}, {}, {}, {}
Net={
    is_player=function(pid)return live[pid] end,
    is_player_battling=function(pid)return busy[pid] end,
    get_player_area=function(pid)return area[pid] end,
    provide_asset_for_player=function(pid,path,hint)
        assert(hint[1]==enums.AssetType.DATA and hint[2]==enums.PackageType.ENCOUNTER)
        table.insert(requests[pid],path)
        if path==runner then error("injected") end
        if path==normal then return false end
    end,
}
local pre=require(p.."preload").new(areas,config)
for _,pid in ipairs({"P","Q"}) do
    area[pid]="hub";live[pid]=true;requests[pid]={}
    pre.join(pid);pre.join(pid)
end
busy.Q=true
pre.tick(.25);assert(#requests.P==0)
pre.tick(.25);assert(requests.P[1]==reg.standard and #requests.Q==0)
pre.tick(5);assert(#requests.P==2 and requests.P[2]==normal)
pre.tick(2);pre.tick(2);pre.tick(2)
assert(#requests.P==4 and requests.P[3]==runner and requests.P[4]==hard)
area.P="debug";pre.transfer("P");pre.tick(2);assert(requests.P[5]==debug_path)
pre.transfer("P");pre.tick(4);assert(#requests.P==5)
busy.Q=false;pre.leave("Q");pre.tick(2);assert(#requests.Q==0)
area.Q="hard";pre.join("Q");pre.tick(.5);assert(requests.Q[1]==hard)
live.Q=false;pre.tick(2);live.Q=true;pre.tick(2);assert(#requests.Q==1)
config.enabled=false
local off=require(p.."preload").new(areas,config)
off.join("P");off.tick(4);assert(#requests.P==5)
print("PASS join pacing, real enum hints, duplicate paths, errors, battle pause, transfer, disconnect and disable")
