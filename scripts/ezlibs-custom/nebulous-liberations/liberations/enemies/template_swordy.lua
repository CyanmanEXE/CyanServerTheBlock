-- Change body once for all ranks, or add body="npcs/..." to a single row.
-- Paths are relative to bots/ without extensions. An explicit texture or
-- animation filename overrides that half of the pair. Set windup_state="ATTACK"
-- and hold_state="HOLD" when the sheet includes those four directional poses.
-- Each rank can override these fields. Empty strings disable the pose.
local art = {body="npcs/SwordyOW", windup_state="IDLE", hold_state="HOLD", windup_seconds=0.0}
-- Tiled rank, mod tier, native HP, overworld damage and warning seconds.
local ranks = {
    [1]={tier="V1", hp=90, damage=22, warning=0.45},
    [2]={tier="V2", hp=140, damage=26, warning=0.42},
    [3]={tier="V3", hp=220, damage=30, warning=0.39},
    [4]={tier="SP", hp=320, damage=36, warning=0.36},
    [8]={tier="NM", hp=500, damage=44, warning=0.32},
}

return require("scripts/ezlibs-custom/nebulous-liberations/liberations/enemies/ranked_template")("Swordy", art, ranks, function(r)
    return {
        movement={mode="approach",tiles=2},
        telegraph={shape_type="arc"},telegraph_seconds=r.warning,effect_hold_seconds=0.33,
        stages={{shape_type="arc",effect="sword_arc",state="SWORD_ARC",duration=0.33}},
        attack_damage=r.damage,
    }
end)
