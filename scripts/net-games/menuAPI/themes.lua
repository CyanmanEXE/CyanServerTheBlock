return function(cfg)
local MENU_TYPES = {
    [1] = {
        name = "scroll_list",
        selectable = true,
        vertical = true,
        layout = {
            scroll_panels = true,
            header_texture = cfg.asset_root .. "options-header-with-scrollbar.png",
            header_animation = cfg.asset_root .. "options-header-with-scrollbar.animation",
            body_texture = cfg.asset_root .. "options-body-with-scrollbar.png",
            body_animation = cfg.asset_root .. "options-body-with-scrollbar.animation",
            track_texture = cfg.asset_root .. "scrollbar-track.png",
            track_animation = cfg.asset_root .. "scrollbar-track.animation",
            slice_scale = 2, texture = cfg.asset_root .. "menu1.png", x = 49, y = 17, z = 220, scale = 2,
            title_x = 17, title_y = 1, title_font = "THICK", title_scale = 1.5,
            row_x = 13, row_y = 16, row_font = "THICK", row_scale = 1.5, row_advance = 13,
            right_x = 103, right_font = "THICK", right_scale = 1.5,
            visible_rows = 8,
            cursor_texture = cfg.asset_root .. "cursor.png", cursor_x = 1, cursor_y_offset = -2, cursor_scale = 2,
            scroll_texture = cfg.asset_root .. "scroll.png", scroll_x = 131, scroll_top_y = 11, scroll_bottom_y = 106, scroll_h = 13, scroll_scale = 2,
        },
    },
    [2] = {
        name = "info_window",
        selectable = false,
        vertical = false,
        layout = {
            plain_panels = true,
            header_texture = cfg.asset_root .. "options-header.png",
            header_animation = cfg.asset_root .. "options-header.animation",
            body_texture = cfg.asset_root .. "options-body.png",
            body_animation = cfg.asset_root .. "options-body.animation",
            slice_scale = 2, texture = cfg.asset_root .. "menu2.png", x = 49, y = 17, z = 220, scale = 2,
            title_x = 17, title_y = 1, title_font = "THICK", title_scale = 1.5,
            row_x = 13, row_y = 16, row_font = "THICK", row_scale = 1.5, row_advance = 13,
            visible_rows = 4,
        },
    },
    [3] = {
        name = "compact_menu",
        selectable = true,
        vertical = true,
        layout = {
            plain_panels = true,
            header_texture = cfg.asset_root .. "options-header.png",
            header_animation = cfg.asset_root .. "options-header.animation",
            body_texture = cfg.asset_root .. "options-body.png",
            body_animation = cfg.asset_root .. "options-body.animation",
            slice_scale = 2, texture = cfg.asset_root .. "menu2.png", x = 49, y = 17, z = 220, scale = 2,
            title_x = 17, title_y = 1, title_font = "THICK", title_scale = 1.5,
            row_x = 13, row_y = 16, row_font = "THICK", row_scale = 1.5, row_advance = 13,
            visible_rows = 4,
            cursor_texture = cfg.asset_root .. "cursor.png", cursor_x = 1, cursor_y_offset = -2, cursor_scale = 2,
        },
    },
    [4] = {
        name = "confirm_prompt",
        selectable = true,
        horizontal = true,
        layout = {
            plain_panels = true,
            header_texture = cfg.asset_root .. "options-header.png",
            header_animation = cfg.asset_root .. "options-header.animation",
            body_texture = cfg.asset_root .. "options-body.png",
            body_animation = cfg.asset_root .. "options-body.animation",
            slice_scale = 2, texture = cfg.asset_root .. "menu2.png", x = 49, y = 17, z = 220, scale = 2,
            title_x = 17, title_y = 1, title_font = "THICK", title_scale = 1.5,
            line_x = 13, line_y = 16, line_font = "THICK", line_scale = 1.5, line_advance = 13,
            choice_y = 55, yes_x = 25, no_x = 82, choice_scale = 1.5,
        },
    },
    [5] = {
        name = "profile_list",
        selectable = true,
        vertical = true,
        layout = {
            profile_header_texture = cfg.asset_root .. "profile-header.png",
            profile_header_animation = cfg.asset_root .. "profile-header.animation",
            profile_body_texture = cfg.asset_root .. "profile-body.png",
            profile_body_animation = cfg.asset_root .. "profile-body.animation",
            mugshot_backdrop_texture = cfg.asset_root .. "mugshot-backdrop.png",
            mugshot_backdrop_animation = cfg.asset_root .. "mugshot-backdrop.animation",
            profile_x = 144, profile_y = 20, profile_z = 220, profile_scale = 2,
            mug_x = 4, mug_y = 13, mug_scale = 1,
            profile_title_x = 17, profile_title_y = 2, profile_title_font = "THICK_BLACK", profile_title_scale = 1.8,
            profile_text_x = 40, profile_text_y = 24, profile_text_advance = 10, profile_font = "THICK", profile_text_scale = 1.5,
            scroll_panels = true,
            header_texture = cfg.asset_root .. "options-header-with-scrollbar.png",
            header_animation = cfg.asset_root .. "options-header-with-scrollbar.animation",
            body_texture = cfg.asset_root .. "options-body-with-scrollbar.png",
            body_animation = cfg.asset_root .. "options-body-with-scrollbar.animation",
            track_texture = cfg.asset_root .. "scrollbar-track.png",
            track_animation = cfg.asset_root .. "scrollbar-track.animation",
            slice_scale = 2, texture = cfg.asset_root .. "menu1.png", x = 2, y = 20, z = 220, scale = 2,
            title_x = 17, title_y = 1, title_font = "THICK", title_scale = 1.5,
            row_x = 13, row_y = 16, row_font = "THICK", row_scale = 1.5, row_advance = 13,
            right_x = 96, right_font = "THICK", right_scale = 1.5,
            visible_rows = 8,
            cursor_texture = cfg.asset_root .. "cursor.png", cursor_x = 1, cursor_y_offset = -2, cursor_scale = 2,
            scroll_texture = cfg.asset_root .. "scroll.png", scroll_x = 131, scroll_top_y = 11, scroll_bottom_y = 106, scroll_h = 13, scroll_scale = 2,
        },
    },
}
-- Stock measured menus opt into vertical header compression only.
-- No horizontal/body compression unless the caller requests it. The separate
-- default allows slice_fit_y=false (or header_slice_fit_y=false) to restore
-- the old header geometry without fighting a theme-specific explicit value.
for _,def in pairs(MENU_TYPES) do
    def.layout.default_header_slice_fit_y=true
end
-- Both selection styles use the same plain dynamic layout as compact_menu.
for id,name in pairs({[6]="option_menu",[7]="settings_menu"}) do
    local L={}
    for k,v in pairs(MENU_TYPES[3].layout) do L[k]=v end
    L.visible_rows=5; L.anchor="bottom_right"; L.counter=false
    L.cursor_texture=nil; L.text_cursor=true; L.row_advance=10
    L.slice_scale=1.5; L.row_x=0
    MENU_TYPES[id]={name=name,selectable=true,vertical=true,layout=L}
end
return MENU_TYPES
end
