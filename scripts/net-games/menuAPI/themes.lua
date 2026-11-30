return function(cfg)
local MENU_TYPES = {
    [1] = {
        name = "scroll_list",
        selectable = true,
        vertical = true,
        layout = {
            texture = cfg.asset_root .. "menu1.png", x = 49, y = 17, z = 220, scale = 2,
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
            texture = cfg.asset_root .. "menu2.png", x = 49, y = 17, z = 220, scale = 2,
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
            texture = cfg.asset_root .. "menu2.png", x = 49, y = 17, z = 220, scale = 2,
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
            texture = cfg.asset_root .. "menu2.png", x = 49, y = 17, z = 220, scale = 2,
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
            profile_texture = cfg.asset_root .. "menu3.png", profile_x = 144, profile_y = 20, profile_z = 220, profile_scale = 2,
            mug_x = 4, mug_y = 13, mug_scale = 1,
            profile_title_x = 17, profile_title_y = 2, profile_title_font = "THICK_BLACK", profile_title_scale = 1.8,
            profile_text_x = 40, profile_text_y = 24, profile_text_advance = 10, profile_font = "THICK", profile_text_scale = 1.5,
            texture = cfg.asset_root .. "menu1.png", x = 2, y = 20, z = 220, scale = 2,
            title_x = 17, title_y = 1, title_font = "THICK", title_scale = 1.5,
            row_x = 13, row_y = 16, row_font = "THICK", row_scale = 1.5, row_advance = 13,
            right_x = 96, right_font = "THICK", right_scale = 1.5,
            visible_rows = 8,
            cursor_texture = cfg.asset_root .. "cursor.png", cursor_x = 1, cursor_y_offset = -2, cursor_scale = 2,
            scroll_texture = cfg.asset_root .. "scroll.png", scroll_x = 131, scroll_top_y = 11, scroll_bottom_y = 106, scroll_h = 13, scroll_scale = 2,
        },
    },
}
MENU_TYPES[6] = {name="option_menu", selectable=true, vertical=true, layout={visible_rows=5,z=220}}
MENU_TYPES[7] = {name="settings_menu", selectable=true, vertical=true, layout={visible_rows=5,z=220}}
return MENU_TYPES
end
