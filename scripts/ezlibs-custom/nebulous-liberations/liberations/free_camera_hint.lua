local Hint=require("scripts/net-games/menuAPI/pulse_hint")
local Palette=require("scripts/ezlibs-custom/nebulous-liberations/liberations/free_camera_palette")
local H={}
H.ACTIVATE="Press L To Activate Free-Cam"
H.EXIT="Press B To Exit Free-Cam"
H.RETURN="Press B To Return To Free-Cam"
H.TARGET="Press L To Target Entity"
H.ACTIVE=H.EXIT.."\n"..H.TARGET
function H.new(pid)
    return Hint.new(pid,{palette=Palette,backdrop_texture="/server/assets/ezlibs-custom/nebulous-liberations/pulse-hint-strip.png",samples={H.ACTIVATE,H.EXIT,H.RETURN,H.TARGET},
        on_error=function(err)
            local logger=require("scripts/logger/logger").register("nebulous-liberations"):register_subsystem("free_camera")
            logger:warn_data("Survey hint unavailable",{player_id=pid,error=tostring(err)})
        end})
end
return H
