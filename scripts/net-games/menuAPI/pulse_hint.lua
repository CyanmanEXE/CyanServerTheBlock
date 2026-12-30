-- Pulse a reusable group of prompts at a common measured scale.
local H={}
H.__index=H
local serial=0
function H.new(pid,options)
    serial=serial+1
    return setmetatable({pid=pid,prefix="menu_hint_"..serial.."_",ids={},phase=0,elapsed=0,
        options=options,palette=assert(options.palette)},H)
end
local function color(Palette,phase)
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
    if self.backdrop_id then
        pcall(Net.player_erase_sprite,self.pid,self.backdrop_id)
        pcall(Net.player_dealloc_sprite,self.pid,self.backdrop_id)
        self.backdrop_id=nil
    end
    self.ids={}
    self.text=nil
    self.last=nil
    self.phase,self.elapsed=0,0
end
function H:update(text,dt)
    local opt=self.options
    local FONT,MAX_WIDTH,STEP=opt.font or "THICK",opt.max_width or 106,opt.interval or .2
    local X,BOTTOM=opt.x or 4,opt.bottom or 156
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
            local scale=opt.scale or 1.5
            local widest=0
            for _,message in ipairs(opt.samples or {text}) do
                widest=math.max(widest,Layout.measure(message,{font=FONT,scale=scale}).width)
            end
            if widest>MAX_WIDTH then scale=scale*MAX_WIDTH/widest end
            local m=Layout.measure(text,{font=FONT,scale=scale})
            local layout=Layout.layout(text,{font=FONT,scale=scale,x=X,y=BOTTOM-m.height})
            if opt.backdrop_texture then
                -- Phase strip is a 4x4 native-pixel texture. Text layout uses
                -- virtual coordinates (half native resolution).
                local x=math.max(0,X-3)
                local y=math.max(0,BOTTOM-m.height-2)
                local w=math.min(240-x,X+m.width+3-x)
                local h=math.min(160-y,BOTTOM+2-y)
                local id=self.prefix.."backdrop"
                self.backdrop_id=id
                Net.provide_asset_for_player(self.pid,opt.backdrop_texture)
                Net.player_alloc_sprite(self.pid,id,{texture_path=opt.backdrop_texture})
                Net.player_draw_sprite(self.pid,id,{id=id,x=x*2,y=y*2,
                    z=(opt.z or 246)-1,sx=w/2,sy=h/2,
                    r=255,g=255,b=255,a=255,opacity=255})
            end
            local c=color(self.palette,0)
            for _,g in ipairs(layout.flat_glyphs) do
                if font:getGlyphState(FONT,g.char) and g.char~=" " then
                    local id=self.prefix..g.visible_index
                    self.ids[#self.ids+1]=id
                    local opts={instance_id=id,scale=scale,z=opt.z or 246,r=c.r,g=c.g,b=c.b,a=c.a,opacity=c.opacity,color_mode=c.color_mode}
                    assert(font:drawGlyph(self.pid,FONT,g.char,g.x,g.y,opts)==id,"hint glyph unavailable")
                end
            end
            self.text=text;self.last=c;self.warned=nil
            return
        end
        dt=math.max(0,tonumber(dt) or 0)
        self.phase=(self.phase+dt)%self.palette.period
        self.elapsed=self.elapsed+dt
        if self.elapsed<STEP then return end
        self.elapsed=self.elapsed%STEP
        local c=color(self.palette,self.phase)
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
            if opt.on_error then pcall(opt.on_error,err) end
        end
    end
end
return H
