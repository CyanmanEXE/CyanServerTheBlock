-- scripts/net-games/menuAPI/main.lua
-- Reusable BN-style menu layer for net-games.
--
-- This is a creator-side rewrite inspired by the production MenuAPI used by
-- shadis_hp. It intentionally depends only on net-games/Displayer/Input and
-- does not contain pet, inventory, LMenu, or server-specific business logic.

require("scripts/net-games/main")

local Displayer = require("scripts/displayer/displayer")
local InputSystem = require("scripts/player-interface/main") -- shared PlayerInterface API (input + control)
local UISafe = require("scripts/net-games/ui-safe")
local PlayerControl = InputSystem -- same interface; no second require

local MenuLog = require("scripts/net-games/logging").get("MENU")
local Cells=require("scripts/net-games/menuAPI/cells")
local MenuAPI = {}
MenuAPI.visual_scope=require("scripts/net-games/visual_scope").new
MenuAPI.cell_rows=Cells.rows
MenuAPI.focused_cell=Cells.focus
local Targets=require("scripts/net-games/menuAPI/targets")
function MenuAPI.open_targets(pid,spec)
    return Targets.open(MenuAPI,pid,spec)
end
MenuAPI.selector = require("scripts/net-games/menuAPI/selector").open
local Settings = require("scripts/net-games/menuAPI/settings")
function MenuAPI.open_settings(player_id,spec,done)
    return Settings.open(MenuAPI,player_id,spec,done)
end
_G.MenuAPI = MenuAPI

