local Hint=require("scripts/net-games/menuAPI/pulse_hint")
local Palette=require("scripts/ezlibs-custom/nebulous-liberations/liberations/free_camera_palette")
local H={}
H.ACTIVATE="Press L To Activate Free-Cam"
H.EXIT="Press B To Exit Free-Cam"
H.RETURN="Press B To Return To Free-Cam"
H.TARGET="Press L To Target Entity"
H.ACTIVE=H.EXIT.."\n"..H.TARGET
-- The mission and its survey overlay have separate lifetimes but share
-- one screen position. A late mission tick must not cover the survey.
local visible={}
local function hide(self)
    if visible[self.pid]==self then visible[self.pid]=nil end
    Hint.hide(self)
end

local function update(self,text,dt)
    local previous=visible[self.pid]
    if text and previous and previous~=self then
        if text==H.ACTIVATE and previous.text~=H.ACTIVATE then return end
        previous:hide()
    end
    Hint.update(self,text,dt)
    if self.text then visible[self.pid]=self end
end

function H.new(pid)
    local hint=Hint.new(pid,{palette=Palette,backdrop_texture="/server/assets/ezlibs-custom/nebulous-liberations/pulse-hint-strip.png",samples={H.ACTIVATE,H.EXIT,H.RETURN,H.TARGET},
        on_error=function(err)
            local logger=require("scripts/logger/logger").register("nebulous-liberations"):register_subsystem("free_camera")
            logger:warn_data("Survey hint unavailable",{player_id=pid,error=tostring(err)})
        end})
    hint.hide=hide
    hint.update=update
    return hint
end
return H
