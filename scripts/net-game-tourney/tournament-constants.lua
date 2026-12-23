-- tournament-constants.lua
local ui_element_paths = "/server/assets/tourney/tourney-board-elements/"

local constants = {
    ui_element_paths = ui_element_paths,

    -- Backgrounds and animated grids are independent board layers.
    bracket_background_path = {},
    grid_paths = {},
    background_choices = {},
    grid_choices = {},

    progress_bar_path = {
        bottom_tier = {
            texture = ui_element_paths .. "progress-bar-base/bottom-tier.png",
            anim = ui_element_paths .. "progress-bar-base/bottom-tier.anim",
        },
        middle_tier = {
            texture = ui_element_paths .. "progress-bar-base/middle-tier.png",
            anim = ui_element_paths .. "progress-bar-base/middle-tier.anim",
        },
        top_tier = {
            texture = ui_element_paths .. "progress-bar-base/top-tier.png",
            anim = ui_element_paths .. "progress-bar-base/top-tier.anim",
        },
    },

    progress_bar_overlay = {
        blue_moon = {
            bottom_tier = {
                texture = ui_element_paths .. "progress-bar-overlays/blue-moon/bottom-tier.png",
                anim = ui_element_paths .. "progress-bar-overlays/bottom-tier.anim",
            },
            middle_tier = {
                texture = ui_element_paths .. "progress-bar-overlays/blue-moon/middle-tier.png",
                anim = ui_element_paths .. "progress-bar-overlays/middle-tier.anim",
            },
            top_tier = {
                texture = ui_element_paths .. "progress-bar-overlays/blue-moon/top-tier.png",
                anim = ui_element_paths .. "progress-bar-overlays/top-tier.anim",
            },
        },
    },

    bracket_bm_bn4 = ui_element_paths .. "bracket-bm.png",
    bracket_rs_bn4 = ui_element_paths .. "bracket-rs.png",

    default_bracket_anim_path_bn4 = ui_element_paths .. "bracket.anim",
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
constants.progress_bar_overlay.plain={}
for _, tier in ipairs({"bottom","middle","top"}) do
    constants.progress_bar_overlay.plain[tier.."_tier"]={
        texture=ui_element_paths.."progress-bar-overlays/none/"..tier.."-tier.png",
        anim=ui_element_paths.."progress-bar-overlays/none/"..tier.."-tier-separated.animation"}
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
