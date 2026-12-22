-- One lower-left hint per owner. Use stable glyphs and a low-frequency,
-- quantized color update (no repeated layout/allocation during the pulse).
local Palette=require("scripts/ezlibs-custom/nebulous-liberations/liberations/free_camera_palette")
local H={}
H.__index=H
H.ACTIVATE="Press L To Activate Free-Cam"
H.EXIT="Press B To Exit Free-Cam"
H.RETURN="Press B To Return To Free-Cam"
H.TARGET="Press L To Target Entity"
H.ACTIVE=H.EXIT.."\n"..H.TARGET
local FONT="THICK"
local X,BOTTOM,MAX_WIDTH=4,156,106
local STEP=.20
local serial=0
function H.new(pid)
    serial=serial+1
    return setmetatable({pid=pid,prefix="liberation_camera_hint_"..serial.."_",ids={},phase=0,elapsed=0},H)
end
local function color(phase)
    local pulse=Palette.pulse(phase)
    -- Include the idle gold as the trough for the continuously pulsing text.
    local function mix(k)
        return math.floor((Palette.idle[k]+(Palette.high[k]-Palette.idle[k])*pulse)/5+.5)*5
    end
    return {r=mix("r"),g=mix("g"),b=mix("b"),a=255,opacity=255,color_mode=Palette.color_mode}
end
function H:hide()
    if self.font then
        for _,id in ipairs(self.ids) do
            local ok=pcall(self.font.eraseGlyph,self.font,self.pid,id)
            if not ok and Net.is_player(self.pid) then pcall(self.font.eraseGlyph,self.font,self.pid,id) end
        end
    end
    self.ids={}
    self.text=nil
    self.last=nil
    self.phase,self.elapsed=0,0
end
function H:update(text,dt)
    if not text then self:hide();return end
    if self.retry_in then
        self.retry_in=self.retry_in-math.max(0,tonumber(dt) or 0)
        if self.retry_in>0 then return end
        self.retry_in=nil
    end
    local ok,err=pcall(function()
        if self.text~=text then
            self:hide()
            local font=require("scripts/displayer/font-system")
            local Layout=require("scripts/displayer/text-layout")
            self.font=font
            -- Fit the widest contextual message once per text transition,
            -- using that same scale for every prompt (including Return).
            local scale=1.5
            local widest=0
            for _,message in ipairs({H.ACTIVATE,H.EXIT,H.RETURN,H.TARGET}) do
                widest=math.max(widest,Layout.measure(message,{font=FONT,scale=scale}).width)
            end
            if widest>MAX_WIDTH then scale=scale*MAX_WIDTH/widest end
            local m=Layout.measure(text,{font=FONT,scale=scale})
            local layout=Layout.layout(text,{font=FONT,scale=scale,x=X,y=BOTTOM-m.height})
            local c=color(0)
            for _,g in ipairs(layout.flat_glyphs) do
                if font:getGlyphState(FONT,g.char) and g.char~=" " then
                    local id=self.prefix..g.visible_index
                    self.ids[#self.ids+1]=id
                    local opts={instance_id=id,scale=scale,z=246,r=c.r,g=c.g,b=c.b,a=c.a,opacity=c.opacity,color_mode=c.color_mode}
                    assert(font:drawGlyph(self.pid,FONT,g.char,g.x,g.y,opts)==id,"hint glyph unavailable")
                end
            end
            self.text=text;self.last=c;self.warned=nil
            return
        end
        dt=math.max(0,tonumber(dt) or 0)
        self.phase=(self.phase+dt)%Palette.period
        self.elapsed=self.elapsed+dt
        if self.elapsed<STEP then return end
        self.elapsed=self.elapsed%STEP
        local c=color(self.phase)
        if self.last and c.r==self.last.r and c.g==self.last.g and c.b==self.last.b then return end
        for _,id in ipairs(self.ids) do
            self.font:updateGlyph(self.pid,id,{r=c.r,g=c.g,b=c.b})
        end
        self.last=c
    end)
    if not ok then
        self:hide()
        self.retry_in=2 -- Cold or missing font must never block the camera.
        if not self.warned then
            self.warned=true
            local success,logger=pcall(function()
                return require("scripts/logger/logger").register("nebulous-liberations"):register_subsystem("free_camera")
            end)
            if success then pcall(logger.warn_data,logger,"Survey hint unavailable",{player_id=self.pid,error=tostring(err)}) end
        end
    end
end
return H
