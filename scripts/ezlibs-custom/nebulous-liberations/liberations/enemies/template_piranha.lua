-- Change body once for all ranks, or add body="npcs/..." to a single row.
-- Paths are relative to bots/ without extensions. An explicit texture or
-- animation filename overrides that half of the pair. Set windup_state="ATTACK"
-- and hold_state="HOLD" when the sheet includes those four directional poses.
-- Each rank can override these fields. Empty strings disable the pose.
local art = {body="npcs/Piranha_OW", windup_state="IDLE", hold_state="HOLD", windup_seconds=0.25}
-- Tiled rank, mod tier, native HP, overworld damage and warning seconds.
local ranks = {
    [1]={tier="V1", hp=70, damage=14, warning=0.5},
    [2]={tier="V2", hp=120, damage=18, warning=0.46},
    [3]={tier="V3", hp=150, damage=22, warning=0.42},
    [4]={tier="SP", hp=180, damage=28, warning=0.38},
    [6]={tier="Rare1", hp=140, damage=22, warning=0.42},
    [7]={tier="Rare2", hp=210, damage=32, warning=0.38},
    [8]={tier="NM", hp=300, damage=38, warning=0.32},
}

return require("scripts/ezlibs-custom/nebulous-liberations/liberations/enemies/ranked_template")("Piranha", art, ranks, function(r)
    return {
        movement={mode="reposition",tiles=1},
        telegraph={shape_type="line",range=4},telegraph_seconds=r.warning,effect_hold_seconds=0.18,
        stages={{motion="travel",range=4,effect="arrow",state="ARROW",duration=0.12,
                 impact_effect="arrow_impact",impact_seconds=0.28}},
        attack_damage=r.damage,
    }
end)
