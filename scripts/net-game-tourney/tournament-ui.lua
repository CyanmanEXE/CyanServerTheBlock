-- tournament-ui.lua
local TournamentUI = {}

local constants = require("scripts/net-game-tourney/tournament-constants")
local ui_positions = require("scripts/net-game-tourney/ui-pos")
local games = require("scripts/net-games/main")
local Displayer = require("scripts/displayer/displayer")
local boom = require("scripts/boom/main")
local AssetLog = require("scripts/logger/logger").register_subsystem(
    "net-game-tourney", "ASSETS", {console=false, maxBufferSize=1})

local async = function(fn)
    local co = coroutine.create(fn)
    return Async.promisify(co)
end

local await = function(value)
    return Async.await(value)
end

local tracked_visual_ids = {}
local tracked_text_ids = {}
local tracked_slice_ids = {}
local mugshot_layers = {}
local animation_metrics = {}
local target_animation_states = {}
local player_prewarm_tokens = {}
local finished,visible,join_paths={},{},{}
function TournamentUI.prewarm_finished(pid) return finished[pid] end
local player_visual_epoch = {}
local tournament_area_music = {}

local function current_visual_epoch(player_id)
    return tonumber(player_visual_epoch[player_id] or 0) or 0
end

function TournamentUI.invalidate_player_visual_jobs(player_id)
    player_visual_epoch[player_id] = current_visual_epoch(player_id) + 1
end

function TournamentUI.visual_job_is_valid(player_id, expected_epoch)
    if not player_id or not Net.is_player(player_id) then
        return false
    end

    if expected_epoch ~= nil and current_visual_epoch(player_id) ~= expected_epoch then
        return false
    end

    return true
end

function TournamentUI.get_visual_epoch(player_id)
    return current_visual_epoch(player_id)
end

local function safe_has_asset(path)
    if not path or path == "" then return false end
    if not Net.has_asset then return true end

    local ok, exists = pcall(Net.has_asset, path)
    return ok and exists == true
end

local function safe_provide(player_id, path)
    if not player_id or not path or path == "" then return false end
    if not Net.provide_asset_for_player then return false end
    if not safe_has_asset(path) then return false end
    local ok, result = pcall(Net.provide_asset_for_player, player_id, path)
    return ok and result ~= false
end

-- Use the authored path first. Older board assets use .anim, while some
-- newer assets use .animation. Only select a sibling actually registered
-- by this server; never guess that a missing file exists.
local function resolve_target_animation(path)
    if not path or path == "" then return nil end
    if safe_has_asset(path) then return path end
    local alternate
    if path:match("%.anim$") then
        alternate = path:gsub("%.anim$", ".animation")
    elseif path:match("%.animation$") then
        alternate = path:gsub("%.animation$", ".anim")
    end
    if alternate and type(Net.has_asset) == "function" and safe_has_asset(alternate) then return alternate end
    return nil
end

-- Boom preserves the case of state names; resolve the actual authored
-- key instead of blindly converting TITLE/L1_MOVE/etc to lowercase.
local function resolve_target_state(animation, wanted)
    if not animation or not wanted then return nil end
    local states = target_animation_states[animation]
    if not states then
        local ok, data = pcall(boom.load, animation:gsub("^/server/", ""))
        if not ok or not data or type(data.states) ~= "table" then return nil end
        states = data.states
        target_animation_states[animation] = states
    end
    if states[wanted] then return wanted end
    for name in pairs(states) do
        if name:lower() == wanted:lower() then return name end
    end
    return nil
end

-- Provision both parts independently, even if one is missing. A join
-- manifest deduplicates shared animations, and failures remain retryable.
local function provide_target_pair(player_id, texture, configured_anim, phase, seen)
    local animation = resolve_target_animation(configured_anim)
    local function provide(path)
        if path and seen and seen[path] then return true end
        if path and safe_provide(player_id, path) then
            if seen then seen[path] = true end
            return true
        end
        return false
    end
    local texture_ok = provide(texture)
    local animation_ok = provide(animation)
    if not texture_ok or not animation_ok then
        AssetLog:error_data("Tournament banner/progress asset unavailable", {
            player_id=player_id, phase=phase, texture=texture,
            animation=animation or configured_anim,
            texture_provided=texture_ok, animation_provided=animation_ok,
        })
        return nil
    end
    return animation
end

local function visual_id(tournament_id, base_id)
    return "TOURNEY_" .. tostring(tournament_id or "none") .. "_" .. tostring(base_id)
end

function TournamentUI.visual_id(tournament_id, base_id)
    return visual_id(tournament_id, base_id)
end

local function remember_visual_id(player_id, id)
    tracked_visual_ids[player_id] = tracked_visual_ids[player_id] or {}
    tracked_visual_ids[player_id][id] = true
end

local function remember_text_id(player_id, id)
    tracked_text_ids[player_id] = tracked_text_ids[player_id] or {}
    tracked_text_ids[player_id][id] = true
end

