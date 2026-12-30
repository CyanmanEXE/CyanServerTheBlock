-- Dedicated Liberation overworld template; battle package remains external.
local root="/server/assets/ezlibs-custom/nebulous-liberations/bots/npcs/shadowman"
return function(registry)
    local profile={
        positioning="Adjacent", allowed_attack_directions={"UP_LEFT","UP_RIGHT"}, special=true, aim_target=true, go_back=true, detection=6, targeting="Nearest",
        movement={mode="approach",tiles=2},
        telegraph={shape_type="single"},telegraph_seconds=0.35,
        stages={{shape_type="single",duration=0.16}},
        recovery_state="ATTACK_RECOVER",recovery_seconds=0.10,effect_hold_seconds=0.24,attack_damage=35,
    }
    registry.register("ShadowMan",{
        battle_name="ShadowManPoN",default_ow_bot_encounter_name="AutoScale_ShadowMan",
        profile_key="ShadowMan",health=600,max_health=600,
        texture_path=root..".png",animation_path=root..".animation",
        preload_assets={root..".png",root..".animation"},
        ai_type="patterned_attack",movement_style="warp",attack_profile=profile,
        windup_state="WINDUP",hold_state="ATTACK_HOLD",windup_seconds=0.24,
        attack_damage=35,is_special_encounter=true,shape={{1}},shape_offset_y=0,
    })
end
