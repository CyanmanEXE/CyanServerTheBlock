-- scripts/net-games/menuAPI/main.lua
-- Reusable BN-style menu layer for net-games.
--
-- This is a creator-side rewrite inspired by the production MenuAPI used by
-- shadis_hp. It intentionally depends only on net-games/Displayer/Input and
-- does not contain pet, inventory, LMenu, or server-specific business logic.

require("scripts/net-games/main")

local Displayer = require("scripts/displayer/displayer")
local TextLayout = require("scripts/displayer/text-layout")
local FontSystem = require("scripts/displayer/font-system")
local InputSystem = require("scripts/player-interface/main") -- shared PlayerInterface API (input + control)
local UISafe = require("scripts/net-games/ui-safe")
local PlayerControl = InputSystem -- same interface; no second require

local MenuLog = require("scripts/net-games/logging").get("MENU")
local MenuAPI = {}
_G.MenuAPI = MenuAPI

local cfg = {
    open_sfx   = "/server/assets/net-games/sfx/screen_open.ogg",
    move_sfx   = "/server/assets/net-games/sfx/cursor_move.ogg",
    choose_sfx = "/server/assets/net-games/sfx/choose.ogg",
    cancel_sfx = "/server/assets/net-games/sfx/cancel.ogg",

    title_tint = { r = 18, g = 42, b = 100, color_mode = 2 },
    row_tint   = { r = 95, g = 100, b = 108, color_mode = 2 },
    right_tint = { r = 95, g = 100, b = 108, color_mode = 2 },
    disabled_tint = { r = 110, g = 110, b = 110, color_mode = 0, opacity = 150 },

    lock_input_by_default = true,
    input_settle_seconds = 0.20,
    release_ticks_to_arm = 2,
    asset_root = "/server/assets/ui/menuAPI/",
}
MenuAPI.config = cfg

local function tint_copy(src)
    local out = {}
    for k, v in pairs(src or {}) do out[k] = v end
    return out
end

MenuAPI.tint_palettes = {
    default = { title_tint = tint_copy(cfg.title_tint), row_tint = tint_copy(cfg.row_tint), right_tint = tint_copy(cfg.right_tint) },
    red = { title_tint = {r=120,g=20,b=24,color_mode=2}, row_tint={r=128,g=27,b=27,color_mode=2}, right_tint={r=120,g=50,b=50,color_mode=2} },
    blue = { title_tint = {r=18,g=42,b=100,color_mode=2}, row_tint={r=70,g=90,b=125,color_mode=2}, right_tint={r=65,g=85,b=120,color_mode=2} },
    green = { title_tint = {r=20,g=95,b=55,color_mode=2}, row_tint={r=65,g=105,b=75,color_mode=2}, right_tint={r=55,g=115,b=70,color_mode=2} },
    gold = { title_tint = {r=145,g=95,b=20,color_mode=2}, row_tint={r=115,g=95,b=55,color_mode=2}, right_tint={r=135,g=100,b=35,color_mode=2} },
    purple = { title_tint = {r=95,g=40,b=125,color_mode=2}, row_tint={r=95,g=80,b=115,color_mode=2}, right_tint={r=105,g=75,b=125,color_mode=2} },
    gray = { title_tint = {r=55,g=60,b=70,color_mode=2}, row_tint={r=95,g=100,b=108,color_mode=2}, right_tint={r=95,g=100,b=108,color_mode=2} },
}

function MenuAPI.get_palette(name)
    return MenuAPI.tint_palettes[tostring(name or "default"):lower()] or MenuAPI.tint_palettes.default
end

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
MenuAPI.menu_types = MENU_TYPES

local stacks = {}
local closing_all = {}
local next_id = 0

local function copy_table(src)
    local out = {}
    for k, v in pairs(src or {}) do
        if type(v) == "table" then out[k] = copy_table(v) else out[k] = v end
    end
    return out
end

local function merge(dst, src)
    for k, v in pairs(src or {}) do
        if type(v) == "table" and type(dst[k]) == "table" then merge(dst[k], v)
        else dst[k] = v end
    end
    return dst
end

