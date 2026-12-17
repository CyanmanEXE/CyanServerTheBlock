-- Run from the server root: lua scripts/net-game-tourney/tests/test_centered_squash.lua
local Constants = require("scripts/net-game-tourney/tournament-constants")
local layers, calls = {}, {}
local function get(player, id) return layers[player .. ":" .. id] end
local hooks
Net = { is_player = function() return true end, has_asset = function() return true end }
Async = {
    promisify = function(co)
        local ok, result = coroutine.resume(co)
        assert(ok, result)
        return result
    end,
    await = function() if hooks then hooks() end end,
    sleep = function() end,
}
package.loaded["scripts/displayer/displayer"] = {}
package.loaded["scripts/net-games/main"] = {
    add_ui_element = function(id, player, texture, anim, state, x, y, z, sx, sy)
        layers[player .. ":" .. id] = { x=x, y=y, z=z, sx=sx, sy=sy, state=state }
    end,
    update_ui_element = function(id, player, props)
        local item = assert(get(player, id))
        for k,v in pairs(props) do item[k] = v end
        if id:match("_MUG_") then calls[#calls+1] = {id=id, player=player, y=item.y, sy=item.sy} end
    end,
    remove_ui_element = function(id, player) layers[player .. ":" .. id] = nil end,
}
-- Differing source scales, nonzero origins and asymmetric art padding.
-- Frame center is 13 virtual pixels below the original slot anchor.
package.loaded["scripts/boom/main"] = {
    load = function(path)
        if path == Constants.default_mug_anim:gsub("^/server/", "") then
            return {states={UI={framelist={{h=48,originy=2}}}}}
        elseif path == Constants.mug_frame_anim_path:gsub("^/server/", "") then
            return {states={
                active={framelist={{h=30,originy=2}}},
                MOVING={framelist={{h=28,originy=3},{h=26,originy=5}}},
            }}
        end
    end,
}
local UI = require("scripts/net-game-tourney/tournament-ui")
local t = { id="fixture", config={}, participants={{id="winner",mugshot="portrait.png"}},
    ui_state={positions={{participant_id="winner",x=34,y=132,z=4}}} }
local m, f = UI.visual_id(t.id,"MUG_1"), UI.visual_id(t.id,"MUG_FRAME_1")
local function near(a,b) assert(math.abs(a-b)<1e-8, tostring(a).." ~= "..tostring(b)) end
local function verify(player, base, fraction, moving)
    local mug, frame = get(player,m), get(player,f)
    -- Shared pivot, full-size frame center remains at base+13.
    near(mug.sy, fraction)
    near(frame.sy, 2*fraction)
    near(mug.y, base+13*(1-fraction))
    -- MOVING union bounds are [-5,25], center 10 vs ACTIVE center 13.
    near(frame.y, base+13*(1-fraction)+(moving and fraction*3 or 0))
    near(frame.y + frame.sy*(moving and 10 or 13)/2, base+13)
end
assert(UI.show_board("a",t))
assert(UI.show_board("b",t))
verify("a",132,1)
local phases = 0
hooks = function()
    phases=phases+1
    verify("a",132,1-phases/5)
    verify("b",132,1)
end
assert(UI.squash_mugshot("a",t.id,1,0))
assert(phases==5)
hooks=nil
assert(UI.move_participant("a",t,"winner",{x=22,y=82,z=4}))
verify("a",82,0)
near(get("a",m).x,22)
near(get("a",f).z,5)
phases=0
hooks=function() phases=phases+1; verify("a",82,phases/5) end
assert(UI.unsquash_mugshot("a",t.id,1,0))
hooks=nil
verify("a",82,1)
-- Repeated squash/unsquash produces no cumulative position drift.
assert(UI.squash_mugshot("a",t.id,1,0))
assert(UI.unsquash_mugshot("a",t.id,1,0))
verify("a",82,1)
-- Battle frame state changes must preserve the reference pivot.
t.active_spectator_matches={ {player1={id="winner"}} }
UI.update_battling_frames("a",t)
verify("a",82,1,true)
assert(UI.squash_mugshot("a",t.id,1,0))
verify("a",82,0,true)
t.active_spectator_matches={}
UI.update_battling_frames("a",t)
assert(UI.unsquash_mugshot("a",t.id,1,0))
verify("a",82,1)
-- Newly rebuilt boards cannot be modified by stale in-flight squash work.
hooks=function() hooks=nil; assert(UI.show_board("a",t)) end
assert(UI.squash_mugshot("a",t.id,1,0)==false)
verify("a",132,1)
UI.invalidate_player_visual_jobs("a")
assert(UI.squash_mugshot("a",t.id,1,0)==false)
UI.cleanup("a")
assert(not get("a",m) and not get("a",f))
verify("b",132,1)
print("Centered squash: all assertions passed")
