-- Mission HUD policy stays here. MenuAPI only draws the directional overlay.
local Arrows=require("scripts/net-games/menuAPI/directional_overlay")
local Palette=require("scripts/ezlibs-custom/nebulous-liberations/liberations/free_camera_palette")
local Hint=require("scripts/ezlibs-custom/nebulous-liberations/liberations/free_camera_hint")
local VisualScope=require("scripts/net-games/visual_scope")
local Overlay = {}
Overlay.__index = Overlay

function Overlay.new(mission,player_id)
    local visuals=VisualScope.new()
    return setmetatable({mission=mission,player_id=player_id,visuals=visuals,
        arrows=visuals:own(Arrows.new(player_id,{palette=Palette})),
        hint=visuals:own(Hint.new(player_id),"hide")},Overlay)
end
function Overlay:open()
    if not self.arrows:show() then return false end
    local mission=self.mission
    local gauge=mission.points_gauges and mission.points_gauges[self.player_id]
    if gauge and gauge.visible then
        self.gauge=gauge
        gauge:hide()
    end
    if mission.hp_indicator_state then
        local HP=require("scripts/ezlibs-custom/nebulous-liberations/liberations/hp_indicators")
        self.release_hp=HP.suppress_viewer(mission,self.player_id)
    end
    self.opened=true
    self.hint:update(self.can_track and Hint.ACTIVE or Hint.EXIT,0)
    return true
end

function Overlay:set_tracking(tracking)
    if self.closed or self.tracking==tracking then return end
    self.tracking=tracking
    if tracking then self.arrows:hide() else self.arrows:show() end
    self.hint:update(tracking and Hint.RETURN or (self.can_track and Hint.ACTIVE or Hint.EXIT),0)
end

function Overlay:set_can_track(available)
    available=available==true
    if self.can_track==available then return end
    self.can_track=available
    if self.opened and not self.closed and not self.tracking then
        self.hint:update(available and Hint.ACTIVE or Hint.EXIT,0)
    end
end

function Overlay:update(dt,direction)
    if self.closed or not self.opened then return end
    dt=math.max(0,tonumber(dt) or 0)
    self.hint:update(self.tracking and Hint.RETURN or (self.can_track and Hint.ACTIVE or Hint.EXIT),dt)
    self.arrows:update(dt,direction)
end

function Overlay:close()
    if self.closed then return end
    self.closed=true
    self.visuals:dispose()
    local mission=self.mission
    -- A transfer/disconnect must never redraw the old mission UI in a lobby.
    local ok,restore=pcall(function()
        return not mission.disposed and Net.is_player(self.player_id)
            and Net.get_player_area(self.player_id)==mission.area_id
    end)
    restore=ok and restore
    if self.release_hp then pcall(self.release_hp,restore);self.release_hp=nil end
    if restore and self.gauge and mission.points_gauges
        and mission.points_gauges[self.player_id]==self.gauge then
        pcall(self.gauge.show,self.gauge)
    end
    self.gauge=nil
end

return Overlay