local cfg = {
    open_sfx   = "/server/assets/net-games/sfx/screen_open.ogg",
    move_sfx   = "/server/assets/net-games/sfx/cursor_move.ogg",
    choose_sfx = "/server/assets/net-games/sfx/choose.ogg",
    cancel_sfx = "/server/assets/net-games/sfx/cancel.ogg",

    title_tint = { r = 18, g = 42, b = 100, color_mode = 2 },
    row_tint   = { r = 95, g = 100, b = 108, color_mode = 2 },
    right_tint = { r = 95, g = 100, b = 108, color_mode = 2 },
    -- Default highlight palette for selected rows and action-status icons.
    highlight_tint = { r = 35, g = 90, b = 180, color_mode = 2 },
    disabled_tint = { r = 110, g = 110, b = 110, color_mode = 0, opacity = 150 },

    lock_input_by_default = true,
    input_settle_seconds = 0.20,
    release_ticks_to_arm = 2, -- fallback only for controllers without physical history
    settings_first_repeat_seconds = 0.42,
    settings_repeat_seconds = 0.16,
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

local MENU_TYPES = require("scripts/net-games/menuAPI/themes")(cfg)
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
local View = require("scripts/net-games/menuAPI/live")
local Input = require("scripts/net-games/menuAPI/input")
local function guard_input(st) return Input.guard(st, cfg) end

local function play_sfx(player_id, path)
    if not path or path == "" or not UISafe.safe_provide(player_id, path) then return end
    if Net.play_sound_for_player then pcall(Net.play_sound_for_player, player_id, path) end
end

local Rows = require("scripts/net-games/menuAPI/rows")
local normalize_rows, row_selectable, first_selectable, next_selectable, ensure_visible =
    Rows.normalize, Rows.selectable, Rows.first, Rows.next, Rows.ensure_visible

local Renderer = require("scripts/net-games/menuAPI/renderer")(cfg)
local function full_draw(st)
    if st.catalog then
        st.dirty=false
        return st.catalog:sync(st)
    end
    return Renderer.draw(st)
end
-- Optional owner-scoped L prompt. A row can omit the hint to suppress it.
local function update_hint(st,dt)
    if not st.shoulder_hint then return end
    local row=Cells.focus(st)
    local text=row and row_selectable(row) and row.shoulder_l_hint
    if text then st.shoulder_hint:update(text,dt)
    elseif st.shoulder_hint.text then st.shoulder_hint:hide() end
end
local function cleanup(st)
    if st.shoulder_hint then st.shoulder_hint:hide() end
    if st.catalog then return st.catalog:clear(st) end
    return Renderer.cleanup(st)
end

-- Dialogue-backed catalog. No payment, inventory or camera policy lives here.
function MenuAPI.open_catalog(pid,opts)
    local spec={} -- shallow copy preserves UI callbacks and sessions
    for k,v in pairs(opts) do spec[k]=v end
    spec.catalog=spec.catalog or {}
    spec.options={}
    for i,v in ipairs(opts.options or opts.items or {}) do
        local row=type(v)=="table" and copy_table(v) or {text=tostring(v)}
        row.text=row.text or row.name or row[1] or ("Item "..i)
        if row.price~=nil or row.shop_price~=nil then
            row.shop_price=row.shop_price or row.price
            row.shop_name=row.shop_name or row.text
        end
        spec.options[i]=row
    end
    return require("scripts/net-games/dialogue/prompt_vertical").menu(pid,spec)
end
-- Centered modal screens can cover a nested popup's retained ancestors.
-- Retire every underlying render layer, without closing its input session or
-- changing its cursor, rows, or scroll state.
local function hide_ancestor_layers(stack)
    for i=1,#stack-1 do
        local parent=stack[i]
        cleanup(parent)
        parent.dirty=true
        parent.hidden_by_modal=true
    end
end

-- Restore only retained ancestor layers that are meant to be visible
-- behind the current child. The active screen follows the ordinary draw
-- path below; hidden/suspended ancestors never receive input.
local function restore_ancestor_layers(player_id, top)
    local stack=stack_for(player_id,false)
    if not stack or stack[#stack]~=top or closing_all[player_id] then return true end
    local blocked=top.hide_ancestors
    local restore={}
    top.hidden_by_modal=nil
    for i=#stack-1,1,-1 do
        local parent=stack[i]
        if not blocked and parent.hidden_by_modal and not parent.hide_on_suspend and not parent._disposed then
            restore[#restore+1]=parent
        end
        blocked=blocked or parent.hide_ancestors
    end
    -- Draw the formerly hidden backgrounds bottom-to-top before drawing
    -- and polling the resumed screen. This is a one-time restoration.
    for i=#restore,1,-1 do
        local parent=restore[i]
        local ok,err=pcall(full_draw,parent)
        if not ok then
            print("[MenuAPI] Ancestor redraw failed: "..tostring(err))
            return false
        end
        if not parent.dirty then parent.hidden_by_modal=nil end
    end
    return true
end
local Dynamic = require("scripts/net-games/menuAPI/layouts/dynamic")
local PanelFit = require('scripts/net-games/menuAPI/layouts/slice_fit')
local function invoke(fn, ...)
    if not fn then return true end
    local ok, result = pcall(fn, ...)
    if not ok then print("[MenuAPI] Callback failed: "..tostring(result)) end
    return ok, result
end

-- PlayerControl forbids opening a new session from inside its close callbacks.
-- Retire resources immediately, but notify callers only after that teardown.
local pending_close = {}
local function notify_close(st)
    if not pending_close[st] then return end
    pending_close[st]=nil
    invoke(st.on_close,st.close_reason or "closed",st)
end
local function flush_close(player_id)
    local snapshot={}
    for st in pairs(pending_close) do
        if not player_id or st.player_id==player_id then snapshot[#snapshot+1]=st end
    end
    for _,st in ipairs(snapshot) do notify_close(st) end
end

local function move_selection(st, direction)
    if st.type == 4 then
        st.choice = st.choice == 1 and 2 or 1
        st.dirty = true; if not st.silent then play_sfx(st.player_id, cfg.move_sfx) end; return true
    end
    if #st.rows == 0 then return false end
    local old_cursor,old_top = st.cursor,st.top_index
    if st.scroll_navigation=="browse" then Rows.browse(st,direction)
    else st.cursor = next_selectable(st.rows, st.cursor, direction); ensure_visible(st) end
    if st.cursor == old_cursor and st.top_index==old_top then return false end
    if not st.silent then play_sfx(st.player_id, cfg.move_sfx) end
    st.dirty = true
    if st.cursor~=old_cursor then
        st.profile_offset = 1
        if st.cursor>0 and st.on_move then invoke(st.on_move, st.cursor, Cells.focus(st), st) end
    end
    if st.top_index~=old_top and active(st.player_id)==st then
        invoke(st.on_scroll,st.top_index,st)
    end
    return true
end

local function navigate_vertical(st,direction)
    if st.on_vertical then
        local row=st.rows[st.cursor]
        local ok,handled=invoke(st.on_vertical,row,st.cursor,direction,st)
        if active(st.player_id)~=st then return end
        if not ok or handled==true then st.dirty=true;return end
    end
    move_selection(st,direction)
end

local handle_cancel
local function confirm(st)
    if st.view.build then
        local before=Cells.focus(st)
        if not st.view:refresh() then return end
        local after=Cells.focus(st)
        if not before or not after or before.id~=after.id then return end
    end
    if st.type == 4 then
        local value = st.choice == 1
        if not st.silent then play_sfx(st.player_id, cfg.choose_sfx) end
        if st.on_result then local ok=invoke(st.on_result, value, st); if not ok then return end end
        if active(st.player_id) == st and st.close_on_select ~= false then MenuAPI.close(st.player_id, {reason="select"}) end
        return
    end
    local row = Cells.focus(st)
    if not row or not row_selectable(row) then return end
    if row._auto_cancel then handle_cancel(st); return end
    if st.on_confirm then
        local ok, handled = invoke(st.on_confirm, row, st.cursor, st)
        if active(st.player_id) ~= st then return end
        if not ok or handled == true then st.dirty=true; return end
    end
    if row.adjust then
        if row.adjust.kind == "toggle" then Rows.adjust(row, 1); st.dirty=true; invoke(row.on_change,row.value,row,st) end
        return
    end
    if not st.silent then play_sfx(st.player_id, cfg.choose_sfx) end
    if row.on_select then local ok,handled=invoke(row.on_select, row, st.cursor, st); if not ok or ((st.sliced or st.await_selection) and handled==true) then return end end
    if active(st.player_id) ~= st then return end
    if st.on_select then local ok,handled=invoke(st.on_select, row, st.cursor, st); if not ok or ((st.sliced or st.await_selection) and handled==true) then return end end
    if active(st.player_id) == st and st.close_on_select == true then MenuAPI.close(st.player_id, {reason="select"}) end
end

handle_cancel = function(st)
    if st.on_cancel then
        local ok, handled = invoke(st.on_cancel, st)
        if not ok or handled == true then return end
    end
    if active(st.player_id) ~= st then return end
    if not st.silent then play_sfx(st.player_id, cfg.cancel_sfx) end
    MenuAPI.close(st.player_id, { reason = "cancel" })
end

function MenuAPI.open(player_id, spec)
    if closing_all[player_id] then return nil, "menu stack is closing" end
    MenuLog:info_data("Menu open requested", {player_id = player_id, menu_type = spec and spec.type})
    spec = spec or {}
    local type_id = resolve_type(spec.type or spec.menu_type)
    local def = MENU_TYPES[type_id]
    local inline_profile = type_id==5 and spec.profile_layout=="inline"
    if inline_profile and (spec.texture or (spec.layout and spec.layout.texture)) then
        return nil,"inline profile requires dynamic panels"
    end
    local layout = merge(copy_table(def.layout), spec.layout or {})
    -- Common direct layout overrides are convenient for small callers.
    for _, key in ipairs({"texture","anim","anim_state","x","y","z","scale","visible_rows"}) do
        if spec[key] ~= nil then layout[key] = spec[key] end
    end

    next_id = next_id + 1
    local palette = MenuAPI.get_palette(spec.palette)
    local st = {
        player_id = player_id,
        catalog = spec._catalog,
        text_slots = {}, sprite_slots = {},
        replace_changed_glyphs = spec.replace_changed_glyphs == true,
        type = type_id,
        inline_profile = inline_profile,
        sliced = type_id >= 6 or spec.theme == "liberation",
        slice_config = {},
        on_horizontal = spec.on_horizontal,
        on_shoulder_l = spec.on_shoulder_l,
        on_vertical = spec.on_vertical,
        scroll_navigation = def.vertical and (spec.scroll_navigation or layout.scroll_navigation)=="browse" and "browse" or "selectable",
        scrollbar_rows = (spec.scrollbar_rows or layout.scrollbar_rows)=="selectable" and "selectable" or "all",
        on_scroll = spec.on_scroll,
        input_policy = spec.input_policy,
        vertical_navigation_priority = spec.vertical_navigation_priority == true or spec.input_policy == "settings",
        on_confirm = spec.on_confirm,
        hide_on_suspend = spec.hide_on_suspend ~= false,
        hide_ancestors = spec.hide_ancestors == true,
        silent = spec.silent == true,
        await_selection = spec.await_selection == true,
        auto_cancel = spec.auto_cancel == true,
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
    if spec.highlight_tint==false then st.highlight_tint=false
    else st.highlight_tint=copy_table(spec.highlight_tint or palette.highlight_tint or cfg.highlight_tint) end
    local position=spec.scrollbar_position or layout.scrollbar_position
    st.scrollbar_position=position=="viewport" and "viewport" or position=="cursor" and "cursor"
        or (st.scroll_navigation=="browse" and "viewport" or "cursor")
    local thumb=spec.scrollbar_thumb or layout.scrollbar_thumb
    -- Browse changes the scroll position calculation, not the artwork.
    -- Keep the native thumb proportions unless explicitly requested otherwise.
    st.scrollbar_thumb=thumb=="proportional" and "proportional" or "fixed"
    for k,v in pairs(spec.slice_config or {}) do st.slice_config[k]=v end
    -- Common dynamic layout options. Legacy slice_config uses physical x/y;
    -- normal layout and top-level coordinates remain virtual pixels.
    for _,k in ipairs({"anchor","centered","mugshot","width_samples","counter","text_scale","aligned_values","scrollbar","title_tint","row_tint"}) do
        if spec[k]~=nil and st.slice_config[k]==nil then st.slice_config[k]=spec[k] end
    end
    local C=st.slice_config
    -- All three configuration entry points preserve explicit false overrides.
    for _,k in ipairs(PanelFit.keys) do
        if spec[k]~=nil and C[k]==nil then C[k]=spec[k] end
        if C[k]~=nil then layout[k]=C[k] end
    end
    if spec.theme=="liberation" and type_id<6 then
        layout.anchor=layout.anchor or "bottom_right"
    end
    -- The scrollbar already indicates position. Header counts are
    -- caller-authored unless a developer explicitly opts into a row counter.
    for _,k in ipairs({"anchor","centered","mugshot","counter","text_scale","width_samples","scrollbar","header_texture","header_animation","body_texture","body_animation","slice_scale"}) do
        if C[k]~=nil then layout[k]=C[k] end
    end
    if C.x~=nil then layout.x=tonumber(C.x) and tonumber(C.x)/2 or layout.x; layout.explicit_x=true end
    if C.y~=nil then layout.y=tonumber(C.y) and tonumber(C.y)/2 or layout.y; layout.explicit_y=true end
    if spec.x~=nil or (spec.layout and spec.layout.x~=nil) then layout.explicit_x=true end
    if spec.y~=nil or (spec.layout and spec.layout.y~=nil) then layout.explicit_y=true end
    if layout.text_scale then
        layout.title_scale=layout.text_scale; layout.row_scale=layout.text_scale; layout.right_scale=layout.text_scale
        layout.line_scale=layout.text_scale; layout.choice_scale=layout.text_scale
    end
    if C.title_tint then st.title_tint=copy_table(C.title_tint) end
    if C.row_tint then st.row_tint=copy_table(C.row_tint) end
    if spec.auto_cancel then Rows.append_cancel(st.rows) end
    layout.visible_rows = math.max(1, math.floor(tonumber(layout.visible_rows) or 4))
    -- Fixed backgrounds keep their authored artwork. Dynamic vertical menus
    -- decide track visibility after measuring the viewport, on every draw.
    local fixed=spec.texture or (spec.layout and spec.layout.texture)
    local dynamic=not fixed and (inline_profile or layout.scroll_panels==true or layout.plain_panels==true)
    st.scrollbar_capable=dynamic and def.vertical==true
    st.scrollbar_enabled=st.scrollbar_capable and layout.scrollbar~=false
    st.scrollable=false
    st.plain_panels=dynamic
    if dynamic then
        -- Preserve custom panel assets and profile artwork. Stock options
        -- panels have matching plain and scrollbar atlas variants.
        st.auto_panel_assets={}
        for _,name in ipairs({"header","body"}) do
            for key,ext in pairs({texture=".png",animation=".animation"}) do
                local k=name.."_"..key
                if C[k]==nil and not (spec.layout and spec.layout[k]~=nil) then
                    local base=cfg.asset_root.."options-"..name
                    layout[k]=inline_profile and layout["profile_"..k] or base..ext
                    if not inline_profile then
                        st.auto_panel_assets[k]={plain=base..ext,scroll=base.."-with-scrollbar"..ext}
                    end
                end
            end
        end
        if st.scrollbar_enabled then
            layout.track_texture=layout.track_texture or cfg.asset_root.."scrollbar-track.png"
            layout.track_animation=layout.track_animation or cfg.asset_root.."scrollbar-track.animation"
            layout.scroll_texture=layout.scroll_texture or cfg.asset_root.."scroll.png"
        else layout.scroll_texture=nil end
        Dynamic.prepare(st)
    end
    if st.on_shoulder_l and spec.shoulder_l_hint then
        st.shoulder_hint=require("scripts/net-games/menuAPI/pulse_hint").new(player_id,spec.shoulder_l_hint)
    end
    Rows.initial(st,spec.cursor)
    -- Caller-owned, interaction-scoped selection memory. Never retain a
    -- process-wide map of player selections or resurrect a prior menu session.
    if def.vertical and type(spec.selection_memory)=="table" then
        st.selection_memory=spec.selection_memory
        local saved=st.selection_memory.bookmark
        if st.selection_memory.player_id==player_id and type(saved)=="table" then
            Rows.restore(st,saved)
            -- Dynamic menus may fit fewer rows than requested; restore again
            -- once the renderer has measured the actual viewport.
            st._selection_restore=saved
        end
    end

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
    st.view=View.new(MenuAPI,st,spec)
    -- A new managed context has acquired focus/capture; any deliberately
    -- retained lock from an earlier MenuAPI close can now be released.
    if not previous then release_retained_input(player_id) end
    session:poll({}) -- Select destructive polling, not callback delivery.
    session:on_close(function(closed_session)
        if st._disposed then return end
        st._disposed=true
        st.close_reason=st.close_reason or (closed_session and closed_session.close_reason)
        local reason=st.close_reason
        if st.selection_memory and (reason=="select" or reason=="cancel" or reason=="closed") then
            st.selection_memory.player_id=player_id
            st.selection_memory.bookmark=Rows.capture(st)
        end
        -- A renderer failure must not strand the logical stack or its resources.
        local cleaned,why=pcall(cleanup,st)
        if not cleaned then print("[MenuAPI] renderer cleanup failed: "..tostring(why)) end
        local current=stacks[player_id]
        if current then
            for i=#current,1,-1 do
                if current[i]==st then table.remove(current,i);break end
            end
            if #current==0 then stacks[player_id]=nil end
        end
        st.view:dispose()
        if st.on_close then pending_close[st]=true end
    end)
    stack[#stack+1]=st
    if previous then
        if st.hide_ancestors then
            hide_ancestor_layers(stack)
        elseif previous.hide_on_suspend then
            cleanup(previous); previous.dirty = true
        end
        previous.focus_lost = true
    end
    session:on_suspend(function()
        st.focus_lost = true
        if st.shoulder_hint then st.shoulder_hint:hide() end
        if st.hide_on_suspend then cleanup(st); st.dirty=true end
    end)
    session:on_resume(function()
        st.view:invalidate()
        -- Snapshot the focus handoff now, not on the next server tick.
        -- A genuine release/re-press between those ticks is new input.
        if st.focus_lost and not st._disposed then
            st.focus_lost = not guard_input(st)
        end
    end)

    -- Ensure font assets exist even if MenuAPI was required after player_join.
    pcall(Displayer.Font.allocateAllFontsForPlayer,player_id)
    guard_input(st)
    local ok,draw_err=pcall(full_draw,st)
    if not ok then
        print("[MenuAPI] Draw failed: "..tostring(draw_err))
        st.close_reason="draw_error"
        session:close()
        notify_close(st)
        return nil,draw_err
    end
    if not st.silent then play_sfx(player_id,cfg.open_sfx) end
    return st
end

-- Builders are synchronous. Optional prebuilt rows avoid a second initial
-- read when an adapter derives its layout from the same data.
function MenuAPI.live(pid,spec)
    local initial={}
    for k,v in pairs(spec) do initial[k]=v end
    assert(type(initial.build_rows)=="function","live menus require build_rows")
    initial.type=initial.type or initial.menu_type or "option_menu"
    if initial.is_valid then
        local ok,valid=pcall(initial.is_valid)
        if not ok then return nil,valid end
        if not valid then return nil,"scope_changed" end
    end
    if not initial.rows then
        local ok,rows,title=pcall(initial.build_rows)
        if not ok then return nil,rows end
        if not rows then return nil,"scope_changed" end
        initial.rows=rows
        initial.title=title or (type(rows)=="table" and rows.title) or initial.title
    end
    if type(initial.rows)~="table" then return nil,"expected live rows" end
    initial.visible_rows=initial.visible_rows or initial.rows.visible_rows
    return MenuAPI.open(pid,initial)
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
    notify_close(st)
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
    flush_close(player_id)
    closing_all[player_id] = nil
end

function MenuAPI.is_open(player_id) return active(player_id) ~= nil end
function MenuAPI.get_state(player_id) return active(player_id) end
function MenuAPI.get_stack(player_id) return stack_for(player_id, false) end

-- Re-arm an already visible menu after an externally published rules change.
-- An optional expected state prevents guarding an unrelated newer menu.
function MenuAPI.guard_inputs(player_id,expected)
    local st=active(player_id)
    if not st or (expected and st~=expected) then return false end
    return guard_input(st)
end

function MenuAPI.refresh(player_id)
    local st = active(player_id)
    if not st then return false end
    st.dirty = true
    return true
end

function MenuAPI.set_rows(player_id, rows, preserve_selection)
    local st = active(player_id)
    if not st then return false end
    local _,column=Cells.focus(st)
    local bookmark = preserve_selection and (st.selection_memory or column) and Rows.capture(st)
    if not preserve_selection then st.cell_column=nil end
    local old_id = st.rows[st.cursor] and st.rows[st.cursor].id
    local top_id = st.rows[st.top_index] and st.rows[st.top_index].id
    st.rows = normalize_rows(rows)
    if st.auto_cancel then Rows.append_cancel(st.rows) end
    st._selection_restore=nil
    if not preserve_selection then Rows.initial(st)
    elseif bookmark then
        Rows.restore(st,bookmark)
    elseif st.scroll_navigation=="browse" then
        -- Preserve where a reader was looking even if there was no cursor.
        st.cursor=0
        for i,row in ipairs(st.rows) do
            if row.id==top_id then st.top_index=i;break end
        end
        for i,row in ipairs(st.rows) do
            if row.id==old_id and row_selectable(row) then st.cursor=i;break end
        end
        ensure_visible(st)
    else
        st.cursor=first_selectable(st.rows)
        if old_id then
            for i,row in ipairs(st.rows) do if row.id==old_id and row_selectable(row) then st.cursor=i;break end end
        end
        ensure_visible(st)
    end
    st.dirty = true
    return true
end

-- Explicit viewport movement for a browse menu, without activating rows.
function MenuAPI.scroll_rows(player_id,delta)
    local st=active(player_id)
    if not st or not Rows.scroll(st,delta) then return false end
    st.dirty=true
    invoke(st.on_scroll,st.top_index,st)
    return true
end

function MenuAPI.set_profile(player_id, profile)
    local st = active(player_id)
    if not st or st.type ~= 5 then return false end
    st.profile = copy_table(profile)
    st.profile_offset = 1
    st.dirty = true
    return true
end

-- Scroll the detail viewport independently from the selected list row.
function MenuAPI.scroll_profile(player_id, delta)
    local st=active(player_id)
    if not st or st.type~=5 or st.inline_profile or not st.profile_geometry then return false end
    local max_offset=st.profile_geometry.max_offset or 1
    local old=st.profile_offset or 1
    local next_offset=math.max(1,math.min(max_offset,old+math.floor(tonumber(delta) or 0)))
    if old==next_offset then return false end
    st.profile_offset=next_offset; st.dirty=true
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
    Renderer.retry()
    if UISafe.retry_menu_cleanup then UISafe.retry_menu_cleanup() end
    flush_close()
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
                    if not st.focus_lost and st.hide_on_suspend then cleanup(st); st.dirty=true end
                    st.focus_lost = true
                elseif st.catalog and not st.catalog:ready() then
                    -- The textbox owns advance presses until its last page.
                    -- Leave the list asleep during opening, confirmation and exit.
                    st.focus_lost=true
                elseif not st.view:tick(event.delta_time) then
                    -- Refresh closed the view or transferred focus.
                elseif not restore_ancestor_layers(player_id,st) then
                    MenuAPI.close_all(player_id,{reason="draw_error"})
                else
                    if st.focus_lost then st.focus_lost = false; guard_input(st) end
                    local cancel, accept, direction, pressed, repeated, shoulder =
                        Input.step(st, ctrl, owner, cfg, event.delta_time)
                    if cancel ~= nil then
                        -- Consume every edge even if a higher-priority action wins.
                        local vertical = direction == "Up" or direction == "UpLeft" or direction == "UpRight"
                            or direction == "Down" or direction == "DownLeft" or direction == "DownRight"
                        local current_row=st.rows[st.cursor]
                        local grid=current_row and current_row.cells and row_selectable(current_row)
                        if grid and (direction=="Left" or direction=="Right") and (pressed or repeated) then
                            local delta=direction=="Left" and -1 or 1
                            Input.navigation_guard(st,ctrl,owner,{Left=true,Right=true})
                            if Cells.move(st,delta) then
                                st.dirty=true
                                if not st.silent then play_sfx(player_id,cfg.move_sfx) end
                                invoke(st.on_move,st.cursor,Cells.focus(st),st)
                            end
                        elseif (grid or st.vertical_navigation_priority) and MENU_TYPES[st.type].vertical and vertical and (pressed or repeated) then
                            Input.navigation_guard(st, ctrl, owner, {Up=true, Down=true, UpLeft=true, UpRight=true, DownLeft=true, DownRight=true})
                            navigate_vertical(st, (direction == "Up" or direction == "UpLeft" or direction == "UpRight") and -1 or 1)
                        elseif cancel then handle_cancel(st)
                        elseif shoulder and st.on_shoulder_l then
                            local row=Cells.focus(st)
                            if row and row_selectable(row) then invoke(st.on_shoulder_l,row,st.cursor,st) end
                        elseif accept and MENU_TYPES[st.type].selectable then confirm(st)
                        elseif st.type == 4 then
                            if pressed and (direction == "Left" or direction == "Right") then move_selection(st, 1) end
                        elseif MENU_TYPES[st.type].vertical and (pressed or repeated) then
                            if direction == "Left" or direction == "Right" then
                                local delta = direction == "Left" and -1 or 1
                                local row = st.rows[st.cursor]
                                if row and row_selectable(row) then
                                    if repeated and row.single_step then
                                        -- A managed toggle changes once per physical press.
                                    elseif st.on_horizontal then
                                        if st.input_policy=="settings" then
                                            Input.navigation_guard(st,ctrl,owner,{Left=true,Right=true})
                                        end
                                        local ok, handled = invoke(st.on_horizontal,row,st.cursor,delta,st)
                                        if ok and handled then st.dirty=true
                                        elseif ok and active(player_id)==st and st.type==5 and not row.adjust then MenuAPI.scroll_profile(player_id,delta) end
                                    elseif row.adjust then
                                        if st.input_policy=="settings" and repeated and row.adjust.kind=="toggle" then
                                            -- Toggles are one change per deliberate press, not an auto-repeat.
                                        elseif Rows.adjust(row,delta) then
                                            if st.input_policy=="settings" then
                                                Input.navigation_guard(st,ctrl,owner,{Left=true,Right=true})
                                            end
                                            st.dirty=true; invoke(row.on_change,row.value,row,st)
                                        end
                                    elseif st.type==5 then MenuAPI.scroll_profile(player_id,delta)
                                    end
                                elseif st.type==5 then MenuAPI.scroll_profile(player_id,delta)
                                end
                            elseif direction == "Up" or direction == "UpLeft" or direction == "UpRight" then navigate_vertical(st, -1)
                            elseif direction == "Down" or direction == "DownLeft" or direction == "DownRight" then navigate_vertical(st, 1) end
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
                    if st.shoulder_hint and active(player_id)==st and not st._disposed and st.control_session:is_current() then
                        update_hint(st,event.delta_time)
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

-- Generic promise selection uses the same managed menu stack.
function MenuAPI.select(player_id, spec)
    local source=spec or {}; spec={}
    for k,v in pairs(source) do spec[k]=v end
    spec.await_selection=true
    spec.type = spec.type or "option_menu"
    local type_id=resolve_type(spec.type)
    if type_id==2 then return Async.create_promise(function(resolve) resolve(nil) end) end
    if spec.auto_cancel == nil then spec.auto_cancel=true end
    return Async.create_promise(function(resolve)
        local result, resolved
        local user_select, user_cancel, user_close, user_result = spec.on_select, spec.on_cancel, spec.on_close, spec.on_result
        local function finish(value)
            if not resolved then resolved=true; resolve(value) end
        end
        spec.close_on_select=true
        spec.on_select=function(row,index,st)
            if user_select then local ok, handled=invoke(user_select,row,index,st); if not ok or handled==true then return true end end
            result = row.id
        end
        spec.on_result=function(yes,st)
            if user_result then local ok,err=invoke(user_result,yes,st); if not ok then error(err) end end
            result=yes
        end
        spec.on_cancel=function(st)
            if user_cancel then local ok, handled=invoke(user_cancel,st); if not ok or handled==true then return true end end
            result=nil
        end
        spec.on_close=function(reason,st)
            invoke(user_close,reason,st)
            if reason=="select" then finish(result) else finish(nil) end
        end
        local st=MenuAPI.open(player_id,spec)
        if not st then finish(nil) end
    end)
end

-- A managed numeric editor can be a root menu or an exact child. The callback
-- runs after teardown and receives nil for every non-confirming close.
function MenuAPI.open_number(player_id,spec,on_done)
    return require("scripts/net-games/menuAPI/number_editor").open(MenuAPI,player_id,spec,on_done)
end

function MenuAPI.select_number(player_id,spec)
    return Async.create_promise(function(resolve)
        local finished=false
        local function done(value)
            if not finished then finished=true;resolve(value) end
        end
        local st=MenuAPI.open_number(player_id,spec,done)
        if not st then done(nil) end
    end)
end

return MenuAPI
