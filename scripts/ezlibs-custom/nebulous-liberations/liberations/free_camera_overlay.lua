-- The clean camera view belongs to one PlayerControl camera session.
-- Use existing cursor resources and UISafe's stable sprite instances.
local UISafe = require("scripts/net-games/ui-safe")
local Overlay = {}
Overlay.__index = Overlay

local TEXTURE="/server/assets/net-games/cursors/vibrant_text_cursor.png"
local ANIMATION="/server/assets/net-games/cursors/text_cursor.animation"
-- UISafe uses the 240x160 virtual screen. Keep an inset even at full bob.
local DIRECTIONS={
    {name="Up",    state="CURSOR_UP",    x=120,y=11, dx=0, dy=-1},
    {name="Right", state="CURSOR_RIGHT", x=236,y=80, dx=1, dy=0},
    {name="Down",  state="CURSOR_DOWN",  x=120,y=149,dx=0, dy=1},
    {name="Left",  state="CURSOR_LEFT",  x=11, y=80, dx=-1,dy=0},
}
local IDLE_BRIGHTNESS=144
local ACTIVE_MIN=200
local ACTIVE_MAX=255
local BOB_DISTANCE=3
local PERIOD=1.2
local ANIMATION_STEP=1/15
local SCALE=2
local Z=245

local function sprite_id(direction)
    return "liberation_survey_cursor_"..direction.name
end

function Overlay.new(mission,player_id)
    return setmetatable({mission=mission,player_id=player_id,arrows={},elapsed=0},Overlay)
end

function Overlay:_draw(direction,active,phase)
    -- One slow, continuous pulse. Quantize shade and position to avoid
    -- excessive redraw packets while retaining immediate directional feedback.
    local pulse=active and (.5+.5*math.cos(phase*2*math.pi/PERIOD)) or 0
    local shade=active and math.min(ACTIVE_MAX,
        math.floor((ACTIVE_MIN+(ACTIVE_MAX-ACTIVE_MIN)*pulse)/5+.5)*5)
        or IDLE_BRIGHTNESS
    local offset=active and math.floor(BOB_DISTANCE*pulse*2+.5)/2 or 0
    local ok=UISafe.draw(self.player_id,sprite_id(direction),TEXTURE,{
        anim_path=ANIMATION,anim_state=direction.state,
        x=direction.x+direction.dx*offset,y=direction.y+direction.dy*offset,
        z=Z,scale=SCALE,r=shade,g=shade,b=shade,color_mode=0,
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
    return true
end

function Overlay:update(dt,direction)
    if self.closed or not self.opened then return end
    dt=math.max(0,tonumber(dt) or 0)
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