local function resolve_type(value)
    if type(value) == "string" then
        local wanted = value:lower()
        for id, def in pairs(MENU_TYPES) do if def.name == wanted then return id end end
    end
    local id = math.floor(tonumber(value) or 1)
    return MENU_TYPES[id] and id or 1
end

local function stack_for(player_id, create)
    if create then stacks[player_id] = stacks[player_id] or {} end
    return stacks[player_id]
end

local function active(player_id)
    local stack = stacks[player_id]
    return stack and stack[#stack] or nil
end

-- Keep the documented keep_locked behavior without retaining an orphaned
-- UI session. The retained resource is a named PlayerControl engine capture.
local function retained_owner(pid)
    return "menuAPI:retained:"..tostring(pid)
end
local function retain_input(pid)
    local ok,err=pcall(PlayerControl.acquire_capture,pid,retained_owner(pid))
    if not ok then print("[MenuAPI] Could not retain native input lock: "..tostring(err)) end
    return ok
end
local function release_retained_input(pid)
    local ok,err=PlayerControl.release_capture(pid,retained_owner(pid))
    if not ok then print("[MenuAPI] Retained input release deferred: "..tostring(err)) end
    return ok
end

-- MenuAPI's stack mirrors PlayerControl's parent/child session stack.
-- Only an active session may poll or consume its button edges.
local DIRECTIONS = {"Up", "Down", "Left", "Right", "UpLeft", "UpRight", "DownLeft", "DownRight"}
local ACTIONS = {"Up", "Down", "Left", "Right", "UpLeft", "UpRight", "DownLeft", "DownRight", "Confirm", "Cancel"}
local function guard_input(st)
    st.release_ticks = {Confirm=0, Cancel=0}
    st.settle = math.max(0, tonumber(cfg.input_settle_seconds) or 0.20)
    st.control_session:guard_input(st.settle, ACTIONS)
end

local function fresh_press(st, ctrl, owner, action)
    local pressed = ctrl:is_action_pressed(action, owner)
    local count = st.release_ticks[action]
    local required = math.max(1, math.floor(tonumber(cfg.release_ticks_to_arm) or 2))
    -- A short tap can already be released (including the controller's
    -- synthetic non-direction release) before the tick polls its edge.
    if pressed then
        st.release_ticks[action] = 0
        return count >= required
    end
    if not ctrl:is_action_down(action, owner) then
        st.release_ticks[action] = math.min(required, count + 1)
    elseif count < required then
        st.release_ticks[action] = 0
    end
    return false
end

local function read_navigation(ctrl, owner)
    local direction = ctrl:get_active_direction(owner)
    local edge, repeat_edge = false, false
    for _, action in ipairs(DIRECTIONS) do
        local pressed = ctrl:is_action_pressed(action, owner)
        local repeated = ctrl:is_action_repeated(action, owner)
        if action == direction then edge, repeat_edge = pressed, repeated end
    end
    return direction, edge, repeat_edge
end

local function play_sfx(player_id, path)
    if not path or path == "" or not UISafe.safe_provide(player_id, path) then return end
    if Net.play_sound_for_player then pcall(Net.play_sound_for_player, player_id, path) end
end

local function normalize_rows(rows)
    local out = {}
    for i, row in ipairs(rows or {}) do
        if type(row) == "table" then
            local copy = copy_table(row)
            copy.id = copy.id or tostring(i)
            out[#out + 1] = copy
        else
            out[#out + 1] = { id = tostring(i), text = tostring(row) }
        end
    end
    return out
end

local function row_selectable(row)
    return type(row) ~= "table" or (row.selectable ~= false and row.enabled ~= false)
end

local function first_selectable(rows)
    for i, row in ipairs(rows or {}) do if row_selectable(row) then return i end end
    return #rows > 0 and 1 or 0
end

local function next_selectable(rows, start, direction)
    if #rows == 0 then return 0 end
    local i = math.max(1, math.min(#rows, start or 1))
    for _ = 1, #rows do
        i = i + direction
        if i < 1 then i = #rows elseif i > #rows then i = 1 end
        if row_selectable(rows[i]) then return i end
    end
    return start
end

local function ensure_visible(st)
    local total = #st.rows
    local visible = st.layout.visible_rows or 4
    if total == 0 then st.cursor, st.top_index = 0, 1; return end
    st.cursor = math.max(1, math.min(total, math.floor(tonumber(st.cursor) or 1)))
    local max_top = math.max(1, total - visible + 1)
    st.top_index = math.max(1, math.min(max_top, st.top_index or 1))
    if st.cursor < st.top_index then st.top_index = st.cursor
    elseif st.cursor > st.top_index + visible - 1 then st.top_index = st.cursor - visible + 1 end
end

local function sprite_key(st, key) return st.prefix .. "_" .. key end
local function text_key(st, key) return st.prefix .. "_text_" .. key end

-- Same stable-glyph strategy as the Liberation option menu. A render pass
-- declares its desired slots, updates only changed glyphs, then removes extras.
local function same_values(a, b)
    if not a or not b then return false end
    for k,v in pairs(a) do if b[k] ~= v then return false end end
    for k,v in pairs(b) do if a[k] ~= v then return false end end
    return true
end

local function draw_text(st, key, text, x, y, options)
    st.seen_text[key] = true
    local opts = options or {}
    local font = opts.font or "THICK"
    local scale = tonumber(opts.scale) or 2
    if scale <= 0 then scale = 2 end
    local style = {scale=scale, z=opts.z or 100, r=opts.r or 255,
        g=opts.g or 255, b=opts.b or 255, opacity=opts.opacity or 255,
        a=opts.a or 255, ro=opts.ro or 0, color_mode=opts.color_mode or 0}
    text = tostring(text or "")
    local slot = st.text_slots[key]
    if not slot then slot = {glyphs={}}; st.text_slots[key] = slot end
    if not slot.incomplete and slot.text == text and slot.x == x and slot.y == y
        and slot.font == font and same_values(slot.style, style) then return end
    local layout = TextLayout.layout(text, {x=x, y=y, font=font, scale=scale})
    local seen = {}
    local incomplete = false
    for _, glyph in ipairs(layout.flat_glyphs) do
        if glyph.page == 1 and FontSystem:getGlyphState(font, glyph.char) then
            local index = glyph.visible_index
            local id = text_key(st, key) .. "_" .. tostring(index)
            local props = copy_table(style)
            props.char, props.x, props.y = glyph.char, glyph.x, glyph.y
            local old = slot.glyphs[index]
            seen[index] = true
            if old and old.font ~= font then
                Displayer.Font.eraseGlyph(st.player_id, id)
                slot.glyphs[index] = nil; old = nil
            end
            if not old then
                local draw_opts = copy_table(style); draw_opts.instance_id = id
                -- Track attempted IDs before sending so partial failures can be cleaned.
                slot.glyphs[index] = {id=id, font=font, props=nil}
                if Displayer.Font.drawGlyph(st.player_id, font, glyph.char, glyph.x, glyph.y, draw_opts) == id then
                    slot.glyphs[index].props = props
                else
                    slot.glyphs[index] = nil; incomplete = true
                end
            elseif not same_values(old.props, props) then
                Displayer.Font.updateGlyph(st.player_id, id, copy_table(props))
                old.props = props
            end
        end
    end
    for index, old in pairs(slot.glyphs) do
        if not seen[index] then
            Displayer.Font.eraseGlyph(st.player_id, old.id)
            slot.glyphs[index] = nil
        end
    end
    slot.text, slot.x, slot.y, slot.font, slot.style = text, x, y, font, style
    slot.incomplete = incomplete
end

local function erase_text(st, key)
    local slot = st.text_slots[key]
    if not slot then return end
    for _, glyph in pairs(slot.glyphs) do
        pcall(Displayer.Font.eraseGlyph, st.player_id, glyph.id)
    end
    st.text_slots[key] = nil
end

local function draw_sprite(st, key, texture, options)
    st.seen_sprites[key] = true
    st.sprite_slots[key] = true
    if not UISafe.draw(st.player_id, sprite_key(st, key), texture, options) then
        -- A missing replacement asset must not leave an obsolete icon visible.
        UISafe.erase(st.player_id, sprite_key(st, key))
    end
end

local function tint_options(tint, extra)
    tint = tint or {}
    local opts = {
        font = "THICK", scale = 1.5, z = 225,
        r = tint.r or 255, g = tint.g or 255, b = tint.b or 255,
        opacity = tint.opacity or 255, a = tint.a or 255,
        color_mode = tint.color_mode or 0,
    }
    for k, v in pairs(extra or {}) do opts[k] = v end
    return opts
end

local function draw_background(st)
    local L = st.layout
    draw_sprite(st, "bg", L.texture, {
        anim_path = L.anim, anim_state = L.anim_state,
        x = L.x, y = L.y, z = L.z, scale = L.scale,
        r = st.bg_tint and st.bg_tint.r or 255,
        g = st.bg_tint and st.bg_tint.g or 255,
        b = st.bg_tint and st.bg_tint.b or 255,
        opacity = st.bg_tint and st.bg_tint.opacity or 255,
        color_mode = st.bg_tint and st.bg_tint.color_mode or 0,
    })
end

local function draw_title(st)
    local L = st.layout
    draw_text(st, "title", st.title or "Menu", L.x + (L.title_x or 0), L.y + (L.title_y or 0),
        tint_options(st.title_tint, { font=L.title_font, scale=L.title_scale, z=(L.z or 220)+5 }))
end

local function draw_rows(st)
    local L = st.layout
    local visible = L.visible_rows or 4
    for slot = 1, visible do
        local index = (st.top_index or 1) + slot - 1
        local row = st.rows[index]
        if row then
            local y = L.y + (L.row_y or 0) + (slot - 1) * (L.row_advance or 13)
            local text_x = L.x + (row.text_x or L.row_x or 0)
            if row.icon_texture then
                draw_sprite(st, "row_icon_" .. slot, row.icon_texture, {
                    anim_path = row.icon_anim, anim_state = row.icon_state,
                    x = L.x + (row.icon_x or L.row_icon_x or L.row_x or 0),
                    y = y + (row.icon_y_offset or L.row_icon_y_offset or 0),
                    z = row.icon_z or ((L.z or 220) + 7),
                    scale = row.icon_scale or L.row_icon_scale or 1,
                    r = row.icon_tint and row.icon_tint.r or 255,
                    g = row.icon_tint and row.icon_tint.g or 255,
                    b = row.icon_tint and row.icon_tint.b or 255,
                    opacity = row.icon_tint and row.icon_tint.opacity or 255,
                    color_mode = row.icon_tint and row.icon_tint.color_mode or 0,
                })
                text_x = L.x + (row.text_x or L.row_icon_text_x or L.row_x or 0)
            end

            local tint = row.tint or (row_selectable(row) and st.row_tint or cfg.disabled_tint)
            draw_text(st, "row_" .. slot, row.text or row.label or row.name or row.id or "", text_x, y,
                tint_options(tint, { font=row.font or L.row_font, scale=row.scale or L.row_scale, z=row.z or ((L.z or 220)+5) }))

            local right = row.right
            if right == nil then right = row.value end
            if right == nil then right = row.count end
            if right ~= nil and L.right_x then
                draw_text(st, "right_" .. slot, tostring(right), L.x + L.right_x, y,
                    tint_options(row.right_tint or st.right_tint, { font=row.right_font or L.right_font, scale=row.right_scale or L.right_scale, z=(L.z or 220)+5 }))
            end
        end
    end
end

local function draw_cursor(st)
    local L = st.layout
    if not L.cursor_texture or st.cursor <= 0 or not row_selectable(st.rows[st.cursor]) then
        return
    end
    local slot = st.cursor - st.top_index + 1
    if slot < 1 or slot > (L.visible_rows or 4) then return end
    draw_sprite(st, "cursor", L.cursor_texture, {
        anim_path = L.cursor_anim, anim_state = L.cursor_state,
        x = L.x + (L.cursor_x or 0),
        y = L.y + (L.row_y or 0) + (slot - 1) * (L.row_advance or 13) + (L.cursor_y_offset or 0),
        z = (L.z or 220) + 6, scale = L.cursor_scale or 2,
    })
end

local function draw_scroll(st)
    local L = st.layout
    if not L.scroll_texture or #st.rows <= (L.visible_rows or 4) then
        return
    end
    local visible = L.visible_rows or 4
    local max_top = math.max(1, #st.rows - visible + 1)
    local t = (st.top_index - 1) / math.max(1, max_top - 1)
    local top = L.scroll_top_y or 0
    local bottom = math.max(top, (L.scroll_bottom_y or top) - (L.scroll_h or 0))
    draw_sprite(st, "scroll", L.scroll_texture, {
        anim_path=L.scroll_anim, anim_state=L.scroll_state,
        x=L.x+(L.scroll_x or 0), y=L.y+top+(bottom-top)*t,
        z=(L.z or 220)+6, scale=L.scroll_scale or 2,
    })
end

local function draw_profile(st)
    local L, profile = st.layout, st.profile or {}
    if not L.profile_texture then return end
    draw_sprite(st, "profile_bg", L.profile_texture, {
        anim_path=L.profile_anim, anim_state=L.profile_state,
        x=L.profile_x, y=L.profile_y, z=L.profile_z or L.z, scale=L.profile_scale or 2,
    })

    if profile.mug_texture then
        draw_sprite(st, "profile_mug", profile.mug_texture, {
            anim_path=profile.mug_anim, anim_state=profile.mug_state or "UI",
            x=(L.profile_x or 0)+(profile.mug_x or L.mug_x or 0),
            y=(L.profile_y or 0)+(profile.mug_y or L.mug_y or 0),
            z=(L.profile_z or L.z or 220)+7,
            sx=profile.mug_sx or profile.mug_scale or L.mug_scale or 1,
            sy=profile.mug_sy or profile.mug_scale or L.mug_scale or 1,
        })
    end

    if profile.title then
        draw_text(st, "profile_title", profile.title,
            (L.profile_x or 0)+(L.profile_title_x or 0), (L.profile_y or 0)+(L.profile_title_y or 0),
            tint_options(profile.title_tint or st.title_tint, {font=profile.title_font or L.profile_title_font, scale=profile.title_scale or L.profile_title_scale, z=(L.profile_z or L.z or 220)+9}))
    end
    for i, line in ipairs(profile.lines or {}) do
        if i > 4 then break end
        draw_text(st, "profile_line_"..i, tostring(line),
            (L.profile_x or 0)+(profile.text_x or L.profile_text_x or 0),
            (L.profile_y or 0)+(profile.text_y or L.profile_text_y or 0)+(i-1)*(profile.text_advance or L.profile_text_advance or 10),
            tint_options((profile.line_tints and profile.line_tints[i]) or profile.tint or st.row_tint,
                {font=profile.font or L.profile_font, scale=profile.text_scale or L.profile_text_scale, z=(L.profile_z or L.z or 220)+8}))
    end
end

local function draw_confirm(st)
    local L = st.layout
    draw_background(st); draw_title(st)
    for i = 1, 3 do
        local line = st.lines and st.lines[i]
        if line then
            draw_text(st, "line_"..i, line, L.x+(L.line_x or 0), L.y+(L.line_y or 0)+(i-1)*(L.line_advance or 13),
                tint_options(st.row_tint, {font=L.line_font, scale=L.line_scale, z=(L.z or 220)+5}))
        end
    end
    local yes_tint = st.choice == 1 and st.title_tint or st.row_tint
    local no_tint = st.choice == 2 and st.title_tint or st.row_tint
    draw_text(st, "choice_yes", (st.choice==1 and "> " or "  ") .. (st.yes_text or "Yes"), L.x+(L.yes_x or 0), L.y+(L.choice_y or 0),
        tint_options(yes_tint, {font=L.line_font, scale=L.choice_scale, z=(L.z or 220)+5}))
    draw_text(st, "choice_no", (st.choice==2 and "> " or "  ") .. (st.no_text or "No"), L.x+(L.no_x or 0), L.y+(L.choice_y or 0),
        tint_options(no_tint, {font=L.line_font, scale=L.choice_scale, z=(L.z or 220)+5}))
end

local function full_draw(st)
    if st._disposed then return end
    st.seen_text, st.seen_sprites = {}, {}
    if st.type == 4 then
        draw_confirm(st)
    else
        if st.type == 5 then draw_profile(st) end
        draw_background(st); draw_title(st); ensure_visible(st)
        draw_rows(st); draw_cursor(st); draw_scroll(st)
    end
    for key in pairs(st.text_slots) do
        if not st.seen_text[key] then erase_text(st, key) end
    end
    for key in pairs(st.sprite_slots) do
        if not st.seen_sprites[key] then
            UISafe.erase(st.player_id, sprite_key(st, key))
            st.sprite_slots[key] = nil
        end
    end
    st.dirty = false
end

local function cleanup(st)
    if not st then return end
    for key in pairs(st.text_slots) do erase_text(st, key) end
    for key in pairs(st.sprite_slots) do
        pcall(UISafe.erase, st.player_id, sprite_key(st, key))
        st.sprite_slots[key] = nil
    end
end

local function move_selection(st, direction)
    if st.type == 4 then
        st.choice = st.choice == 1 and 2 or 1
        st.dirty = true; play_sfx(st.player_id, cfg.move_sfx); return true
    end
    if #st.rows == 0 then return false end
    local old_cursor = st.cursor
    st.cursor = next_selectable(st.rows, st.cursor, direction)
    ensure_visible(st)
    if st.cursor == old_cursor then return false end
    play_sfx(st.player_id, cfg.move_sfx)
    st.dirty = true
    if st.on_move then pcall(st.on_move, st.cursor, st.rows[st.cursor], st) end
    return true
end

local function confirm(st)
    if st.type == 4 then
        local value = st.choice == 1
        play_sfx(st.player_id, cfg.choose_sfx)
        if st.on_result then pcall(st.on_result, value, st) end
        if active(st.player_id) == st and st.close_on_select ~= false then MenuAPI.close(st.player_id, {reason="select"}) end
        return
    end
    local row = st.rows[st.cursor]
    if not row or not row_selectable(row) then return end
    play_sfx(st.player_id, cfg.choose_sfx)
    if row.on_select then pcall(row.on_select, row, st.cursor, st) end
    if active(st.player_id) ~= st then return end
    if st.on_select then pcall(st.on_select, row, st.cursor, st) end
    if active(st.player_id) == st and st.close_on_select == true then MenuAPI.close(st.player_id, {reason="select"}) end
end

local function handle_cancel(st)
    if st.on_cancel then
        local ok, handled = pcall(st.on_cancel, st)
        if ok and handled == true then return end
    end
    if active(st.player_id) ~= st then return end
    play_sfx(st.player_id, cfg.cancel_sfx)
    MenuAPI.close(st.player_id, { reason = "cancel" })
end

function MenuAPI.open(player_id, spec)
    if closing_all[player_id] then return nil, "menu stack is closing" end
    MenuLog:info_data("Menu open requested", {player_id = player_id, menu_type = spec and spec.type})
    spec = spec or {}
    local type_id = resolve_type(spec.type or spec.menu_type)
    local def = MENU_TYPES[type_id]
    local layout = merge(copy_table(def.layout), spec.layout or {})
    -- Common direct layout overrides are convenient for small callers.
    for _, key in ipairs({"texture","anim","anim_state","x","y","z","scale","visible_rows"}) do
        if spec[key] ~= nil then layout[key] = spec[key] end
    end

    next_id = next_id + 1
    local palette = MenuAPI.get_palette(spec.palette)
    local st = {
        player_id = player_id,
        text_slots = {}, sprite_slots = {},
        type = type_id,
        type_name = def.name,
        prefix = "menuapi_" .. tostring(player_id) .. "_" .. tostring(next_id),
        layout = layout,
        title = spec.title or "Menu",
        rows = normalize_rows(spec.rows),
        cursor = 1,
        top_index = 1,
        profile = copy_table(spec.profile),
        lines = copy_table(spec.lines),
        choice = (tonumber(spec.default_selection) == 2 or tostring(spec.default_selection):lower() == "no") and 2 or 1,
        yes_text = spec.yes_text,
        no_text = spec.no_text,
        title_tint = copy_table(spec.title_tint or palette.title_tint),
        row_tint = copy_table(spec.row_tint or palette.row_tint),
        right_tint = copy_table(spec.right_tint or palette.right_tint),
        bg_tint = copy_table(spec.bg_tint),
        on_select = spec.on_select,
        on_move = spec.on_move,
        on_cancel = spec.on_cancel,
        on_result = spec.on_result,
        on_close = spec.on_close,
        close_on_select = spec.close_on_select,
        lock_input = spec.lock_input ~= false and cfg.lock_input_by_default,
    }
    layout.visible_rows = math.max(1, math.floor(tonumber(layout.visible_rows) or 4))
    st.cursor = tonumber(spec.cursor) or first_selectable(st.rows)
    ensure_visible(st)

    local stack = stack_for(player_id, true)
    local previous=stack[#stack]
    local options={owner="menuAPI:"..tostring(next_id),profile="menu",
        capture=st.lock_input,handoff_free_camera=not previous}
    if previous then options.parent=previous.control_session
    elseif spec.parent_session then options.parent=spec.parent_session end
    local session,err=PlayerControl.begin(player_id,options)
    if not session then
        if #stack==0 then stacks[player_id]=nil end
        print("[MenuAPI] Could not open managed menu for "..tostring(player_id)..": "..tostring(err))
        return nil,err
    end
    st.control_session=session
    -- A new managed context has acquired focus/capture; any deliberately
    -- retained lock from an earlier MenuAPI close can now be released.
    if not previous then release_retained_input(player_id) end
    session:poll({}) -- Select destructive polling, not callback delivery.
    session:on_close(function()
        if st._disposed then return end
        st._disposed=true
        cleanup(st)
        local current=stacks[player_id]
        if current then
            for i=#current,1,-1 do
                if current[i]==st then table.remove(current,i);break end
            end
            if #current==0 then stacks[player_id]=nil end
        end
        if st.on_close then pcall(st.on_close,st.close_reason or "closed",st) end
    end)
    stack[#stack+1]=st
    if previous then cleanup(previous); previous.dirty = true; previous.focus_lost = true end
    session:on_suspend(function() st.focus_lost = true end)

    -- Ensure font assets exist even if MenuAPI was required after player_join.
    pcall(Displayer.Font.allocateAllFontsForPlayer,player_id)
    guard_input(st)
    local ok,draw_err=pcall(full_draw,st)
    if not ok then
        print("[MenuAPI] Draw failed: "..tostring(draw_err))
        session:close()
        return nil,draw_err
    end
    play_sfx(player_id,cfg.open_sfx)
    return st
end

MenuAPI.push = MenuAPI.open

function MenuAPI.close(player_id,opts)
    MenuLog:info_data("Menu close requested", {player_id = player_id})
    opts=opts or {}
    local st=active(player_id)
    if not st then return false end
    st.close_reason=opts.reason or "closed"
    local is_root=not st.control_session.parent
    if is_root and st.lock_input and opts.keep_locked==true then
        retain_input(player_id)
    end
    local ok=st.control_session:close()
    if not active(player_id) and opts.keep_locked~=true then
        release_retained_input(player_id)
    end
    -- PlayerControl handles focus return and prevents stale button edges.
    return ok
end

function MenuAPI.close_all(player_id,opts)
    opts=opts or {}
    if closing_all[player_id] then return end
    closing_all[player_id] = true
    -- Close in reverse order so child callbacks cannot re-open the parent.
    if opts.keep_locked==true and active(player_id) then
        -- Acquire before menu-session teardown to avoid transient native input.
        retain_input(player_id)
    end
    while active(player_id) do
        local st=active(player_id)
        st.close_reason=opts.reason or "close_all"
        if not st.control_session then break end
        st.control_session:close()
        if active(player_id)==st then break end
    end
    if opts.keep_locked~=true then release_retained_input(player_id) end
    closing_all[player_id] = nil
end

function MenuAPI.is_open(player_id) return active(player_id) ~= nil end
function MenuAPI.get_state(player_id) return active(player_id) end
function MenuAPI.get_stack(player_id) return stack_for(player_id, false) end

function MenuAPI.refresh(player_id)
    local st = active(player_id)
    if not st then return false end
    st.dirty = true
    return true
end

function MenuAPI.set_rows(player_id, rows, preserve_selection)
    local st = active(player_id)
    if not st then return false end
    local old_id = st.rows[st.cursor] and st.rows[st.cursor].id
    st.rows = normalize_rows(rows)
    st.cursor = first_selectable(st.rows)
    if preserve_selection and old_id then
        for i, row in ipairs(st.rows) do if row.id == old_id and row_selectable(row) then st.cursor=i; break end end
    end
    if not preserve_selection then st.top_index = 1 end
    ensure_visible(st)
    st.dirty = true
    return true
end

function MenuAPI.set_profile(player_id, profile)
    local st = active(player_id)
    if not st or st.type ~= 5 then return false end
    st.profile = copy_table(profile)
    st.dirty = true
    return true
end

function MenuAPI.set_title(player_id, title)
    local st = active(player_id); if not st then return false end
    local value = tostring(title or "")
    if st.title ~= value then st.title = value; st.dirty = true end
    return true
end

function MenuAPI.handle_cancel(player_id)
    local st = active(player_id); if not st then return false end
    handle_cancel(st); return true
end

-- Poll the canonical per-player InputController.
-- virtual_input and repeat timing are handled by player-interface/input/api.lua.
Net:on("tick", function(event)
    -- Snapshot the current top menus: callbacks can close or push another menu.
    local snapshot = {}
    for player_id, stack in pairs(stacks) do snapshot[player_id] = stack[#stack] end
    for player_id, st in pairs(snapshot) do
        if active(player_id) == st and not st._disposed then
            if Net.is_player and not Net.is_player(player_id) then
                MenuAPI.close_all(player_id, {reason="disconnect"})
            else
                local ctrl, owner = st.control_session:input()
                if not ctrl then
                    st.focus_lost = true
                else
                    if st.focus_lost then st.focus_lost = false; guard_input(st) end
                    if st.settle > 0 then
                        st.settle = math.max(0, st.settle - math.max(0, tonumber(event.delta_time) or 0))
                        if st.settle == 0 then
                            st.control_session:guard_input(0, ACTIONS)
                        end
                    else
                        local cancel = fresh_press(st, ctrl, owner, "Cancel")
                        local accept = fresh_press(st, ctrl, owner, "Confirm")
                        local direction, pressed, repeated = read_navigation(ctrl, owner)
                        -- Consume every edge even if a higher-priority action wins.
                        if cancel then handle_cancel(st)
                        elseif accept and MENU_TYPES[st.type].selectable then confirm(st)
                        elseif st.type == 4 then
                            if pressed and (direction == "Left" or direction == "Right") then move_selection(st, 1) end
                        elseif MENU_TYPES[st.type].vertical and (pressed or repeated) then
                            if direction == "Up" or direction == "UpLeft" or direction == "UpRight" then move_selection(st, -1)
                            elseif direction == "Down" or direction == "DownLeft" or direction == "DownRight" then move_selection(st, 1) end
                        end
                    end
                    -- A callback may have closed/replaced the menu. Only the
                    -- still-current instance may send its coalesced visual update.
                    if active(player_id) == st and not st._disposed and st.dirty then
                        local ok, err = pcall(full_draw, st)
                        if not ok then
                            print("[MenuAPI] Refresh failed: " .. tostring(err))
                            MenuAPI.close(player_id, {reason="draw_error"})
                        end
                    end
                end
            end
        end
    end
end)

Net:on("player_area_transfer", function(event)
    if event and event.player_id then MenuAPI.close_all(event.player_id, {reason="area_changed"}) end
end)

Net:on("player_disconnect",function(event)
    if event and event.player_id then MenuAPI.close_all(event.player_id,{reason="disconnect"}) end
end)

return MenuAPI
