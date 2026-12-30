local Log = require("scripts/displayer/logging").get("FONT")
--[[
font-system.lua – Unified font rendering with per‑player sprite asset management.
Uses boom to load animation data.
Each font has its own texture and animation file.

Path convention: All texture and animation paths MUST include the "/server/" prefix.
This prefix is stripped only when loading animation data via boom.load.
]]

local FontSystem = {}
FontSystem.__index = FontSystem

-- Load boom for parsing .animation files
local boom = require("scripts/boom/main")

-- --------------------------------------------------------------------
-- Global font definitions (paths with "/server/" prefix)
-- texture_path: absolute (with /server/) for client asset provisioning
-- anim_path:    absolute (with /server/) for client asset provisioning, stripped for boom
-- --------------------------------------------------------------------
---@type table<string, {texture_path:string, anim_path:string, prefix:string}>
local FONTS = {
    -- Light variants: one pixel-exact PNG and animation per family.
    THICK = {
        texture_path = "/server/assets/net-games/fonts/fonts_thick.png",
        anim_path    = "/server/assets/net-games/fonts/fonts_thick.animation",
        prefix = "THICK"
    },
    THIN = {
        texture_path = "/server/assets/net-games/fonts/fonts_thin.png",
        anim_path    = "/server/assets/net-games/fonts/fonts_thin.animation",
        prefix = "THIN"
    },
    SMALL = {
        texture_path = "/server/assets/net-games/fonts/fonts_small.png",
        anim_path    = "/server/assets/net-games/fonts/fonts_small.animation",
        prefix = "SMALL"
    },
    WIDE = {
        texture_path = "/server/assets/net-games/fonts/fonts_wide.png",
        anim_path    = "/server/assets/net-games/fonts/fonts_wide.animation",
        prefix = "WIDE"
    },
    TINY = {
        texture_path = "/server/assets/net-games/fonts/fonts_tiny.png",
        anim_path    = "/server/assets/net-games/fonts/fonts_tiny.animation",
        prefix = "TINY"
    },
    BATTLE = {
        texture_path = "/server/assets/net-games/fonts/fonts_battle.png",
        anim_path    = "/server/assets/net-games/fonts/fonts_battle.animation",
        prefix = "BATTLE"
    },
    BATTLE_NO_BG = {
        texture_path = "/server/assets/net-games/fonts/fonts_battle_no_bg.png",
        anim_path    = "/server/assets/net-games/fonts/fonts_battle_no_bg.animation",
        prefix = "BATTLE"
    },
    GRADIENT = {
        texture_path = "/server/assets/net-games/fonts/fonts_gradient.png",
        anim_path    = "/server/assets/net-games/fonts/fonts_gradient.animation",
        prefix = "GRADIENT"
    },
    GRADIENT_GOLD = {
        texture_path = "/server/assets/net-games/fonts/fonts_gradient_gold.png",
        anim_path    = "/server/assets/net-games/fonts/fonts_gradient_gold.animation",
        prefix = "GRADIENT_GOLD"
    },
    GRADIENT_ORANGE = {
        texture_path = "/server/assets/net-games/fonts/fonts_gradient_orange.png",
        anim_path    = "/server/assets/net-games/fonts/fonts_gradient_orange.animation",
        prefix = "GRADIENT_ORANGE"
    },
    GRADIENT_GREEN = {
        texture_path = "/server/assets/net-games/fonts/fonts_gradient_green.png",
        anim_path    = "/server/assets/net-games/fonts/fonts_gradient_green.animation",
        prefix = "GRADIENT_GREEN"
    },
    GRADIENT_TALL = {
        texture_path = "/server/assets/net-games/fonts/fonts_gradient_tall.png",
        anim_path    = "/server/assets/net-games/fonts/fonts_gradient_tall.animation",
        prefix = "GRADIENT_TALL"
    },
    SHIMMER = {
        texture_path = "/server/assets/net-games/fonts/fonts_shimmer.png",
        anim_path    = "/server/assets/net-games/fonts/fonts_shimmer.animation",
        prefix = "SHIMMER"
    },

    -- Dark variants: one pixel-exact PNG and animation per family.
    THICK_BLACK = {
        texture_path = "/server/assets/net-games/fonts/fonts_thick_black.png",
        anim_path    = "/server/assets/net-games/fonts/fonts_thick_black.animation",
        prefix = "THICK"
    },
    THIN_BLACK = {
        texture_path = "/server/assets/net-games/fonts/fonts_thin_black.png",
        anim_path    = "/server/assets/net-games/fonts/fonts_thin_black.animation",
        prefix = "THIN"
    },
    SMALL_BLACK = {
        texture_path = "/server/assets/net-games/fonts/fonts_small_black.png",
        anim_path    = "/server/assets/net-games/fonts/fonts_small_black.animation",
        prefix = "SMALL"
    },
    WIDE_BLACK = {
        texture_path = "/server/assets/net-games/fonts/fonts_wide_black.png",
        anim_path    = "/server/assets/net-games/fonts/fonts_wide_black.animation",
        prefix = "WIDE"
    },
    TINY_BLACK = {
        texture_path = "/server/assets/net-games/fonts/fonts_tiny_black.png",
        anim_path    = "/server/assets/net-games/fonts/fonts_tiny_black.animation",
        prefix = "TINY"
    },
    BATTLE_BLACK = {
        texture_path = "/server/assets/net-games/fonts/fonts_battle_black.png",
        anim_path    = "/server/assets/net-games/fonts/fonts_battle_black.animation",
        prefix = "BATTLE"
    },
    GRADIENT_BLACK = {
        texture_path = "/server/assets/net-games/fonts/fonts_gradient_black.png",
        anim_path    = "/server/assets/net-games/fonts/fonts_gradient_black.animation",
        prefix = "GRADIENT"
    },
    GRADIENT_GOLD_BLACK = {
        texture_path = "/server/assets/net-games/fonts/fonts_gradient_gold_black.png",
        anim_path    = "/server/assets/net-games/fonts/fonts_gradient_gold_black.animation",
        prefix = "GRADIENT_GOLD"
    },
    GRADIENT_ORANGE_BLACK = {
        texture_path = "/server/assets/net-games/fonts/fonts_gradient_orange_black.png",
        anim_path    = "/server/assets/net-games/fonts/fonts_gradient_orange_black.animation",
        prefix = "GRADIENT_ORANGE"
    },
    GRADIENT_GREEN_BLACK = {
        texture_path = "/server/assets/net-games/fonts/fonts_gradient_green_black.png",
        anim_path    = "/server/assets/net-games/fonts/fonts_gradient_green_black.animation",
        prefix = "GRADIENT_GREEN"
    },
    GRADIENT_TALL_BLACK = {
        texture_path = "/server/assets/net-games/fonts/fonts_gradient_tall_black.png",
        anim_path    = "/server/assets/net-games/fonts/fonts_gradient_tall_black.animation",
        prefix = "GRADIENT_TALL"
    },
    SHIMMER_BLACK = {
        texture_path = "/server/assets/net-games/fonts/fonts_black_shimmer.png",
        anim_path    = "/server/assets/net-games/fonts/fonts_shimmer.animation",
        prefix = "SHIMMER"
    },
}

