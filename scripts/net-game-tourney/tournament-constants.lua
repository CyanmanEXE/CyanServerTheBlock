-- tournament-constants.lua
local ui_element_paths = "/server/assets/tourney/tourney-board-elements/"

local constants = {
    ui_element_paths = ui_element_paths,

    -- Backgrounds and animated grids are independent board layers.
    bracket_background_path = {},
    grid_paths = {},
    background_choices = {},
    grid_choices = {},

    -- The canonical tree and the concealing mask are both pure-white
    -- binary shapes. Their effective RGB must always match.
    bracket_texture = ui_element_paths .. "paths/bracket.png",
    default_bracket_anim_path_bn4 = ui_element_paths .. "paths/bracket.animation",
    default_bracket_color = "#390094",
    default_progress_color = "#FFFFFF",
    progress_bar_path = {},
    progress_bar_overlay = {},
    -- First frame completely covered; last frame holds fully transparent.
    progress_reveal_seconds = {0.9, 0.9, 1.4},

    default_background_anim_path_bn4 = "/server/assets/tourney/bgs/gradient.anim",
    default_grid_anim_path_bn4 = "/server/assets/tourney/bgs/grid.anim",
    default_mug_anim = ui_element_paths .. "mug.anim",

    mug_frame_texture_path = ui_element_paths .. "mini-mug-frame.png",
    mug_frame_anim_path = ui_element_paths .. "mini-mug-frame.animation",
    mug_frame_anim_states = { "INACTIVE", "ACTIVE", "MOVING" },

    crown_texture_path = ui_element_paths .. "crown.png",
    crown_anim_path = ui_element_paths .. "crown.anim",

    champion_topper_bn4 = ui_element_paths .. "champion-topper-bn4.png",
    champion_topper_bn45 = ui_element_paths .. "champion-topper-bn45.png",
    champion_topper_bn4_anim = ui_element_paths .. "champion-topper-bn4.anim",
    champion_topper_bn45_anim = ui_element_paths .. "champion-topper-bn45-centered.animation",

    title_banner_anim_path = ui_element_paths .. "title-banners-bn4/title-banner.anim",
    title_banner_state = "TITLE",
    title_banner_default = "free-tourney",
    custom_banner = {
        texture = ui_element_paths .. "title-banners-no-text/banner-gray.png",
        anim = ui_element_paths .. "title-banners-no-text/banner-gray.animation",
        decal_texture = ui_element_paths .. "title-banners-no-text/decal-gray.png",
        decal_anim = ui_element_paths .. "title-banners-no-text/decal-gray.animation",
        default_color = "#D64484",
        default_title = "Free Tournament",
        max_title_length = 30,
    },
    static_frame_texture = ui_element_paths .. "frame-static.png",
    static_frame_anim = ui_element_paths .. "frame-static.animation",

    title_banner_paths = {
        ["free-tourney"] = ui_element_paths .. "title-banners-bn4/free-tourney.png",
        ["den-battle"] = ui_element_paths .. "title-banners-bn4/den-battle.png",
        ["eagle"] = ui_element_paths .. "title-banners-bn4/eagle.png",
        ["red-sun"] = ui_element_paths .. "title-banners-bn4/red-sun.png",
    },

    tournament_music = "/server/assets/tourney/music/bbn4_tournament_announcement.ogg",
    cheer_sfx = "/server/assets/tourney/sfx/cheer.ogg",
    bar_move_sfx = "/server/assets/tourney/sfx/bar-move.ogg",
    mug_bleep_sfx = "/server/assets/tourney/sfx/mug-bleep.ogg",
    default_npc_path = "/server/assets/tourney/npc-navis/",

    fallback_mug_texture = "/server/assets/tourney/npc-navis/question/mug.png",
    last_resort_mug_texture = "/server/assets/tourney/npc-navis/gutsman/mug.png",

    sepia_properties = {
        color_mode = 2,
        r = 202,
        g = 180,
        b = 155,
        a = 102,
    },
}

local bg_root = "/server/assets/tourney/bgs/"
local themes = {
    {"red_orange_bn4", "red-orange-bn4", "Red orange"},
    {"blue_bn4", "blue-bn4", "Blue"},
    {"green_bn4", "green-bn4", "Green"},
    {"pink_yellow_bn4", "pink-yellow-bn4", "Pink yellow"},
    {"pink_bn4", "pink-bn4", "Pink"},
    {"lemon_lime_bn4", "lemon-lime-bn4", "Lemon lime"},
    {"green_blue_white_bn4", "green-blue-white-bn4", "Green blue"},
}
for _, theme in ipairs(themes) do
    local key, dir, label = table.unpack(theme)
    local grad, grid = bg_root..dir.."/gradient.png", bg_root..dir.."/grid.png"
    constants.bracket_background_path[key] = {
        gradient_texture=grad, anim=constants.default_background_anim_path_bn4, grid_texture=grid}
    constants.grid_paths[key] = {texture=grid, anim=constants.default_grid_anim_path_bn4, state="idle_ui"}
    constants.background_choices[#constants.background_choices+1] = {value=key,label=label}
    constants.grid_choices[#constants.grid_choices+1] = {value=key,label=label}
end
for _, name in ipairs({
    {"blue-bg","Blue solid"},{"green-bg","Green solid"},{"orange-bg","Orange solid"},{"purple-bg","Purple solid"},
    {"blue-checkered-bg","Blue checkered"},{"green-checkered-bg","Green checkered"},
    {"silver-checkered-bg","Silver checkered"},{"yellow-checkered-bg","Yellow checkered"},
}) do
    local key,label=table.unpack(name)
    constants.bracket_background_path[key]={gradient_texture=bg_root..key..".png",anim=bg_root.."bg.anim"}
    constants.background_choices[#constants.background_choices+1]={value=key,label=label}
end
local path_root = ui_element_paths .. "paths/"
for _, tier in ipairs({"bottom", "middle", "top"}) do
    local key = tier .. "_tier"
    constants.progress_bar_path[key] = {
        texture = path_root .. tier .. "-fill.png",
        outline_texture = path_root .. tier .. "-outline.png",
        anim = path_root .. tier .. "-layers.animation",
    }
    constants.progress_bar_overlay[key] = {
        texture = path_root .. tier .. "-conceal.png",
        anim = path_root .. tier .. "-conceal.animation",
    }
end

-- These are settings migrations, not alternate texture selections.
-- Existing Tiled Board Bracket values choose an initial RGB only;
-- Board Path Overlay's two historical enabled styles now use one mask.
function constants.bracket_default(style)
    if type(style) == "string" and style:lower() == "red_sun" then
        return "#292929"
    end
    return constants.default_bracket_color
end

function constants.reveal_enabled(config)
    return config.overlay_style ~= "none"
end

function constants.bracket_color(config)
    local value = config.bracket_color
    if type(value) == "string" and value:match("^#?%x%x%x%x%x%x$") then
        return value
    end
    return constants.bracket_default(config.bracket_style)
end

function constants.is_banner(key)
    return key=="custom" or constants.title_banner_paths[key]~=nil
end

function constants.grid_for(config)
    local key=config.grid_key or "match"
    if key=="match" then key=config.theme or "red_orange_bn4" end
    return constants.grid_paths[key]
end

return constants
