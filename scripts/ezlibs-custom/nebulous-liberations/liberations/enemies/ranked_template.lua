-- One species registration. Each authored rank owns an independent profile.
local root="/server/assets/ezlibs-custom/nebulous-liberations/bots/"
return function(name,art,rows,make_attack)
    local variants={}
    for index,row in pairs(rows) do
        local stem=row.body or art.body
        local profile=make_attack(row)
        local windup=row.windup_state or art.windup_state
        local hold=row.hold_state or art.hold_state
        profile.name=name.." "..row.tier
        variants[index]={
            windup_state=windup~="" and windup or nil,
            hold_state=hold~="" and hold or nil,
            windup_seconds=row.windup_seconds or art.windup_seconds,
            hold_seconds=row.hold_seconds or art.hold_seconds,
            battle_name=name,default_ow_bot_encounter_name=name,
            profile_key=profile.name,tier=row.tier,
            health=row.hp,max_health=row.hp,attack_damage=profile.attack_damage,
            texture_path=root..(row.texture or (not row.body and art.texture) or stem..".png"),
            animation_path=root..(row.animation or (not row.body and art.animation) or stem..".animation"),
            movement_style="warp",ai_type="patterned_attack",attack_profile=profile,
            is_special_encounter=true,shape={{1}},shape_offset_y=0,
        }
    end
    return function(registry)
        local base={}
        for k,v in pairs(variants[1]) do base[k]=v end
        base.ranks=variants
        registry.register(name,base)
    end
end
