-- Dedicated Liberation overworld template; battle package remains external.
local root="/server/assets/ezlibs-custom/nebulous-liberations/bots/npcs/colonel"
return function(registry)
    local profile={
        
        movement={mode="approach",tiles=2},
        telegraph={shape_type="arc"},telegraph_seconds=0.45,
        stages={{shape_type="arc",effect="sword_arc",state="SWORD_ARC",duration=0.20}},
        effect_hold_seconds=0.20,attack_damage=40,
    }
    registry.register("Colonel",{
        battle_name="Colonel",default_ow_bot_encounter_name="AutoScale_Colonel",
        profile_key="Colonel",health=600,max_health=600,
        texture_path=root..".png",animation_path=root..".animation",
        preload_assets={root..".png",root..".animation"},
        ai_type="patterned_attack",movement_style="warp",attack_profile=profile,
        windup_state="WINDUP",hold_state="ATTACK_HOLD",windup_seconds=0.3,
        attack_damage=40,is_special_encounter=true,shape={{1}},shape_offset_y=0,
    })
end
