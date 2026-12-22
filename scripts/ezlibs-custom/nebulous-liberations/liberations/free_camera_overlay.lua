-- The clean camera view belongs to one PlayerControl camera session.
-- Use the bright grayscale cursor atlas and UISafe's stable sprite instances.
local UISafe = require("scripts/net-games/ui-safe")
local Palette=require("scripts/ezlibs-custom/nebulous-liberations/liberations/free_camera_palette")
local Hint=require("scripts/ezlibs-custom/nebulous-liberations/liberations/free_camera_hint")
local Overlay = {}
Overlay.__index = Overlay

local TEXTURE="/server/assets/net-games/cursors/bright_grayscale_text_cursor.png"
local ANIMATION="/server/assets/net-games/cursors/bright_grayscale_text_cursor.animation"
-- UISafe uses a 240x160 virtual screen and the atlas is drawn at 2x.
-- Measure the tip's OUTER edge (including its black outline) relative to
-- each animation origin, not the frame's center. Down/Right use the far
-- edge of the final opaque pixel so they touch without clipping.
-- The perpendicular .5 centers the one-pixel-wide tip on the screen axis.
local SCREEN_W,SCREEN_H=240,160
local DIRECTIONS={
    {name="Up",    state="CURSOR_UP",    edge_x=SCREEN_W/2,edge_y=0,          tip_x=.5,tip_y=-7, dx=0, dy=-1},
    {name="Right", state="CURSOR_RIGHT", edge_x=SCREEN_W,  edge_y=SCREEN_H/2, tip_x=0, tip_y=.5, dx=1, dy=0},
    {name="Down",  state="CURSOR_DOWN",  edge_x=SCREEN_W/2,edge_y=SCREEN_H,   tip_x=.5,tip_y=8,  dx=0, dy=1},
    {name="Left",  state="CURSOR_LEFT",  edge_x=0,         edge_y=SCREEN_H/2, tip_x=-9,tip_y=.5, dx=-1,dy=0},
}
-- The bright atlas preserves the black outline and has light grayscale
-- interior pixels for multiplicative tinting. Keep alpha fully opaque so
-- background colors cannot dull the flashing arrow.
-- Equal tip clearance at rest; at the outward peak the clearance is zero.
local BOB_DISTANCE=3
local PERIOD=Palette.period
local ANIMATION_STEP=1/15
local SCALE=2
local Z=245

local function sprite_id(direction)
    return "liberation_survey_cursor_"..direction.name
end

function Overlay.new(mission,player_id)
    return setmetatable({mission=mission,player_id=player_id,arrows={},elapsed=0,hint=Hint.new(player_id)},Overlay)
end

function Overlay:_draw(direction,active,phase)
    -- One slow, continuous pulse. Quantize shade and position to avoid
    -- excessive redraw packets while retaining immediate directional feedback.
    local pulse=active and Palette.pulse(phase) or 0
    local offset=active and math.floor(BOB_DISTANCE*pulse*2+.5)/2 or 0
    local inset=BOB_DISTANCE-offset
    local ok=UISafe.draw(self.player_id,sprite_id(direction),TEXTURE,{
        anim_path=ANIMATION,anim_state=direction.state,
        x=direction.edge_x-direction.tip_x-direction.dx*inset,
        y=direction.edge_y-direction.tip_y-direction.dy*inset,
        z=Z,scale=SCALE,
        a=255,opacity=255,r=Palette.channel("r",active,pulse),
        g=Palette.channel("g",active,pulse),b=Palette.channel("b",active,pulse),
        color_mode=Palette.color_mode,
    })
    assert(ok,"free camera cursor draw failed: "..direction.name)
end

function Overlay:open()
    if self.closed then return false end
    -- First draw all four idle arrows. The caller owns rollback if an asset
    -- or subsequent UI operation fails partway through this transaction.
    for _,direction in ipairs(DIRECTIONS) do
        self.arrows[direction.name]={active=false,phase=0}
        self:_draw(direction,false,0)
    end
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
    for _,direction in ipairs(DIRECTIONS) do
        self.arrows[direction.name]={active=false,phase=0}
        if tracking then UISafe.erase(self.player_id,sprite_id(direction))
        else self:_draw(direction,false,0) end
    end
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
    if self.tracking then return end
    self.elapsed=self.elapsed+dt
    local animate=self.elapsed>=ANIMATION_STEP
    if animate then self.elapsed=self.elapsed%ANIMATION_STEP end
    for _,arrow in ipairs(DIRECTIONS) do
        local item=self.arrows[arrow.name]
        local active=direction~=nil and direction:find(arrow.name,1,true)~=nil
        if item.active~=active then
            -- Reset the old arrow immediately even if the animation interval
            -- has not passed. Newly held arrows start bright; shared axes
            -- keep bobbing uninterrupted when a diagonal becomes cardinal.
            item.active=active
            item.phase=0
            self:_draw(arrow,active,item.phase)
        elseif active then
            item.phase=(item.phase+dt)%PERIOD
            if animate then self:_draw(arrow,true,item.phase) end
        end
    end
end

function Overlay:close()
    if self.closed then return end
    self.closed=true
    self.hint:hide()
    for _,direction in ipairs(DIRECTIONS) do
        pcall(UISafe.erase,self.player_id,sprite_id(direction))
    end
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