local function draw_ui(player_id, id, texture, animation, state, x, y, z, sx, sy)
    if not player_id or not Net.is_player(player_id) then return false end
    if not texture or texture == "" or not safe_has_asset(texture) then return false end
    if animation and animation ~= "" and not safe_has_asset(animation) then return false end

    -- Ensure state is lowercase for animation compatibility
    local final_state = resolve_target_state(animation,state) or (state and state:lower() or "")

    local ok = pcall(
        games.add_ui_element,
        id,
        player_id,
        texture,
        animation or "",
        final_state,
        x or 0,
        y or 0,
        z or 0,
        sx,
        sy
    )

    if ok then
        remember_visual_id(player_id, id)
        return true, animation or ""
    end

    if animation and animation ~= "" then
        ok = pcall(
            games.add_ui_element,
            id,
            player_id,
            texture,
            "",
            "",
            x or 0,
            y or 0,
            z or 0,
            sx,
            sy
        )

        if ok then
            remember_visual_id(player_id, id)
            return true, ""
        end
    end

    return false
end

-- For these animated sheets, do not silently substitute the full PNG
-- when the configured animation/state cannot be used.
local function draw_target_ui(player_id, id, texture, configured_anim, wanted, x, y, z, sx, sy, warm)
    if not player_id or not Net.is_player(player_id) then return false end
    local pass=visible[player_id]
    if pass and not warm then pass.attempts=pass.attempts+1 end
    local animation = provide_target_pair(player_id, texture, configured_anim,
        warm and "offscreen-prewarm" or "visible-draw", warm and join_paths[player_id] or (pass and pass.paths))
    if not animation then return false end
    local state = resolve_target_state(animation, wanted)
    if not state then
        AssetLog:error_data("Tournament banner/progress animation state unavailable", {
            player_id=player_id, id=id, path=animation, state=wanted,
        })
        return false
    end
    local ok, result = pcall(games.add_ui_element, id, player_id, texture,
        animation, state, x or 0, y or 0, z or 0, sx, sy,
        nil,nil,nil,nil,warm and "warm" or "visible")
    if not ok or result == false then
        AssetLog:error_data("Tournament banner/progress sprite draw failed", {
            player_id=player_id, id=id, texture=texture, animation=animation,
            state=state, error=tostring(result),
        })
        return false
    end
    if not warm then
        remember_visual_id(player_id,id)
        if pass then pass.ok=pass.ok+1 end
    end
    return true, animation, state
end

local function remove_ui(player_id, id)
    if not player_id or not Net.is_player(player_id) or not id then return end
    pcall(games.remove_ui_element, id, player_id)

    if tracked_visual_ids[player_id] then
        tracked_visual_ids[player_id][id] = nil
    end
    if mugshot_layers[player_id] then
        mugshot_layers[player_id][id] = nil
    end
end

local function remove_text(player_id, id)
    if not player_id or not Net.is_player(player_id) or not id then return end

    if Displayer and Displayer.Text and Displayer.Text.removeStatic then
        pcall(Displayer.Text.removeStatic, player_id, id)
    end

    if tracked_text_ids[player_id] then
        tracked_text_ids[player_id][id] = nil
    end
end

local function resolve_mug_texture(texture)
    if texture and texture ~= "" and safe_has_asset(texture) then
        return texture
    end

    if safe_has_asset(constants.fallback_mug_texture) then
        return constants.fallback_mug_texture
    end

    if safe_has_asset(constants.last_resort_mug_texture) then
        return constants.last_resort_mug_texture
    end

    return nil
end

local function normalize_title_banner(value)
    local key = tostring(value or ""):lower()
    key = key:gsub("^%s+", "")
    key = key:gsub("%s+$", "")
    key = key:gsub("[_%s]+", "-")

    if constants.is_banner(key) then
        return key
    end

    return constants.title_banner_default or "free-tourney"
end

function TournamentUI.get_participant_original_index(tournament_data, participant_id)
    for i, participant in ipairs(tournament_data and tournament_data.participants or {}) do
        if participant.id == participant_id then
            return i
        end
    end

    return nil
end

local function get_current_position(tournament_data, participant_id)
    for _, pos in ipairs(tournament_data and tournament_data.ui_state and tournament_data.ui_state.positions or {}) do
        if pos.participant_id == participant_id then
            return pos
        end
    end

    return nil
end

-- Net-games uses virtual 240x160 positions, but sprite scales apply to
-- native texture pixels. The animation origin is relative to its source frame.
-- Use the union of animated frame bounds so blinking frames share a stable pivot.
local function animation_center_y(animation, state)
    if not animation or animation == "" then return nil end
    local key = animation .. "|" .. state:lower()
    if animation_metrics[key] ~= nil then
        return animation_metrics[key] or nil
    end

    local ok, data = pcall(boom.load, animation:gsub("^/server/", ""))
    local states = ok and data and data.states
    local top, bottom
    for name, entry in pairs(states or {}) do
        if name:lower() == state:lower() then
            for _, frame in ipairs(entry.framelist or {}) do
                local height = tonumber(frame.h)
                local origin = tonumber(frame.originy) or 0
                if height and height > 0 then
                    top = math.min(top or -origin, -origin)
                    bottom = math.max(bottom or height-origin, height-origin)
                end
            end
            break
        end
    end
    local center = top and (top + bottom) / 2
    -- Cache successful measurements only; unavailable assets can be retried.
    if center then animation_metrics[key] = center end
    return center
end

local function raw_texture_center_y(texture)
    local file = io.open(texture:gsub("^/server/", ""), "rb")
    if not file then return nil end
    local header = file:read(24)
    file:close()
    if not header or #header ~= 24 or header:sub(1, 8) ~= "\137PNG\r\n\26\n" then return nil end
    local a, b, c, d = header:byte(21, 24)
    local height = ((a * 256 + b) * 256 + c) * 256 + d
    return height > 0 and height / 2 or nil
