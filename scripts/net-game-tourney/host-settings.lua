-- Host-editable tournament settings. Tiled defaults and lobby overrides are separate.
local Constants = require("scripts/net-game-tourney/tournament-constants")
local MatchRules = require("scripts/net-game-tourney/match-rules")
local NPCs = require("scripts/net-game-tourney/tournament-npcs")
local M = {PVP_HP_MIN=100,PVP_HP_MAX=3000,PVP_HP_STEP=100,PVP_HP_DEFAULT=1000}

local function option(value, label)
    return {value=value, label=label}
end

local series = {}
for n=1,9,2 do series[#series+1]=option(n,tostring(n)) end

local hp_choices={option(false,"Current HP")}
for n=M.PVP_HP_MIN,M.PVP_HP_MAX,M.PVP_HP_STEP do hp_choices[#hp_choices+1]=option(n,n.." HP") end
local first_to={}
for n=2,5 do first_to[#first_to+1]=option(n,n.." wins") end
local fields = {
    {key="match_format",label="Match format",choices={
        option("single","Single battle"),option("best_of","Best of"),option("first_to","First to wins"),
    }},
    {key="best_of", label="Best of", choices=series},
    {key="first_to", label="Wins required", choices=first_to},
    {key="pvp_hp", label="Battle HP", choices=hp_choices},
    {key="battle_timeout_seconds", label="Timeout / battle", choices={
        option(60,"1 min"), option(120,"2 min"), option(180,"3 min"),
        option(300,"5 min"), option(600,"10 min"), option(900,"15 min"),
        option(1200,"20 min"), option(1800,"30 min"),
    }},
    {key="force_pvp_hp", label="Force PvP HP", hidden=true, choices={
        option(true,"1000 HP"), option(false,"Current HP"),
    }},
    {key="theme", label="Bracket color", choices={
        option("red_orange_bn4","Red orange"), option("blue_bn4","Blue"),
        option("green_bn4","Green"), option("pink_yellow_bn4","Pink yellow"),
        option("pink_bn4","Pink"), option("lemon_lime_bn4","Lemon lime"),
        option("green_blue_white_bn4","Green blue"),
    }},
    {key="title_banner_key", label="Title banner", choices={
        option("free-tourney","Free Tourney"), option("den-battle","Den Battle"),
        option("eagle","Eagle"), option("red-sun","Red Sun"),
    }},
    {key="allowed_npc_ids",label="NPC opponents"},
}

function M.field(key)
    for _,field in ipairs(fields) do
        if field.key==key then return field end
    end
end

-- nil removes an override; only the explicit supported choices are accepted.
function M.validate(key,value)
    local field=M.field(key)
    if not field then return false,"Unknown or server-controlled setting." end
    if value==nil then return true end
    if key=="allowed_npc_ids" then
        local pool,err=NPCs.get_allowed_pool(value); return pool~=nil,err
    end
    for _,choice in ipairs(field.choices or {}) do
        if choice.value==value then return true end
    end
    return false,"Unsupported tournament setting value."
end

function M.resolve(queue, overrides)
    overrides=queue.board_type=="hosted" and overrides or {}
    local config={}
    for _,field in ipairs(fields) do
        local key=field.key
        local value=overrides[key]
        if value==nil or (key~="allowed_npc_ids" and not M.validate(key,value)) then value=queue[key] end
        config[key]=value
    end
    config.series_best_of=MatchRules.odd_best_of(config.best_of)
    config.match_format=config.match_format or (config.series_best_of==1 and "single" or "best_of")
    config.first_to=config.first_to or 3
    if config.match_format=="single" then config.best_of=1
    elseif config.match_format=="first_to" then config.best_of=config.first_to*2-1
    else config.best_of=config.series_best_of end
    local pool=NPCs.get_allowed_pool(config.allowed_npc_ids)
    if not pool then pool={} end
    config.allowed_npc_ids={}
    for _,npc in ipairs(pool) do config.allowed_npc_ids[#config.allowed_npc_ids+1]=npc.id end
    config.battle_timeout_seconds=config.battle_timeout_seconds or 600
    if config.force_pvp_hp==nil then
        config.force_pvp_hp=tostring(queue.pvp_mode or "auto"):lower()~="wcity"
    end
    if type(config.pvp_hp)~="number" or not M.validate("pvp_hp",config.pvp_hp) then
        config.pvp_hp=M.PVP_HP_DEFAULT
    end
    config.theme=Constants.bracket_background_path[config.theme] and config.theme or "red_orange_bn4"
    local banner=tostring(config.title_banner_key or ""):lower()
    banner=banner:gsub("^%s+",""):gsub("%s+$",""):gsub("[_%s]+","-")
    config.title_banner_key=Constants.title_banner_paths[banner] and banner or Constants.title_banner_default
    return config
end

function M.label(key,value)
    local field=M.field(key)
    if key=="allowed_npc_ids" then return tostring(#value).."/"..#NPCs.NPC_LIST end
    if field then
        for _,choice in ipairs(field.choices or {}) do
            if choice.value==value then return choice.label end
        end
    end
    if key=="battle_timeout_seconds" then return tostring(value).."s" end
    if key=="title_banner_key" and value==nil then return "Free Tourney" end
    return tostring(value)
end

-- Actual values, rather than label strings or row indices, are sent to
-- the manager. Current HP is a boolean false sentinel, never nil/default.
local function field_value(config,key)
    if key=="pvp_hp" and not config.force_pvp_hp then return false end
    if key=="best_of" then return config.series_best_of or config.best_of end
    return config[key]
end

-- Wrap categorical choices, clamp ordered choices. For an authored numeric
-- value between supported presets, step to the nearest preset in that direction.
function M.step(config,key,delta)
    local field=M.field(key)
    if not field or field.hidden or not field.choices or (delta~=1 and delta~=-1) then return false end
    if (key=="best_of" and config.match_format~="best_of")
        or (key=="first_to" and config.match_format~="first_to") then return false end
    local choices=field.choices
    local current=field_value(config,key)
    local wrap=key=="match_format" or key=="theme" or key=="title_banner_key"
    for i,choice in ipairs(choices) do
        if choice.value==current then
            local next_i=wrap and ((i-1+delta)%#choices+1) or math.max(1,math.min(#choices,i+delta))
            return next_i~=i,choices[next_i].value
        end
    end
    if type(current)=="number" then
        if delta>0 then
            for _,choice in ipairs(choices) do
                if type(choice.value)=="number" and choice.value>current then return true,choice.value end
            end
            return true,choices[#choices].value
        else
            for i=#choices,1,-1 do
                if type(choices[i].value)=="number" and choices[i].value<current then return true,choices[i].value end
            end
            return true,choices[1].value
        end
    end
    return true,choices[delta>0 and 1 or #choices].value
end

function M.rows(config,editable)
    local rows={title=editable and "Tournament settings" or "Tournament rules",fit_all_rows=false,visible_rows=6,
        scroll_navigation=editable and "selectable" or "browse",scrollbar_rows="all",scrollbar_position="viewport",scrollbar_thumb="fixed"}
    if editable then
        rows.input_policy="settings"
        rows[#rows+1]={id="field_help",text="A: Field default",selectable=false}
        -- Reserve both conditional labels and the longest possible values
        -- so changing mode, colors or banners won't shift the arrow columns.
        rows.width_samples={"Match format","Wins required","Timeout / battle","NPC opponents","Reset defaults","A: Field default","8 battles; tie +1"}
        rows.right_width_samples={"First to wins","Single battle","Current HP",#NPCs.NPC_LIST.."/"..#NPCs.NPC_LIST}
        for _,field in ipairs(fields) do
            if not field.hidden then
                for _,choice in ipairs(field.choices or {}) do
                    rows.right_width_samples[#rows.right_width_samples+1]=choice.label
                end
            end
        end
    end
    for _,field in ipairs(fields) do
        local key=field.key
        if not field.hidden and (key~="best_of" or config.match_format=="best_of")
            and (key~="first_to" or config.match_format=="first_to") then
            local label=M.label(key,field_value(config,key))
            local row={id=key,text=field.label,selectable=editable}
            if editable and field.choices then
                local choices={}
                for _,choice in ipairs(field.choices) do choices[#choices+1]=choice.label end
                row.value=label
                row.adjust={kind="choice",choices=choices}
            else row.right=label end
            rows[#rows+1]=row
        end
    end
    if config.match_format=="best_of" and config.best_of>1 then
        rows[#rows+1]={id="series_info",text=(config.best_of-1).." battles; tie +1",selectable=false}
    end
    if editable then
        rows[#rows+1]={id="reset",text="Reset defaults"}
    end
    rows[#rows+1]={id="cancel",text="Back"}
    return rows
end

-- Live checkbox-style list. Host may temporarily select fewer NPCs than needed;
-- launch validation is authoritative and never adds an unapproved NPC.
function M.npcs_needed(config,player_count)
    return math.max(0,8-player_count-#config.allowed_npc_ids)
end

function M.npc_rows(config,player_count)
    local selected={}
    for _,id in ipairs(config.allowed_npc_ids) do selected[id]=true end
    local rows={title="NPCs "..#config.allowed_npc_ids.." (need "..M.npcs_needed(config,player_count).." more)",
        fit_all_rows=false,visible_rows=6}
    rows[#rows+1]={id="npc_all",text="Allow all"}
    rows[#rows+1]={id="npc_none",text="Allow none"}
    rows[#rows+1]={id="npc_default",text="Board default"}
    for _,npc in ipairs(NPCs.NPC_LIST) do
        local row={id="npc:"..npc.id,text=npc.name,right=selected[npc.id] and "On" or "Off",
            text_x=25}
        if type(npc.mugshot)=="string" and npc.mugshot~="" then
            -- Match EZParty's quarter-size portrait and baseline. Tournament
            -- mugs use the bracket's shared UI frame rather than avatar IDLE.
            row.icon_texture=npc.mugshot
            row.icon_anim=Constants.default_mug_anim
            row.icon_state="UI"
            row.icon_scale=0.5
            row.icon_width=40
            row.icon_height=40
            row.icon_y_offset=-2
        end
        rows[#rows+1]=row
    end
    rows[#rows+1]={id="cancel",text="Back"}
    return rows
end

return M
