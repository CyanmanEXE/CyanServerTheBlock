local V = require("scripts/net-game-tourney/npc-versions")
local Settings = require("scripts/net-games/menuAPI/settings")
-- Host-editable tournament settings. Tiled defaults and lobby overrides are separate.
local Constants = require("scripts/net-game-tourney/tournament-constants")
local MatchRules = require("scripts/net-game-tourney/match-rules")
local NPCs = require("scripts/net-game-tourney/tournament-npcs")
local BattleRewards = require("scripts/net-game-tourney/battle-rewards")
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
local grids={option("match","Match background"),option("none","No grid")}
for _,v in ipairs(Constants.grid_choices) do grids[#grids+1]=v end
local banners={option("free-tourney","Free Tourney"),option("den-battle","Den Battle"),
    option("eagle","Eagle"),option("red-sun","Red Sun"),option("custom","Custom title")}
local colors={option("#D64484","Pink"),option("#EF5436","Red"),option("#F3A33C","Orange"),
    option("#E7DC45","Gold"),option("#60DE76","Green"),option("#4DD8DB","Cyan"),
    option("#5299F0","Blue"),option("#AB77EF","Purple"),option("#E5E5E5","Silver"),
    option("#FFFFFF","White"),option(Constants.default_bracket_color,"Deep Purple"),
    option(Constants.bracket_default("red_sun"),"Charcoal")}

function M.normalize_title(value)
    if type(value)~="string" then return nil end
    value=value:gsub("^%s+",""):gsub("%s+$","")
    if #value==0 or #value>Constants.custom_banner.max_title_length or value:find("[^ -~]") then return nil end
    -- Displayer supports ordinary ASCII glyphs; prohibit markup/control delimiters.
    if value:find("[<>%{%}]") then return nil end
    return value
end
function M.normalize_color(value)
    if type(value)~="string" then return nil end
    local digits=value:match("^#?(%x%x%x%x%x%x)$")
    return digits and ("#"..digits:upper()) or nil
end
local npc_hp_choices={option(false,"Native HP")}
for n=M.PVP_HP_MIN,M.PVP_HP_MAX,M.PVP_HP_STEP do npc_hp_choices[#npc_hp_choices+1]=option(n,n.." HP") end
local fields = {
    {key="match_format",label="Match format",choices={
        option("single","Single battle"),option("best_of","Best of"),option("first_to","First to wins"),
    }},
    {key="best_of", label="Best of", choices=series},
    {key="first_to", label="Wins required", choices=first_to},
    {key="pvp_hp", label="Player HP", choices=hp_choices},
    {key="npc_hp", label="Boss HP", choices=npc_hp_choices},
    {key="battle_timeout_seconds", label="Timeout / battle", choices={
        option(60,"1 min"), option(120,"2 min"), option(180,"3 min"),
        option(300,"5 min"), option(600,"10 min"), option(900,"15 min"),
        option(1200,"20 min"), option(1800,"30 min"),
    }},
    {key="force_pvp_hp", label="Force PvP HP", hidden=true, choices={
        option(true,"1000 HP"), option(false,"Current HP"),
    }},
    {key="theme", label="Background", choices=Constants.background_choices, wrap=true},
    {key="grid_key", label="Grid", choices=grids, wrap=true},
    {key="topper_style", label="Topper", choices={option("bn4","BN4"),option("bn45","BN4.5")},wrap=true},
    {key="frame_style", label="Mug frame", choices={option("animated","Animated"),option("simple","Simple")},wrap=true},
    {key="title_banner_key", label="Title banner", choices=banners, wrap=true},
    {key="banner_color", label="Banner color", choices=colors, wrap=true, prompt=true},
    {key="title", label="Title text", prompt=true},
    {key="title_font",label="Title font",choices={option("THICK","Thick"),option("THIN","Thin"),option("SMALL","Small"),option("WIDE","Wide"),option("TINY","Tiny"),option("SHIMMER","Shimmer"),option("BANNER","Banner")},wrap=true},
    {key="title_color",label="Text color",choices=colors,wrap=true,prompt=true},
    {key="bracket_color",label="Bracket color",choices=colors,wrap=true,prompt=true},
    {key="progress_color",label="Progress color",choices=colors,wrap=true,prompt=true},
    {key="overlay_style",label="Reveal animation",choices={option("mask","Enabled"),option("none","Disabled")},wrap=true},

    {key="allowed_npc_ids",label="NPC opponents"},
}

local battle_keys={match_format=true,best_of=true,first_to=true,pvp_hp=true,npc_hp=true,battle_timeout_seconds=true,force_pvp_hp=true,allowed_npc_ids=true}
function M.section_keys(section)
    local keys={}
    for _,field in ipairs(fields) do
        if (section=="battle" and battle_keys[field.key]) or (section=="visual" and not battle_keys[field.key]) then keys[#keys+1]=field.key end
    end
    return keys
end
function M.is_color(key) return key=="banner_color" or key=="title_color" or key=="bracket_color" or key=="progress_color" end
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
    if key=="title" then return M.normalize_title(value)~=nil,"Enter 1–30 printable characters." end
    if M.is_color(key) then
        return M.normalize_color(value)~=nil,"Enter a six-digit RGB hex color."
    end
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
    -- Server-owned; never read a lobby/host override for prize values.
    config.battle_rewards=BattleRewards.normalize(queue.battle_rewards)
    config.series_best_of=MatchRules.odd_best_of(config.best_of)
    config.match_format=config.match_format or (config.series_best_of==1 and "single" or "best_of")
    config.first_to=config.first_to or 3
    if config.match_format=="single" then config.best_of=1
    elseif config.match_format=="first_to" then config.best_of=config.first_to*2-1
    else config.best_of=config.series_best_of end
    local pool=NPCs.get_allowed_pool(config.allowed_npc_ids)
    if not pool then pool={} end
    config.allowed_npc_ids={}
    config.npc_versions={}
    for i,npc in ipairs(pool) do
        config.allowed_npc_ids[i]=npc.id
        config.npc_versions[i]=V.encode(npc.id,npc.versions)
    end
    if not M.validate("npc_hp",config.npc_hp) or config.npc_hp==nil then config.npc_hp=false end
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
    config.title_banner_key=Constants.is_banner(banner) and banner or
        (M.normalize_title(config.title) and "custom" or Constants.title_banner_default)
    if config.grid_key~="match" and config.grid_key~="none" and not Constants.grid_paths[config.grid_key] then config.grid_key="match" end
    for key,default in pairs({topper_style="bn4",frame_style="animated"}) do
        if not M.validate(key,config[key]) or config[key]==nil then config[key]=default end
    end
    config.title=M.normalize_title(config.title) or Constants.custom_banner.default_title
    config.banner_color=M.normalize_color(config.banner_color) or Constants.custom_banner.default_color
    config.title_color=M.normalize_color(config.title_color) or "#FFFFFF"
    config.bracket_color=M.normalize_color(config.bracket_color) or Constants.bracket_default(queue.bracket_style)
    config.progress_color=M.normalize_color(config.progress_color) or Constants.default_progress_color
    -- Legacy blue_moon/plain board properties both mean enabled;
    -- the canonical reveal has no independent color or style.
    config.overlay_style=config.overlay_style=="none" and "none" or "mask"
    if not config.title_font or not M.validate("title_font",config.title_font) then config.title_font="THICK" end
    return config
end

function M.label(key,value)
    local field=M.field(key)
    if key=="title" then
        local v=tostring(value or "")
        return #v>16 and v:sub(1,13).."..." or v
    end
    if key=="allowed_npc_ids" then return tostring(#value).."/"..#NPCs.NPC_LIST end
    -- Store the actual normalized RGB, but show readable preset names
    -- and a tinted "Custom" label for other valid values.
    if M.is_color(key) then value=M.normalize_color(value) end
    if field then
        for _,choice in ipairs(field.choices or {}) do
            if choice.value==value then return choice.label end
        end
    end
    if M.is_color(key) then return "Custom" end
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
    local wrap=key=="match_format" or field.wrap==true
    return Settings.step_choice(choices,current,delta,wrap)
end

function M.rows(config,editable,section)
    local rows={title=section=="visual" and "Board Visuals" or (editable and "Battle Settings" or "Tournament rules"),fit_all_rows=false,visible_rows=6,
        scroll_navigation=editable and "selectable" or "browse",scrollbar_rows="all",scrollbar_position="viewport",scrollbar_thumb="fixed"}
    if editable then
        rows.input_policy="settings"
        -- Reserve both conditional labels and the longest possible values
        -- so changing mode, colors or banners won't shift the arrow columns.
        rows.width_samples={"Match format","Wins required","Timeout / battle","NPC opponents","Reset defaults","8 battles; tie +1"}
        rows.right_width_samples={"First to wins","Single battle","Current HP","WWWWWWWWWWWWWWWW","Custom",#NPCs.NPC_LIST.."/"..#NPCs.NPC_LIST}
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
        if (not section or (section=="battle" and battle_keys[key]) or (section=="visual" and not battle_keys[key])) and not field.hidden and (key~="best_of" or config.match_format=="best_of")
            and (key~="first_to" or config.match_format=="first_to")
            and ((key~="title" and key~="title_font" and key~="title_color" and key~="banner_color") or config.title_banner_key=="custom") then
            local label=M.label(key,field_value(config,key))
            local row={id=key,text=field.label,selectable=editable}
            if editable and field.choices then
                local choices={}
                for _,choice in ipairs(field.choices) do choices[#choices+1]=choice.label end
                row.value=label
                row.adjust={kind="choice",choices=choices}
            else row.right=label end
            if M.is_color(key) then
                local hex=M.normalize_color(config[key])
                if hex then row.right_tint={r=tonumber(hex:sub(2,3),16),g=tonumber(hex:sub(4,5),16),b=tonumber(hex:sub(6,7),16),color_mode=2} end
            end
            rows[#rows+1]=row
        end
    end
    if section~="visual" then
    local rewards=BattleRewards.normalize(config.battle_rewards)
    rows[#rows+1]={id="battle_rewards",text="Battle rewards",right=rewards and "On" or "Off",selectable=false}
    if rewards then
        if rewards.money>0 then rows[#rows+1]={id="battle_reward_money",text="Money / match",right=tostring(rewards.money),selectable=false} end
        if rewards.bugfrags>0 then rows[#rows+1]={id="battle_reward_bugfrags",text="BugFrags / match",right=tostring(rewards.bugfrags),selectable=false} end
    end
    if config.match_format=="best_of" and config.best_of>1 then
        rows[#rows+1]={id="series_info",text=(config.best_of-1).." battles; tie +1",selectable=false}
    end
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

local ink={r=31,g=43,b=67,color_mode=2}
local green={r=0,g=83,b=43,color_mode=2}
local red={r=132,g=31,b=43,color_mode=2}
local blue={r=12,g=49,b=158,color_mode=2}
function M.npc_rows(config,player_count,edit)
    edit=edit or {}
    local selected=V.selection(config.npc_versions or config.allowed_npc_ids)
    local rows={title="NPCs "..#config.allowed_npc_ids.." (need "..M.npcs_needed(config,player_count).." more)",
        fit_all_rows=false,visible_rows=6}
    rows[#rows+1]={id="ranks",text="By rank >"}
    rows[#rows+1]={id="npc_all",text="All versions"}
    rows[#rows+1]={id="npc_none",text="Allow none"}
    rows[#rows+1]={id="npc_default",text="Board default"}
    for _,npc in ipairs(NPCs.NPC_LIST) do
        local active=edit.id==npc.id
        local mask=selected[npc.id] or ""
        local available=V.available(npc.id)
        local row={id="npc:"..npc.id,text=npc.name,navi=npc.id,text_x=25,
            right_parts={},right_scale=1.25,adjust=active,tint=ink,highlight_tint=blue}
        local text={}
        for i=1,#available do
            local rank=tonumber(available:sub(i,i))
            local enabled=V.has(mask,rank)
            local label=V.labels[rank]
            if active and i==edit.index then
                row.rank=rank
                row.on=not enabled
                label=">"..label.."<"
            end
            if i>1 then label=" "..label end
            text[i]=label
            row.right_parts[i]={text=label,tint=row.rank==rank and blue or (enabled and green or red)}
        end
        row.right=table.concat(text)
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
        if active then
            rows[#rows+1]={id="rank_done",text="Done",text_x=25,
                right=V.labels[row.rank]..(row.on and " Off" or " On"),right_tint=row.on and red or green}
        end
    end
    rows[#rows+1]={id="cancel",text="Back"}
    for _,row in ipairs(rows) do
        row.tint=ink
        row.highlight_tint=blue
        if edit.id and row.navi~=edit.id and row.id~="rank_done" then row.selectable=false end
    end
    return rows
end

function M.version_rows(config)
    local selected=V.selection(config.npc_versions)
    local rows={title="All Navis by rank",visible_rows=8,fit_all_rows=false}
    for _,r in ipairs(V.order) do
        local total,count=0,0
        for _,npc in ipairs(NPCs.NPC_LIST) do
            if V.has(V.available(npc.id),r) then
                total=total+1
                if V.has(selected[npc.id] or "",r) then count=count+1 end
            end
        end
        if total>0 then
            rows[#rows+1]={id="enable"..r,text="Enable "..V.labels[r],right=count.."/"..total,rank=r,on=true}
            rows[#rows+1]={id="disable"..r,text="Disable "..V.labels[r],rank=r,on=false}
        end
    end
    rows[#rows+1]={id="cancel",text="Back"}
    return rows
end

return M