end

local function add_mugshot_layer(player_id, id, texture, animation, state, pos, z, scale)
    local drawn, actual_animation = draw_ui(player_id, id, texture, animation, state,
        pos.x, pos.y, z, scale, scale)
    if not drawn then return end

    local center = animation_center_y(actual_animation, state)
    if not center and actual_animation == "" then center = raw_texture_center_y(texture) end
    -- Last-resort pivot for the existing 26-virtual-pixel bracket slot.
    center = center or 26 / scale

    mugshot_layers[player_id] = mugshot_layers[player_id] or {}
    mugshot_layers[player_id][id] = {
        x = pos.x, y = pos.y, z = z,
        full_scale = scale, fraction = 1,
        animation = actual_animation,
        center = center, full_center = center, pivot_y = scale * center / 2,
    }
end

local function get_mugshot_layer(player_id, id)
    return mugshot_layers[player_id] and mugshot_layers[player_id][id]
end

-- Position and scale are submitted together. The unscaled slot position never
-- changes during a squash, so repeated animations cannot accumulate offsets.
local function apply_mugshot_layer(player_id, id, layer, properties)
    local sy = layer.full_scale * layer.fraction
    local draw_y = layer.y + layer.pivot_y * (1 - layer.fraction)
        + sy * (layer.full_center - layer.center) / 2
    properties = properties or {}
    properties.y = draw_y
    properties.sy = sy
    pcall(games.update_ui_element, id, player_id, properties)
end

local function add_mugshot(player_id, tournament_data, participant, index, pos)
    if not participant or not pos then return false end

    local texture = resolve_mug_texture(participant.mugshot)
    if not texture then return false end

    local frame_id = visual_id(tournament_data.id, "MUG_FRAME_" .. tostring(index))
    local mug_id = visual_id(tournament_data.id, "MUG_" .. tostring(index))

    local simple=tournament_data.config.frame_style=="simple"
    add_mugshot_layer(player_id, frame_id, simple and constants.static_frame_texture or constants.mug_frame_texture_path,
        simple and constants.static_frame_anim or constants.mug_frame_anim_path, "ACTIVE", pos, (pos.z or 3) + 1, 2.0)
    add_mugshot_layer(player_id, mug_id, texture, constants.default_mug_anim,
        "UI", pos, pos.z or 3, 1.0)

    -- Treat both sprites as one composite. Even if the art has asymmetric
    -- padding, its original inset scales with the frame around a shared pivot.
    local border = get_mugshot_layer(player_id, frame_id)
    local mug = get_mugshot_layer(player_id, mug_id)
    if mug and border then mug.pivot_y = border.pivot_y end

    return true
end

local function setup_background(player_id, tournament_data)
    local config=tournament_data.config
    local background=constants.bracket_background_path[config.theme or "red_orange_bn4"]
        or constants.bracket_background_path.red_orange_bn4
    local bg_pos=ui_positions.ui_element_positions.background
    local grid_pos=ui_positions.ui_element_positions.grid
    local ok=draw_target_ui(player_id,visual_id(tournament_data.id,"BOARD_BG"),
        background.gradient_texture,background.anim,"BG",bg_pos.x,bg_pos.y,bg_pos.z)
    if not ok and background~=constants.bracket_background_path.red_orange_bn4 then
        local default=constants.bracket_background_path.red_orange_bn4
        draw_target_ui(player_id,visual_id(tournament_data.id,"BOARD_BG"),
            default.gradient_texture,default.anim,"BG",bg_pos.x,bg_pos.y,bg_pos.z)
    end
    local grid=constants.grid_for(config)
    if grid then
        draw_target_ui(player_id,visual_id(tournament_data.id,"BOARD_GRID"),
            grid.texture,grid.anim,grid.state,grid_pos.x,grid_pos.y,grid_pos.z)
    end
end

local function remember_slice(player_id,id)
    tracked_slice_ids[player_id]=tracked_slice_ids[player_id] or {}
    tracked_slice_ids[player_id][id]=true
end

local function rgb(hex)
    local v=type(hex)=="string" and hex:match("^#?(%x%x%x%x%x%x)$") or "FFFFFF"
    return tonumber(v:sub(1,2),16),tonumber(v:sub(3,4),16),tonumber(v:sub(5,6),16)
end
-- Keep all tintable path roles pure-white except the animated fill's
-- brightness ramp. Drawing each role separately lets one RGB setting
-- affect the fill without altering its structural outline or mask.
-- The tree, mask and outline always share the same resolved bracket RGB.
local function draw_colored_target(pid,id,texture,animation,state,x,y,z,sx,sy,hex)
    local ok,actual_anim,actual_state=draw_target_ui(pid,id,texture,animation,state,x,y,z,sx,sy)
    if not ok then return false end
    local r,g,b=rgb(hex)
    local tinted,result=pcall(games.update_ui_element,id,pid,{r=r,g=g,b=b,a=255,color_mode=2})
    if not tinted or result==false then
        AssetLog:error_data("Tournament path tint failed",{player_id=pid,id=id,error=tostring(result)})
        remove_ui(pid,id)
        return false
    end
    return true,actual_anim,actual_state
end