-- Request dialogue/menu fonts first, then the other registered families.
-- Match the working tournament asset prewarm: request on join, settle for
-- one second, then allocate and touch the actual sprites off screen.
local FONT_SETTLE_SECONDS = 1.0
local FONT_TOUCH_SECONDS = 0.25
local PRIORITY_FONTS = {
    "THIN_BLACK", "SMALL_BLACK", "TINY_BLACK", "THICK", "THICK_BLACK", "THIN", "SMALL", "WIDE_BLACK"
}

local function ordered_font_names()
    local names, seen = {}, {}
    for _, name in ipairs(PRIORITY_FONTS) do
        if FONTS[name] then
            names[#names + 1] = name
            seen[name] = true
        end
    end
    local others = {}
    for name in pairs(FONTS) do
        if not seen[name] then others[#others + 1] = name end
    end
    table.sort(others)
    for _, name in ipairs(others) do names[#names + 1] = name end
    return names
end

-- Global glyph metrics and available states loaded from animation files
---@type table<string, table<string, {w:number, h:number, ox:number, oy:number}>>
local GLYPH_METRICS = {}          -- font_name -> state -> { w, h, ox, oy }

---@type table<string, table<string, boolean>>
local AVAILABLE_STATES = {}       -- font_name -> set of state names

-- --------------------------------------------------------------------
-- Helper: load animation data using boom (strip "/server/" prefix)
-- --------------------------------------------------------------------
---@param anim_path string   # full path with "/server/"
---@return table<string, {w:number, h:number, ox:number, oy:number}> metrics
---@return table<string, boolean> states
local function load_animation_metrics(anim_path)
    local boom_path = anim_path:gsub("^/server/", "")
    local anim_data = boom.load(boom_path)
    if not anim_data then
        print("ERROR: Could not load animation: " .. tostring(anim_path))
        return {}, {}
    end

    if type(anim_data.states) ~= "table" then
        print("ERROR: Animation data for " .. anim_path .. " has no 'states' table (got " .. type(anim_data.states) .. ")")
        return {}, {}
    end

    local metrics = {}
    local states = {}
    for state_name, state_data in pairs(anim_data.states) do
        states[state_name] = true
        local frame = state_data.framelist and state_data.framelist[1]
        if frame then
            metrics[state_name] = {
                w  = frame.w or 0,
                h  = frame.h or 0,
                ox = frame.originx or 0,
                oy = frame.originy or 0,
            }
        else
            -- No frame data, use fallback dimensions (silent)
            metrics[state_name] = { w = 6, h = 12, ox = 0, oy = 0 }
        end
    end
    return metrics, states
end

-- --------------------------------------------------------------------
-- Initialize global font data (call once on server start)
-- --------------------------------------------------------------------
function FontSystem:loadAllFonts()
    for font_name, font_def in pairs(FONTS) do
        local metrics, states = load_animation_metrics(font_def.anim_path)
        GLYPH_METRICS[font_name] = metrics
        AVAILABLE_STATES[font_name] = states
    end

    -- For each font, build a mapping from character to animation state
    self.font_char_map = {}   -- font_name -> { [char] = state_name }
end

-- --------------------------------------------------------------------
-- Determine the correct animation state for a given font and character
-- --------------------------------------------------------------------
---@param font_name string
---@param char string
---@return string|nil   -- animation state name, or nil if no glyph
function FontSystem:getGlyphState(font_name, char)
    if char == " " then return nil end

    local font_def = FONTS[font_name]
    if not font_def then
        print("WARNING: Unknown font '" .. tostring(font_name) .. "'")
        return nil
    end

    local prefix = font_def.prefix
    local available = AVAILABLE_STATES[font_name]

    -- Build character‑to‑state map for this font if not already cached
    if not self.font_char_map[font_name] then
        self.font_char_map[font_name] = {}
    end
    local map = self.font_char_map[font_name]

    -- Return cached if available
    if map[char] ~= nil then
        return map[char]
    end

    -- Try exact state name: e.g. "THICK_A" or "THICK_a"
    local exact = prefix .. "_" .. char
    if available[exact] then
        map[char] = exact
        return exact
    end

    -- If lowercase, try LOWER_ variant (e.g., "THIN_LOWER_A")
    if char:match("%l") then
        local lower_state = prefix .. "_LOWER_" .. char:upper()
        if available[lower_state] then
            map[char] = lower_state
            return lower_state
        end
    end

    -- Special handling for double quote
    if char == '"' then
        local quote_state = prefix .. "_QUOTE"
        if available[quote_state] then
            map[char] = quote_state
            return quote_state
        end
    end

    -- Fallback: uppercase for letters
    if char:match("%a") then
        local upper = char:upper()
        local upper_state = prefix .. "_" .. upper
        if available[upper_state] then
            map[char] = upper_state
            return upper_state
        end
    end

    -- Last resort: '?' state
    local fallback = prefix .. "_?"
    if available[fallback] then
        map[char] = fallback
        return fallback
    end

    -- No glyph at all
    map[char] = false
    return nil
end

-- --------------------------------------------------------------------
-- Get glyph dimensions (after scale) for spacing calculations
-- --------------------------------------------------------------------
---@param font_name string
---@param char string
---@return number width, number height
function FontSystem:getGlyphDimensions(font_name, char)
    local state = self:getGlyphState(font_name, char)
    if not state then
        return 6, 12
    end
    local metrics = GLYPH_METRICS[font_name][state]
    if metrics then
        return metrics.w, metrics.h
    end
    return 6, 12
end

--- Check if a font name is a battle variant (no extra spacing).
---@param font_name string
---@return boolean
function FontSystem:isBattleFont(font_name)
    return font_name == "BATTLE" or font_name == "BATTLE_BLACK" or font_name == "BATTLE_NO_BG"
end

-- --------------------------------------------------------------------
-- Glyph advance helpers (single source of truth for text layout)
-- --------------------------------------------------------------------
--- Get glyph advance in virtual 240x160 units (matches TextLayout).
---@param font_name string
---@param char string
---@param scale number
---@return number
function FontSystem:getVirtualAdvance(font_name, char, scale)
    scale = tonumber(scale) or 2.0
    if scale <= 0 then scale = 2.0 end
    local w = self:getGlyphDimensions(font_name, char)
    local spacing = self:isBattleFont(font_name) and 0 or 1
    return ((w + spacing) * scale) / 2
end

--- Get glyph advance in screen (480x320) units.
---@param font_name string
---@param char string
---@param scale number
---@return number
function FontSystem:getScreenAdvance(font_name, char, scale)
    scale = tonumber(scale) or 2.0
    if scale <= 0 then scale = 2.0 end
    local w = self:getGlyphDimensions(font_name, char)
    local spacing = self:isBattleFont(font_name) and 0 or 1
    return (w + spacing) * scale
end

-- --------------------------------------------------------------------
-- Per‑player asset management
-- --------------------------------------------------------------------
-- State is created only for joined players (or an explicit live UI setup).
-- A repeated request must not discard allocated sprites or glyph instances.
local function init_player_state(self, player_id)
    self.player_assets = self.player_assets or {}
    self.player_instances = self.player_instances or {}
    self.next_instance_id = self.next_instance_id or {}
    self.player_provided_paths = self.player_provided_paths or {}
    self.player_confirmed_paths = self.player_confirmed_paths or {}
    self.pending_warmups = self.pending_warmups or {}
    self.player_touches = self.player_touches or {}
    self.player_retry_budget = self.player_retry_budget or {}

    if self.player_assets[player_id] then return end
    self.player_assets[player_id] = {}
    self.player_instances[player_id] = {}
    self.next_instance_id[player_id] = 1
    self.player_provided_paths[player_id] = {}
    self.player_confirmed_paths[player_id] = {}
    self.player_retry_budget[player_id] = 1
end

---@param player_id string
function FontSystem:setupPlayer(player_id)
    if not player_id then return false end
    init_player_state(self, player_id)
    return self:allocateAllFontsForPlayer(player_id)
end

local function request_font_path(player_id, font_name, path, phase)
    local registered = true
    if type(Net.has_asset) == "function" then
        local checked, exists = pcall(Net.has_asset, path)
        if checked and exists == false then registered = false end
    end
    local ok, result
    if registered then
        ok, result = pcall(Net.provide_asset_for_player, player_id, path)
    else
        ok, result = false, "Asset not registered; verify the file and restart the server"
    end
    if ok and result ~= false then return true end
    Log:error_data("Font asset provision failed", {
        player_id = player_id, font = font_name, path = path,
        phase = phase, error = tostring(result),
    })
    return false
end

-- Each accepted path has a deadline, not an assumed client acknowledgement.
-- All 49 paths are sent together; the one-second interval is NOT per font.
function FontSystem:provideFontAssets(player_id, font_name)
    local font_def = FONTS[font_name]
    if not font_def then error("Unknown font: " .. tostring(font_name)) end
    local provided = self.player_provided_paths and self.player_provided_paths[player_id]
    if not provided then return false end
    local accepted = true
    for _, path in ipairs({font_def.texture_path, font_def.anim_path}) do
        if not provided[path] then
            if request_font_path(player_id, font_name, path, "request") then
                local due = self.clock + FONT_SETTLE_SECONDS
                provided[path] = due
                local pending = self.pending_warmups[player_id]
                self.pending_warmups[player_id] = pending and math.min(pending, due) or due
            else
                accepted = false
            end
        end
    end
    return accepted
end

-- The tournament UI provides both resources again just before allocating its
-- prewarm sprites. Reassert each unique resource once after the settle window;
-- successful paths remain cached for subsequent menu opens.
local function confirm_font_paths(self, player_id, font_name)
    local font_def = FONTS[font_name]
    local provided = self.player_provided_paths[player_id]
    local confirmed = self.player_confirmed_paths[player_id]
    for _, path in ipairs({font_def.texture_path, font_def.anim_path}) do
        if not provided[path] or provided[path] > self.clock then return false end
    end
    local ready = true
    for _, path in ipairs({font_def.texture_path, font_def.anim_path}) do
        if not confirmed[path] then
            if request_font_path(player_id, font_name, path, "preallocate") then
                confirmed[path] = true
            else
                -- A failed confirmation is retryable and must settle again
                -- after re-requesting the affected resource.
                provided[path] = nil
                ready = false
            end
        end
    end
    return ready
end

-- Request the entire manifest before allocating any sprite. Shared resources
-- (SHIMMER and SHIMMER_BLACK use one animation) are deduplicated by path.
function FontSystem:provideAllFontAssets(player_id)
    local ready = {}
    for _, font_name in ipairs(ordered_font_names()) do
        ready[font_name] = self:provideFontAssets(player_id, font_name)
    end
    return ready
end

---@param player_id string
function FontSystem:cleanupPlayer(player_id)
    Log:debug_data("Font assets cleanup", {player_id = player_id})
    local instances = self.player_instances and self.player_instances[player_id]
    local assets = self.player_assets and self.player_assets[player_id]
    local touches = self.player_touches and self.player_touches[player_id]
    -- Clear Lua state first, even if the engine has already removed the
    -- disconnected client and rejects an erase/deallocation request.
    if self.player_instances then self.player_instances[player_id] = nil end
    if self.player_assets then self.player_assets[player_id] = nil end
    if self.next_instance_id then self.next_instance_id[player_id] = nil end
    if self.player_provided_paths then self.player_provided_paths[player_id] = nil end
    if self.player_confirmed_paths then self.player_confirmed_paths[player_id] = nil end
    if self.pending_warmups then self.pending_warmups[player_id] = nil end
    if self.player_touches then self.player_touches[player_id] = nil end
    if self.player_retry_budget then self.player_retry_budget[player_id] = nil end

    for instance_id, inst in pairs(instances or {}) do
        if inst.rendered then pcall(Net.player_erase_sprite, player_id, instance_id) end
    end
    for instance_id in pairs(touches or {}) do
        pcall(Net.player_erase_sprite, player_id, instance_id)
    end
    for _, sprite_id in pairs(assets or {}) do
        pcall(Net.player_dealloc_sprite, player_id, sprite_id)
    end
end

-- Ensure the sprite asset for a given font is allocated for the player
---@param player_id string
---@param font_name string
---@return string? sprite_id
function FontSystem:ensureAssetAllocated(player_id, font_name)
    if not self.player_assets then self.player_assets = {} end
    if not self.player_assets[player_id] then
        -- Player already cleaned up? Then do nothing.
        return nil
    end

    if self.player_assets[player_id][font_name] then
        return self.player_assets[player_id][font_name]
    end

    local font_def = FONTS[font_name]
    if not font_def then
        error("Unknown font: " .. tostring(font_name))
    end

    if not self:provideFontAssets(player_id, font_name) then return nil end
    if not confirm_font_paths(self, player_id, font_name) then return nil end

    local sprite_id = "font_" .. font_name .. "_" .. player_id
    -- Individual font animations contain glyph states, not an IDLE state.
    -- Start from a valid state; each actual glyph draw sets its own state.
    local states = AVAILABLE_STATES[font_name] or {}
    local initial_state = font_def.prefix .. "_A"
    if not states[initial_state] then
        initial_state = font_def.prefix .. "_0"
    end
    if not states[initial_state] then
        Log:error_data("Font has no initial glyph state", {
            player_id = player_id, font = font_name, path = font_def.anim_path,
        })
        return nil
    end
    local ok, result = pcall(Net.player_alloc_sprite, player_id, sprite_id, {
        texture_path = font_def.texture_path,
        anim_path    = font_def.anim_path,  -- full path
        anim_state   = initial_state
    })
    if not ok or result == false then
        Log:error_data("Font sprite allocation failed", {
            player_id = player_id, font = font_name, path = font_def.anim_path,
            error = tostring(result),
        })
        return nil
    end

    self.player_assets[player_id][font_name] = sprite_id
    local touch_id = "__font_prewarm_" .. font_name .. "_" .. player_id
    local touched, touch_result = pcall(Net.player_draw_sprite, player_id, sprite_id, {
        id = touch_id, x = -2000, y = -2000, z = 0, sx = 2, sy = 2,
        anim_state = initial_state, ro = 0, ox = 0, oy = 0,
        a = 255, r = 255, g = 255, b = 255, color_mode = 0, opacity = 255,
    })
    if touched and touch_result ~= false then
        local touches = self.player_touches[player_id] or {}
        self.player_touches[player_id] = touches
        touches[touch_id] = self.clock + FONT_TOUCH_SECONDS
    else
        Log:error_data("Font sprite prewarm draw failed", {
            player_id = player_id, font = font_name, error = tostring(touch_result),
        })
    end
    return sprite_id
end

-- Generate a unique instance ID for a player
---@param player_id string
---@param prefix string
---@return string
function FontSystem:nextInstanceId(player_id, prefix)
    if not self.next_instance_id then self.next_instance_id = {} end
    if not self.next_instance_id[player_id] then
        self.next_instance_id[player_id] = 1
    end
    local n = self.next_instance_id[player_id]
    self.next_instance_id[player_id] = n + 1
    return prefix .. "_" .. player_id .. "_" .. n
end

---@class GlyphOptions
---@field scale? number
---@field z? number
---@field r? integer
---@field g? integer
---@field b? integer
---@field opacity? integer
---@field a? integer
---@field ro? number
---@field ox? integer
---@field oy? integer
---@field color_mode? integer
---@field instance_id? string
---@field char? string   -- new character to change to (used in updates)

-- Shared renderer for immediate glyphs and the latest queued state.
local function render_glyph(self, player_id, instance_id, inst)
    local assets = self.player_assets and self.player_assets[player_id]
    local sprite_id = assets and assets[inst.font]
    if not sprite_id then return false end
    local p = inst.props
    local draw = {
        id = instance_id, x = p.x, y = p.y, z = p.z,
        sx = p.scale, sy = p.scale, anim_state = p.state,
        r = p.r or 255, g = p.g or 255, b = p.b or 255,
        opacity = p.opacity or 255, a = p.a or 255,
        ro = p.ro or 0, color_mode = p.color_mode or 0,
        ox = p.ox, oy = p.oy,
    }
    local ok, result = pcall(Net.player_draw_sprite, player_id, sprite_id, draw)
    if ok and result ~= false then
        inst.rendered = true
        return true
    end
    Log:error_data("Font glyph draw failed", {
        player_id = player_id, font = inst.font, id = instance_id, error = tostring(result),
    })
    return false
end

-- Draw a single glyph.
---@param player_id string
---@param font_name string
---@param char string
---@param x number       # virtual 240×160 coordinate
---@param y number       # virtual 240×160 coordinate
---@param options? GlyphOptions
---@return string|nil instance_id
function FontSystem:drawGlyph(player_id, font_name, char, x, y, options)
    options = options or {}
    local scale = tonumber(options.scale) or 2.0
    if scale <= 0 then scale = 2.0 end
    local z = options.z or 100

    local state = self:getGlyphState(font_name, char)
    if not state then
        return nil
    end

    if not self.player_assets or not self.player_assets[player_id] then return nil end
    local instance_id = options.instance_id or self:nextInstanceId(player_id, "glyph")
    local inst = {
        font = font_name, char = char, rendered = false,
        props = {
            x = x * 2, y = y * 2, z = z, scale = scale, state = state,
            r = options.r or 255, g = options.g or 255, b = options.b or 255,
            opacity = options.opacity or 255, a = options.a or 255,
            ro = options.ro or 0, color_mode = options.color_mode or 0,
            ox = options.ox, oy = options.oy,
        },
    }
    -- Reserve a real logical glyph ID even before its backing sprite is
    -- ready: MenuAPI, typewriter, marquee and nameplate callers can update
    -- or cancel it normally, without a second UI/session being created.
    local previous = self.player_instances[player_id][instance_id]
    self.player_instances[player_id][instance_id] = inst
    if self:ensureAssetAllocated(player_id, font_name) then
        render_glyph(self, player_id, instance_id, inst)
    elseif previous and previous.rendered then
        pcall(Net.player_erase_sprite, player_id, instance_id)
    end

    return instance_id
end

-- Update an existing glyph.
---@param player_id string
---@param instance_id string
---@param updates GlyphOptions   -- can include 'char', 'x', 'y' in virtual space
function FontSystem:updateGlyph(player_id, instance_id, updates)
    if not self.player_instances or not self.player_instances[player_id] then
        return
    end
    local inst = self.player_instances[player_id][instance_id]
    if not inst then
        return
    end

    -- Scale virtual coordinates in updates if present
    if updates.x then
        updates.x = updates.x * 2
    end
    if updates.y then
        updates.y = updates.y * 2
    end

    -- If char update requested, compute new state and update stored char
    if updates.char then
        local new_char = updates.char
        if new_char ~= inst.char then
            local new_state = self:getGlyphState(inst.font, new_char or "IDLE")
            if new_state then
                inst.char = new_char
                inst.props.state = new_state
            end
        end
        updates.char = nil -- remove so it doesn't get stored as a prop
    end

    -- Apply other updates to stored props
    for k, v in pairs(updates) do
        inst.props[k] = v
    end

    -- Pending glyphs retain the latest properties until the warmup finishes.
    render_glyph(self, player_id, instance_id, inst)
end

-- Erase a glyph instance, including one which has never reached the client.
---@param player_id string
---@param instance_id string
function FontSystem:eraseGlyph(player_id, instance_id)
    local instances = self.player_instances and self.player_instances[player_id]
    local inst = instances and instances[instance_id]
    if instances then instances[instance_id] = nil end
    if not inst or inst.rendered then
        Net.player_erase_sprite(player_id, instance_id)
    end
end

-- Erase all glyphs with a given prefix.
---@param player_id string
---@param prefix string
function FontSystem:eraseGlyphsByPrefix(player_id, prefix)
    if not self.player_instances or not self.player_instances[player_id] then return end
    for instance_id, _ in pairs(self.player_instances[player_id]) do
        if instance_id:find(prefix, 1, true) == 1 then
            self:eraseGlyph(player_id, instance_id)
        end
    end
end

-- --------------------------------------------------------------------
-- Request all resources now, allocate only after their settle deadlines.
-- --------------------------------------------------------------------
function FontSystem:allocateAllFontsForPlayer(player_id)
    if not player_id then return false end
    if not self.player_assets or not self.player_assets[player_id] then
        if type(Net.is_player) ~= "function" or not Net.is_player(player_id) then return false end
        init_player_state(self, player_id)
    end

    local ready = self:provideAllFontAssets(player_id)
    local names = ordered_font_names()
    local allocated = 0
    for _, font_name in ipairs(names) do
        if ready[font_name] and self:ensureAssetAllocated(player_id, font_name) then
            allocated = allocated + 1
        end
    end

    local queued = 0
    for id, inst in pairs(self.player_instances[player_id]) do
        if not inst.rendered then
            if not render_glyph(self, player_id, id, inst) then queued = queued + 1 end
        end
    end
    local paths, confirmed = 0, 0
    for _ in pairs(self.player_provided_paths[player_id]) do paths = paths + 1 end
    for _ in pairs(self.player_confirmed_paths[player_id]) do confirmed = confirmed + 1 end
    return allocated == #names, {
        player_id = player_id, font_count = #names,
        allocated_fonts = allocated, requested_paths = paths,
        confirmed_paths = confirmed, queued_glyphs = queued,
        warming = self.pending_warmups[player_id] ~= nil,
    }
end

local function log_warmup_result(self, player_id, phase)
    local ok, complete, data = pcall(self.allocateAllFontsForPlayer, self, player_id)
    if not ok then
        Log:error_data("Font prewarm failed", {player_id = player_id, phase = phase, error = tostring(complete)})
    elseif complete then
        Log:info_data("Player fonts warmed and allocated", data)
    elseif data and data.warming then
        Log:info_data("Player font assets requested; waiting for prewarm", data)
    elseif data then
        -- One bounded automatic retry for transient server-side
        -- provision/confirmation/allocation errors; no perpetual log loop
        -- if a font is actually missing. UI requests can still retry later.
        if (self.player_retry_budget[player_id] or 0) > 0 then
            self.player_retry_budget[player_id] = self.player_retry_budget[player_id] - 1
            self.pending_warmups[player_id] = self.clock + FONT_SETTLE_SECONDS
            data.retry_scheduled = true
        end
        Log:error_data("Player font prewarm incomplete", data)
    end
end

function FontSystem:tick(dt)
    dt = tonumber(dt) or 0
    if dt < 0 or dt ~= dt or dt == math.huge then dt = 0 end
    self.clock = self.clock + dt
    -- Snapshot due players; callbacks may schedule a fresh deadline for a
    -- resource that previously failed. No work for already warmed players.
    local due = {}
    for player_id, deadline in pairs(self.pending_warmups or {}) do
        if self.clock >= deadline then due[#due+1] = player_id end
    end
    for _, player_id in ipairs(due) do
        self.pending_warmups[player_id] = nil
        if self.player_assets[player_id] then
            if type(Net.is_player) == "function" and not Net.is_player(player_id) then
                self:cleanupPlayer(player_id)
            else
                log_warmup_result(self, player_id, "settled")
            end
        end
    end
    for player_id, touches in pairs(self.player_touches or {}) do
        for id, deadline in pairs(touches) do
            if self.clock >= deadline then
                pcall(Net.player_erase_sprite, player_id, id)
                touches[id] = nil
            end
        end
        if next(touches) == nil then self.player_touches[player_id] = nil end
    end
end

-- --------------------------------------------------------------------
-- Initialization and event hooks
-- --------------------------------------------------------------------
function FontSystem:init()
    if self._initialized then return self end
    self._initialized = true
    self.clock = 0
    self:loadAllFonts()

    -- Mirror TournamentUI.prewarm_player: provide on joined connection,
    -- allow network/client processing time, then allocate/draw off screen.
    -- Unlike the old per-font Async.sleep loop, this uses one tick deadline
    -- per connection, with cancellation and queued early glyphs.
    Net:on("player_join", function(event)
        local player_id = event and event.player_id
        if not player_id then return end
        init_player_state(self, player_id)
        log_warmup_result(self, player_id, "join")
    end)

    Net:on("tick", function(event)
        self:tick(event and event.delta_time)
    end)

    Net:on("player_disconnect", function(event)
        local player_id = event and event.player_id
        if player_id then self:cleanupPlayer(player_id) end
    end)

    return self
end

-- Singleton instance
local fontSystem = setmetatable({}, FontSystem)
fontSystem:init()
return fontSystem
