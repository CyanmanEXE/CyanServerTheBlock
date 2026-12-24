-- Run from the server root with Lua 5.2+ or compatible texlua.
-- Exercise the actual mission preload list and preloader with mocked native
-- asset registration and no authored enemies. The legacy menu assets are
-- deliberately absent; mission-specific dependencies must still be sent.
local root = "scripts/ezlibs-custom/nebulous-liberations/liberations/"
local legacy = "/server/assets/ezlibs-custom/nebulous-liberations/" .. "ui/"
local requested = {}
Net = {
    list_objects = function() return {} end,
    has_asset = function(path) return path:sub(1,#legacy) ~= legacy end,
    provide_asset = function(_,path)
        assert(path:sub(1,#legacy) ~= legacy, "legacy menu asset requested")
        requested[path] = true
        return true
    end,
}
package.loaded[root.."logger"] = {spawning={info_data=function() end, warn_data=function() end}}
package.loaded[root.."enemy_config"] = {}
local Constants = require(root.."constants")
local Preloader = require(root.."preloader")
local original_open = io.open
io.open = function(path)
    if path:find("nebulous-liberations/".."ui/",1,true) then return nil end
    return {read=function() return "" end, close=function() end}
end
local ok,success,templates,failed = pcall(Preloader.update,"test_mission",{})
io.open = original_open
assert(ok,success)
assert(success and templates==0 and failed==0, "mission preload failed")
for _,path in ipairs(Constants.PreloadAssets) do assert(requested[path], path) end
assert(requested["/server/assets/net-games/meters/liberation-order-points/base-guage-3slice.png"])
for _,prefix in ipairs({"fonts_gradient_digit_", "fonts_gradient_red_digit_"}) do
    for i=0,9 do
        local path = "/server/assets/net-games/fonts/hp-digits/"..prefix..i
        assert(requested[path..".png"] and requested[path..".animation"], path)
    end
end
assert(requested["/server/assets/ezlibs-custom/nebulous-liberations/tiles/attack indicator.png"])
print("PASS: mission preloader succeeds without legacy menu assets; mission tiles, gauge, HP digits and effects retained")