local function banner_color(config)
    local v=type(config.banner_color)=="string" and config.banner_color:match("^#?(%x%x%x%x%x%x)$")
    v=v or constants.custom_banner.default_color:sub(2)
    return tonumber(v:sub(1,2),16),tonumber(v:sub(3,4),16),tonumber(v:sub(5,6),16)
end

local function custom_title(player_id,tournament_data,key)
    local config=tournament_data.config
    local art=constants.custom_banner
    local banner_pos=ui_positions.ui_element_positions.title_banner
    local x,y,z=banner_pos.x,banner_pos.y,banner_pos.z
    if not (Displayer.SlicedSprite and Displayer.Builder and Displayer.Text) then return false end
    if not provide_target_pair(player_id,art.texture,art.anim,"custom-banner")
        or not provide_target_pair(player_id,art.decal_texture,art.decal_anim,"custom-decal") then return false end
    local r,g,b=banner_color(config)
    local tint={scale=2,z=z,r=r,g=g,b=b,a=255,color_mode=2}
    local banner_id=visual_id(tournament_data.id,"CUSTOM_BANNER")
    local ok=Displayer.SlicedSprite.draw9(player_id,banner_id,x*2,y*2,480,48,
        Displayer.Builder.sliceStyle9(art.texture,art.anim),tint)
    if not ok then return false end
    remember_slice(player_id,banner_id)
    local title,scale,width
    local font=config.title_font or "THICK"
    do
        title=type(config.title)=="string" and config.title or art.default_title
        title=title:gsub("[^ -~]",""):gsub("[<>%{%}]",""):sub(1,art.max_title_length)
        if title=="" then title=art.default_title end
        local layout=require("scripts/displayer/text-layout")
        scale=2.5
        width=layout.measureLine(title,{font=font,scale=scale})
        while width>192 and scale>1.25 do
            scale=math.max(1.25,scale-0.125)
            width=layout.measureLine(title,{font=font,scale=scale})
        end
    end
    -- The grey decal carries the inner tip at native size, and stretches only
    -- the rectangular center to meet the title gap on each side.
    local extent=math.floor((240-math.min(width,224))/2-4)
    if extent>=10 then
        local left=Displayer.Builder.sliceStyle3(art.decal_texture,art.decal_anim,{"BAR","BAR","TIP_RIGHT"},"horizontal")
        local right=Displayer.Builder.sliceStyle3(art.decal_texture,art.decal_anim,{"TIP_LEFT","BAR","BAR"},"horizontal")
        for _,entry in ipairs({{"L",left,x},{"R",right,x+240-extent}}) do
            local id=visual_id(tournament_data.id,"CUSTOM_DECAL_"..entry[1])
            if Displayer.SlicedSprite.draw3(player_id,id,entry[3]*2,(y+7)*2,extent*2,20,entry[2],
                {scale=2,z=z+1,r=r,g=g,b=b,a=255,color_mode=2}) then remember_slice(player_id,id) end
        end
    end
    do
        local title_id=visual_id(tournament_data.id,"TITLE_BANNER_TEXT")
        -- Use the selected recolorable font and independent text tint.
        local tr,tg,tb=rgb(config.title_color)
        local fs=require("scripts/displayer/font-system")
        local height=0
        for i=1,#title do local _,h=fs:getGlyphDimensions(font,title:sub(i,i)); height=math.max(height,h) end
        local text_y=y+(24-height*scale/2)/2
        Displayer.Text.draw(player_id,title_id,title,x,text_y,
            {mode="static",width=240,halign="center",font=font,scale=scale,z=z+3,r=tr,g=tg,b=tb,a=255,color_mode=2})
        remember_text_id(player_id,title_id)
    end
    return true
end

local function setup_title(player_id,tournament_data)
    local pos=ui_positions.ui_element_positions.title_banner
    local key=normalize_title_banner(tournament_data.config.title_banner_key)
    if key=="custom" then
        if custom_title(player_id,tournament_data,key) then return end
        key=constants.title_banner_default
    end
    local texture=constants.title_banner_paths[key]
    if texture then draw_target_ui(player_id,visual_id(tournament_data.id,"TITLE_BANNER"),texture,
        constants.title_banner_anim_path,constants.title_banner_state,pos.x,pos.y,pos.z) end
end

local function setup_bracket(player_id, tournament_data)
    local tree_pos = ui_positions.ui_element_positions.tournament_tree
    local topper_pos = ui_positions.ui_element_positions.champion_topper
    local crown1_pos = ui_positions.ui_element_positions.crown_1
    local crown2_pos = ui_positions.ui_element_positions.crown_2

    draw_colored_target(player_id,visual_id(tournament_data.id,"TOURNEY_TREE"),
        constants.bracket_texture,constants.default_bracket_anim_path_bn4,"UI",
        tree_pos.x,tree_pos.y,tree_pos.z,2,2,
        constants.bracket_color(tournament_data.config))
    draw_ui(
        player_id,
        visual_id(tournament_data.id, "CHAMPION_TOPPER"),
        tournament_data.config.topper_style=="bn45" and constants.champion_topper_bn45 or constants.champion_topper_bn4,
        tournament_data.config.topper_style=="bn45" and constants.champion_topper_bn45_anim or constants.champion_topper_bn4_anim,
        "UI",
        tournament_data.config.topper_style=="bn45" and 73 or topper_pos.x,
        tournament_data.config.topper_style=="bn45" and 27 or topper_pos.y,
        topper_pos.z
    )

    draw_ui(
        player_id,
        visual_id(tournament_data.id, "CROWN_1"),
        constants.crown_texture_path,
        constants.crown_anim_path,
        "INACTIVE",
        crown1_pos.x,
        crown1_pos.y,
        crown1_pos.z
    )

    draw_ui(
        player_id,
        visual_id(tournament_data.id, "CROWN_2"),
        constants.crown_texture_path,
        constants.crown_anim_path,
        "INACTIVE",
        crown2_pos.x,
        crown2_pos.y,
        crown2_pos.z
    )
