-- Passive directional presentation. The owner calls update from its existing tick.
local UISafe=require("scripts/net-games/ui-safe")
local Overlay={}
Overlay.__index=Overlay
local serial=0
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

function Overlay.new(pid,opts)
    serial=serial+1
    return setmetatable({player_id=pid,prefix="menu_arrows_"..serial.."_",
        texture=opts.texture or TEXTURE,animation=opts.animation or ANIMATION,
        directions=opts.directions or DIRECTIONS,palette=assert(opts.palette),
        distance=opts.distance or 3,interval=opts.interval or 1/15,z=opts.z or 245,
        elapsed=0,arrows={}},Overlay)
end
function Overlay:_draw(direction,active,phase)
    -- One slow, continuous pulse. Quantize shade and position to avoid
    -- excessive redraw packets while retaining immediate directional feedback.
    local pulse=active and self.palette.pulse(phase) or 0
    local offset=active and math.floor(self.distance*pulse*2+.5)/2 or 0
    local inset=self.distance-offset
    local ok=UISafe.draw(self.player_id,self.prefix..direction.name,self.texture,{
        anim_path=self.animation,anim_state=direction.state,
        x=direction.edge_x-direction.tip_x-direction.dx*inset,
        y=direction.edge_y-direction.tip_y-direction.dy*inset,
        z=self.z,scale=2,
        a=255,opacity=255,r=self.palette.channel("r",active,pulse),
        g=self.palette.channel("g",active,pulse),b=self.palette.channel("b",active,pulse),
        color_mode=self.palette.color_mode,
    })
    assert(ok,"directional cursor draw failed: "..direction.name)
end

function Overlay:show()
    if self.closed or self.opened then return false end
    self.opened=true
    self.elapsed=0
    local ok,err=pcall(function()
        for _,direction in ipairs(self.directions) do
            self.arrows[direction.name]={active=false,phase=0}
            self:_draw(direction,false,0)
        end
    end)
    if not ok then self:hide();error(err) end
    return true
end
function Overlay:hide()
    if not self.opened then return end
    self.opened=false
    for _,direction in ipairs(self.directions) do
        pcall(UISafe.erase,self.player_id,self.prefix..direction.name)
    end
end
function Overlay:close()
    self:hide()
    self.closed=true
end
function Overlay:update(dt,direction)
    if self.closed or not self.opened then return end
    dt=math.max(0,tonumber(dt) or 0)
    self.elapsed=self.elapsed+dt
    local animate=self.elapsed>=self.interval
    if animate then self.elapsed=self.elapsed%self.interval end
    for _,arrow in ipairs(self.directions) do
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
            item.phase=(item.phase+dt)%self.palette.period
            if animate then self:_draw(arrow,true,item.phase) end
        end
    end
end

return Overlay
