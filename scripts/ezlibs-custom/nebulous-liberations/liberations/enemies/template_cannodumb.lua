-- Change body once for all ranks, or add body="npcs/..." to a single row.
-- Paths are relative to bots/ without extensions. An explicit texture or
-- animation filename overrides that half of the pair. Set windup_state="ATTACK"
-- and hold_state="HOLD" when the sheet includes those four directional poses.
-- Each rank can override these fields. Empty strings disable the pose.
local art = {body="npcs/Canodumb_Overworld", windup_state="SHOOT", hold_state="SHOOT", windup_seconds=0.0}
-- Tiled rank, mod tier, native HP, overworld damage and warning seconds.
local ranks = {
    [1]={tier="V1", hp=50, damage=24, warning=0.80},
    [2]={tier="V2", hp=80, damage=30, warning=0.70},
    [3]={tier="V3", hp=140, damage=36, warning=0.60},
    [4]={tier="SP", hp=190, damage=44, warning=0.50},
}

return require("scripts/ezlibs-custom/nebulous-liberations/liberations/enemies/ranked_template")("Cannodumb", art, ranks, function(r)
    return {
        movement={mode="stationary",tiles=0},
        telegraph={shape_type="line",range=4},telegraph_seconds=r.warning,effect_hold_seconds=0.55,
        stages={{motion="travel",range=4,effect="cannon_burst",state="CANNON_BURST",duration=0.12}},
        attack_damage=r.damage,
    }
end)