end

local function progress_info(round)
    if round == 1 then
        return "bottom", "bottom_tier", "L1_MOVE", "R1_MOVE", "L1_MOVE", "R1_MOVE", "TIER1_"
    elseif round == 2 then
        return "middle", "middle_tier", "L2_MOVE", "R2_MOVE", "L2_MOVE", "R2_MOVE", "TIER2_"
    elseif round == 3 then
        return "top", "top_tier", "L3_MOVE", "R3_MOVE", "L3_MOVE", "R3_MOVE", "TIER3_"
    end

    return nil
end

local function draw_progress_bar(player_id, tournament_data, round, match_index, with_overlay)
    local round_key = round == 1 and "round1" or (round == 2 and "round2" or "round3")
    local match = tournament_data.matches[round_key] and tournament_data.matches[round_key][match_index]
    if not match or not match.completed or not match.winner then return nil end

    local tier_name, tier_key, base_left, base_right, overlay_left, overlay_right, prefix = progress_info(round)
    if not tier_name then return nil end

    local winner_is_player1 = match.winner.id == match.player1.id
    local index = ui_positions.get_progress_bar_index(round, match_index, winner_is_player1)
    local base_positions = ui_positions.get_progress_bar_positions(tier_name)
    local overlay_positions = ui_positions.progress_bar_overlays[tier_key]
    local base_def = constants.progress_bar_path[tier_key]
    local overlay_def = constants.progress_bar_overlay[tier_key]

    local base_pos = base_positions[index]
    if not base_pos or not base_def then return nil end

    local config=tournament_data.config
    local base_id = visual_id(tournament_data.id, prefix .. tostring(index))
    local outline_id=base_id.."_OUTLINE"
    local overlay_id=base_id.."_OVERLAY"
    local state = winner_is_player1 and base_left or base_right
    local bracket_color=constants.bracket_color(config)

    -- Create the upper concealment layer first. Its opaque pixels are
    -- exactly on the bracket, and have the identical effective RGB.
    -- The moving fill and static-shaped rim are at the same depth:
    -- their alpha masks are disjoint, so neither can cover the other.
    local overlay_ok=false
    local overlay_pos=overlay_positions and overlay_positions[index]
    if with_overlay and constants.reveal_enabled(config) and overlay_def and overlay_pos then
        local overlay_state=winner_is_player1 and overlay_left or overlay_right
        overlay_ok=draw_colored_target(player_id,overlay_id,overlay_def.texture,overlay_def.anim,overlay_state,
            overlay_pos.x,overlay_pos.y,overlay_pos.z,2,2,bracket_color)
    elseif tracked_visual_ids[player_id] and tracked_visual_ids[player_id][overlay_id] then
        remove_ui(player_id,overlay_id)
    end

    local outline_ok=draw_colored_target(player_id,outline_id,base_def.outline_texture,base_def.anim,state,
        base_pos.x,base_pos.y,base_pos.z,2,2,bracket_color)
    local base_ok,actual_anim,actual_state=draw_colored_target(player_id,base_id,base_def.texture,base_def.anim,state,
        base_pos.x,base_pos.y,base_pos.z,2,2,config.progress_color or constants.default_progress_color)
    if not outline_ok or not base_ok then
        -- Do not leave a partially-drawn path or an orphaned mask if a
        -- required resource failed to load. Later board rebuilds retry.
        remove_ui(player_id,outline_id)
        remove_ui(player_id,base_id)
        if overlay_ok then remove_ui(player_id,overlay_id) end
        return nil
    end

    -- Remember the real animation/state pair for elimination. One logical
    -- bar may be drawn for many viewers or rebuilt; keep its record unique.
    tournament_data.ui_state.bar_ids = tournament_data.ui_state.bar_ids or {}
    local bars = tournament_data.ui_state.bar_ids[match.winner.id] or {}
    tournament_data.ui_state.bar_ids[match.winner.id] = bars
    local stored
    for _, entry in ipairs(bars) do
        if entry.id == base_id then stored = entry; break end
    end
    if not stored then stored = {id=base_id}; bars[#bars+1] = stored end
    stored.state, stored.animation = actual_state, actual_anim

    -- The outline silhouette is identical in MOVE and ELIM states;
    -- elimination only switches the fill to the existing static shade.
    return overlay_ok and overlay_id or nil
end

function TournamentUI.eliminate_participant_bars(player_id, tournament_data, participant_id)
    if not player_id or not Net.is_player(player_id) then return end
    if not tournament_data or not tournament_data.ui_state or not tournament_data.ui_state.bar_ids then return end

    local bars = tournament_data.ui_state.bar_ids[participant_id]
    if not bars then return end

    for _, entry in ipairs(bars) do
        local wanted = entry.state:lower():gsub("_move$", "_elim")
        local elim_state = resolve_target_state(entry.animation, wanted)
        if elim_state then
            pcall(games.update_ui_element, entry.id, player_id, { animation_state = elim_state })
        else
            AssetLog:error_data("Tournament progress elimination state unavailable", {
                player_id=player_id, id=entry.id, path=entry.animation, state=wanted,
            })
        end
    end
end

local function draw_revealed_paths(player_id, tournament_data)
    for round = 1, 3 do
        if tournament_data.revealed_rounds and tournament_data.revealed_rounds[round] then
            local round_key = round == 1 and "round1" or (round == 2 and "round2" or "round3")
            for match_index, match in ipairs(tournament_data.matches[round_key] or {}) do
                if match.completed and match.winner then
                    draw_progress_bar(player_id, tournament_data, round, match_index, false)
                end
            end
        end
    end
end

local function apply_revealed_eliminations(player_id, tournament_data)
    for index, participant in ipairs(tournament_data.participants or {}) do
        if participant.eliminated
            and participant.eliminated_round
            and tournament_data.revealed_rounds
            and tournament_data.revealed_rounds[participant.eliminated_round]
        then
            pcall(
                games.update_ui_element,
                visual_id(tournament_data.id, "MUG_" .. tostring(index)),
                player_id,
                constants.sepia_properties
            )
            -- Also eliminate their bars
            TournamentUI.eliminate_participant_bars(player_id, tournament_data, participant.id)
        end
    end
end

function TournamentUI.show_board(player_id, tournament_data)
    if not player_id or not Net.is_player(player_id) or not tournament_data then
        return false
    end

    TournamentUI.cleanup_ui_elements(player_id)
    local pass={paths={},ok=0,attempts=0}
    visible[player_id]=pass
    setup_background(player_id, tournament_data)
    setup_title(player_id, tournament_data)
    setup_bracket(player_id, tournament_data)
    draw_revealed_paths(player_id, tournament_data)
    visible[player_id]=nil
    print("[TBOARD] DRAW",player_id,pass.ok,pass.attempts)

    for index, participant in ipairs(tournament_data.participants or {}) do
        local pos = get_current_position(tournament_data, participant.id)
        add_mugshot(player_id, tournament_data, participant, index, pos)
    end

    apply_revealed_eliminations(player_id, tournament_data)
    TournamentUI.update_battling_frames(player_id, tournament_data)

    if tournament_data.champion then
        TournamentUI.show_champion_indicator(player_id, tournament_data)
    end

    return true
end

function TournamentUI.cleanup_ui_elements(player_id)
    if player_id then mugshot_layers[player_id] = nil end
    if not player_id or not Net.is_player(player_id) then
        tracked_visual_ids[player_id] = nil
        tracked_text_ids[player_id] = nil
        tracked_slice_ids[player_id] = nil
        return
    end

    for id in pairs(tracked_slice_ids[player_id] or {}) do
        pcall(Displayer.SlicedSprite.erase,player_id,id)
    end
    tracked_slice_ids[player_id]={}

    local ids = {}
    for id in pairs(tracked_visual_ids[player_id] or {}) do
        ids[#ids + 1] = id
    end

    for _, id in ipairs(ids) do
        pcall(games.remove_ui_element, id, player_id)
    end
    tracked_visual_ids[player_id] = {}

    local text_ids = {}
    for id in pairs(tracked_text_ids[player_id] or {}) do
        text_ids[#text_ids + 1] = id
    end

    for _, id in ipairs(text_ids) do
        remove_text(player_id, id)
    end
    tracked_text_ids[player_id] = {}
end

function TournamentUI.cleanup(player_id)
    TournamentUI.cleanup_ui_elements(player_id)
end

function TournamentUI.tint_loser(player_id, tournament_data, participant_id)
    if not player_id or not Net.is_player(player_id) then return false end

    local index = TournamentUI.get_participant_original_index(tournament_data, participant_id)
    if not index then return false end

    pcall(
        games.update_ui_element,
        visual_id(tournament_data.id, "MUG_" .. tostring(index)),
        player_id,
        constants.sepia_properties
    )

    -- Also eliminate all progress bars associated with this participant
    TournamentUI.eliminate_participant_bars(player_id, tournament_data, participant_id)

    return true
end

local function animate_mugshot(player_id, tournament_id, index, visual_epoch, target)
    return async(function()
        local mug_id = visual_id(tournament_id, "MUG_" .. tostring(index))
        local frame_id = visual_id(tournament_id, "MUG_FRAME_" .. tostring(index))
        local mug = get_mugshot_layer(player_id, mug_id)
        local border = get_mugshot_layer(player_id, frame_id)
        if not mug and not border then return false end

        local mug_start = mug and mug.fraction
        local frame_start = border and border.fraction
        if (not mug or mug_start == target) and (not border or frame_start == target) then
            return TournamentUI.visual_job_is_valid(player_id, visual_epoch)
        end

        for i = 1, 5 do
            if not TournamentUI.visual_job_is_valid(player_id, visual_epoch) then return false end
            -- Do not mutate a newly rebuilt board from an old visual job.
            if mug ~= get_mugshot_layer(player_id, mug_id)
                or border ~= get_mugshot_layer(player_id, frame_id) then return false end
            local progress = i / 5
            if mug then
                mug.fraction = i == 5 and target or mug_start + (target - mug_start) * progress
                apply_mugshot_layer(player_id, mug_id, mug)
            end
            if border then
                border.fraction = i == 5 and target or frame_start + (target - frame_start) * progress
                apply_mugshot_layer(player_id, frame_id, border)
            end
            await(Async.sleep(0.05))
        end

        return TournamentUI.visual_job_is_valid(player_id, visual_epoch)
    end)
end

function TournamentUI.squash_mugshot(player_id, tournament_id, index, visual_epoch)
    return animate_mugshot(player_id, tournament_id, index, visual_epoch, 0)
end

function TournamentUI.unsquash_mugshot(player_id, tournament_id, index, visual_epoch)
    return animate_mugshot(player_id, tournament_id, index, visual_epoch, 1)
end

function TournamentUI.move_participant(player_id, tournament_data, participant_id, to_pos)
    if not player_id or not Net.is_player(player_id) or not to_pos then return false end

    local index = TournamentUI.get_participant_original_index(tournament_data, participant_id)
    if not index then return false end

    local function move_layer(id, z)
        local layer = get_mugshot_layer(player_id, id)
        if not layer then return end
        layer.x, layer.y, layer.z = to_pos.x, to_pos.y, z
        apply_mugshot_layer(player_id, id, layer, { x = layer.x, z = layer.z })
    end

    move_layer(visual_id(tournament_data.id, "MUG_" .. tostring(index)), to_pos.z or 3)
    move_layer(visual_id(tournament_data.id, "MUG_FRAME_" .. tostring(index)), (to_pos.z or 3) + 1)

    return true
end

function TournamentUI.add_progress_bar_with_overlay(player_id, tournament_data, round, match_index)
    return draw_progress_bar(player_id, tournament_data, round, match_index, true)
end

function TournamentUI.remove_progress_bar_overlay(player_id, overlay_id)
    remove_ui(player_id, overlay_id)
end

function TournamentUI.update_battling_frames(player_id, tournament_data)
    if not player_id or not Net.is_player(player_id) or not tournament_data then return end

    local battling = {}
    for _, match in pairs(tournament_data.active_spectator_matches or {}) do
        if match then
            if match.player1 then battling[match.player1.id] = true end
            if match.player2 then battling[match.player2.id] = true end
        end
    end

    for index, participant in ipairs(tournament_data.participants or {}) do
        local id = visual_id(tournament_data.id, "MUG_FRAME_" .. tostring(index))
        local state = battling[participant.id] and "MOVING" or "ACTIVE"
        local layer = get_mugshot_layer(player_id, id)
        if layer then
            layer.center = animation_center_y(layer.animation, state) or layer.full_center
            apply_mugshot_layer(player_id, id, layer, { animation_state = resolve_target_state(layer.animation,state) or state })
        end
    end
end

function TournamentUI.show_champion_indicator(player_id, tournament_data)
    if not player_id or not Net.is_player(player_id) then return false end

    local pos = ui_positions.ui_element_positions.champion_crown
    return draw_ui(
        player_id,
        visual_id(tournament_data.id, "CHAMPION_INDICATOR"),
        constants.crown_texture_path,
        constants.crown_anim_path,
        "ACTIVE",
        pos.x,
        pos.y,
        pos.z
    )
end

function TournamentUI.fade_to_black(player_id, seconds)
    if not player_id or not Net.is_player(player_id) or not Net.fade_player_camera then return end
    pcall(Net.fade_player_camera, player_id, { r = 0, g = 0, b = 0, a = 255 }, seconds or 0.3)
end

function TournamentUI.fade_from_black(player_id, seconds)
    if not player_id or not Net.is_player(player_id) or not Net.fade_player_camera then return end
    pcall(Net.fade_player_camera, player_id, { r = 0, g = 0, b = 0, a = 0 }, seconds or 0.3)
end

function TournamentUI.acquire_tournament_music(area_id)
    if not area_id then return nil end

    local state = tournament_area_music[area_id]
    if not state then
        state = {
            original_song = Net.get_song and Net.get_song(area_id) or nil,
            original_name = Net.get_area_name and Net.get_area_name(area_id) or nil,
            users = 0,
        }
        tournament_area_music[area_id] = state

        if Net.set_song then pcall(Net.set_song, area_id, constants.tournament_music) end
        if Net.set_area_name then pcall(Net.set_area_name, area_id, "Tournament") end
    end

    state.users = state.users + 1
    return area_id
end

function TournamentUI.release_tournament_music(area_id)
    local state = area_id and tournament_area_music[area_id] or nil
    if not state then return end

    state.users = state.users - 1
    if state.users > 0 then return end

    tournament_area_music[area_id] = nil

    if state.original_song and Net.set_song then
        pcall(Net.set_song, area_id, state.original_song)
    end

    if state.original_name and Net.set_area_name then
        pcall(Net.set_area_name, area_id, state.original_name)
    end
end

local function targeted_prewarm_entries()
    local entries = {}
    for key, texture in pairs(constants.title_banner_paths or {}) do
        entries[#entries+1] = {id="__tourney_pre_title_"..key, texture=texture,
            anim=constants.title_banner_anim_path, state=constants.title_banner_state or "TITLE"}
    end
    for key, bg in pairs(constants.bracket_background_path) do
        entries[#entries+1]={id="__tourney_pre_bg_"..key,texture=bg.gradient_texture,anim=bg.anim,state="BG"}
    end
    for key,grid in pairs(constants.grid_paths) do
        entries[#entries+1]={id="__tourney_pre_grid_"..key,texture=grid.texture,anim=grid.anim,state=grid.state}
    end
    entries[#entries+1]={id="__tourney_pre_bracket",texture=constants.bracket_texture,
        anim=constants.default_bracket_anim_path_bn4,state="UI"}
    local custom=constants.custom_banner
    entries[#entries+1]={id="__tourney_pre_custom",texture=custom.texture,anim=custom.anim,state="CENTER"}
    entries[#entries+1]={id="__tourney_pre_decal",texture=custom.decal_texture,anim=custom.decal_anim,state="BAR"}
    entries[#entries+1]={id="__tourney_pre_static_frame",texture=constants.static_frame_texture,anim=constants.static_frame_anim,state="ACTIVE"}
    for round=1,3 do
        local _, tier_key, base_left, _, overlay_left = progress_info(round)
        local base = constants.progress_bar_path and constants.progress_bar_path[tier_key]
        if base then
            entries[#entries+1]={id="__tourney_pre_path_"..tier_key,
                texture=base.texture,anim=base.anim,state=base_left}
            entries[#entries+1]={id="__tourney_pre_outline_"..tier_key,
                texture=base.outline_texture,anim=base.anim,state=base_left}
        end
        local overlay=constants.progress_bar_overlay[tier_key]
        if overlay then
            entries[#entries+1]={id="__tourney_pre_overlay_"..tier_key,
                texture=overlay.texture,anim=overlay.anim,state=overlay_left}
        end
    end
    table.sort(entries, function(a,b) return a.id < b.id end)
    return entries
end

function TournamentUI.cancel_player_prewarm(player_id)
    finished[player_id],join_paths[player_id],visible[player_id]=nil,nil,nil
    player_prewarm_tokens[player_id] = nil
end

function TournamentUI.prewarm_player(player_id)
    finished[player_id]=nil
    if not player_id or not Net.is_player(player_id) then return end

    safe_provide(player_id, constants.default_mug_anim)
    safe_provide(player_id, constants.mug_frame_texture_path)
    safe_provide(player_id, constants.mug_frame_anim_path)
    safe_provide(player_id, constants.champion_topper_bn4)
    safe_provide(player_id, constants.champion_topper_bn4_anim)
    safe_provide(player_id, constants.champion_topper_bn45)
    safe_provide(player_id, constants.champion_topper_bn45_anim)
    safe_provide(player_id, constants.crown_texture_path)
    safe_provide(player_id, constants.crown_anim_path)
    safe_provide(player_id, constants.tournament_music)
    safe_provide(player_id, constants.bar_move_sfx)
    safe_provide(player_id, constants.mug_bleep_sfx)

    -- Pre-warm the cheer sound effect for champion crowning
    safe_provide(player_id, constants.cheer_sfx)

    local targets = targeted_prewarm_entries()
    local seen, supplied = {}, 0
    for _, entry in ipairs(targets) do
        if provide_target_pair(player_id, entry.texture, entry.anim, "player-join", seen) then
            supplied = supplied + 1
        end
    end
    join_paths[player_id]=seen
    print("[TBOARD] JOIN",player_id,supplied,#targets)
    local paths = 0
    for _ in pairs(seen) do paths = paths + 1 end
    AssetLog:info_data("Tournament banner/progress join provision", {
        player_id=player_id, pairs=#targets, provided_pairs=supplied, provided_paths=paths,
    })

    local token = {}
    player_prewarm_tokens[player_id] = token
    async(function()
        await(Async.sleep(1.0))
        if player_prewarm_tokens[player_id] ~= token then return end
        player_prewarm_tokens[player_id] = nil
        if not Net.is_player(player_id) then return end

        local function touch(id, texture, anim, state)
            if not safe_has_asset(texture) then return end
            if anim and anim ~= "" and not safe_has_asset(anim) then return end

            pcall(
                games.add_ui_element,
                id,
                player_id,
                texture,
                anim or "",
                resolve_target_state(anim,state) or state,
                -1000,
                -1000,
                0,
                2.0,
                2.0
            )
        end

        touch("__tourney_pre_topper_bn4", constants.champion_topper_bn4, constants.champion_topper_bn4_anim, "UI")
        touch("__tourney_pre_topper_bn45", constants.champion_topper_bn45, constants.champion_topper_bn45_anim, "UI")
        touch("__tourney_pre_crown", constants.crown_texture_path, constants.crown_anim_path, "INACTIVE")
        touch("__tourney_pre_mug_frame", constants.mug_frame_texture_path, constants.mug_frame_anim_path, "ACTIVE")

        -- Every configured title banner, all base tiers and all overlay
        -- themes receive the same actual offscreen sprite prewarm.
        local warmed = 0
        for _, entry in ipairs(targets) do
            if draw_target_ui(player_id, entry.id, entry.texture, entry.anim,
                entry.state, -1000, -1000, 0, 2, 2, true) then
                warmed = warmed + 1
            end
        end
        finished[player_id]=true
        join_paths[player_id]=nil
        print("[TBOARD] WARM",player_id,warmed,#targets)
        AssetLog:info_data("Tournament banner/progress sprite prewarm", {
            player_id=player_id, warmed_pairs=warmed, expected_pairs=#targets,
        })
    end)
end

return TournamentUI