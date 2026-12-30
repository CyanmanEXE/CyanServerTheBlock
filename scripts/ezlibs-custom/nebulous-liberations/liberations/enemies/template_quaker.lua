-- Change body once for all ranks, or add body="npcs/..." to a single row.
-- Paths are relative to bots/ without extensions. An explicit texture or
-- animation filename overrides that half of the pair. Set windup_state="ATTACK"
-- and hold_state="HOLD" when the sheet includes those four directional poses.
-- Each rank can override these fields. Empty strings disable the pose.
local art = {body="npcs/prog", windup_state="", hold_state="", windup_seconds=0.25}
-- Tiled rank, mod tier, native HP, overworld damage and warning seconds.
local ranks = {
    [1]={tier="V1", hp=80, damage=16, warning=0.55},
    [2]={tier="V2", hp=110, damage=20, warning=0.5},
    [3]={tier="V3", hp=200, damage=26, warning=0.45},
    [4]={tier="SP", hp=230, damage=32, warning=0.4},
    [8]={tier="NM", hp=450, damage=40, warning=0.3},
}

return require("scripts/ezlibs-custom/nebulous-liberations/liberations/enemies/ranked_template")("Quaker", art, ranks, function(r)
    return {
        movement={mode="approach",tiles=2},
        telegraph={shape_type="line",range=3},telegraph_seconds=r.warning,effect_hold_seconds=0.68,
        stages={{motion="travel",range=3,effect="shockwave",state="SHOCKWAVE",duration=0.14}},
        attack_damage=r.damage,
    }
end)
