-- Real Weather | Battle System (Lua 5.3+)
local BATTLE_VISUALS = true
local FIELD_EFFECTS = true
local ENABLED = BATTLE_VISUALS or FIELD_EFFECTS
local packages = { ["canodumb.zip"] = true }
local M = { enabled = ENABLED, battle_visuals = BATTLE_VISUALS, field_effects = FIELD_EFFECTS }
if not ENABLED then
    function M.install() end

    function M.prepare(_, data) return data end

    return M
end
if _G.__rw_battle_adapter then return _G.__rw_battle_adapter end

-- Client | appended to the encounter in memory
local client = [==[
do
    local show_visuals, apply_effects = __RW_VISUALS__, __RW_FIELD__

    -- Weather definitions. A missing visual uses the weather name and intensity.
    local WEATHER = {
        fog = { effects = {
            { type = "status", name = "blind", seconds = 10 },
        } },
        rain = { effects = {
            { type = "tiles", state = "Sea", amount = { LOW = 4, MEDIUM = 8, HIGH = 12 } },
            { type = "periodic_tiles", state = "Sea", interval = { LOW = 4, MEDIUM = 3, HIGH = 2 } },
        } },
        snow = { effects = {
            { type = "tiles", state = "Ice", amount = { LOW = 4, MEDIUM = 8, HIGH = 12 } },
        } },
        snow_grains = { effects = {
            { type = "tiles", state = "Ice", amount = { LOW = 8, MEDIUM = 8, HIGH = 8 } },
        } },
         thunderstorm = { effects = {
            { type = "tiles", state = "Sea", amount = { LOW = 12, MEDIUM = 12, HIGH = 12 } },
            { type = "periodic_tiles", state = "Sea", interval = { LOW = 2, MEDIUM = 2, HIGH = 2 } },
        } },
         hailstorm = { effects = {
            { type = "tiles", state = "Ice", amount = { LOW = 12, MEDIUM = 12, HIGH = 12 } },
            { type = "periodic_tiles", state = "Sea", interval = { LOW = 4, MEDIUM = 4, HIGH = 4 } },
        } },
         hail = { effects = {
            { type = "tiles", state = "Ice", amount = { LOW = 8, MEDIUM = 8, HIGH = 8 } },
        } },
         sandstorm = { effects = {
            { type = "tiles", state = "Sand", amount = { LOW = 14, MEDIUM = 14, HIGH = 14 } },
        } },
        eclipse = { visual = { state = "ECLIPSE", layer = -101 } },
        blood_moon = { visual = { state = "BLOOD_MOON", layer = -101 } },
        lightning = { visual = false, effects = {{ type = "strike", damage = 30, min_seconds = 5, max_seconds = 10 },
        } },
    }

    -- Resolve the active primary and secondary conditions in a stable order.
    local function active_weather(weather)
        local active = {}
        local function add(name, texture, timer)
            local config = WEATHER[name]
            if not config then return end
            active[#active + 1] = { name = name, config = config, texture = texture, timer = timer }
        end
        add(weather.primary)
        if weather.eclipse then add("eclipse") end
        if weather.moon == "blood_moon" or weather.moon == "blood_moon2" then
            add("blood_moon", weather.moon)
        end
        if type(weather.lightning) == "table" then add("lightning", nil, weather.lightning) end
        return active
    end

    -- One renderer for all weather layers.
    local function apply_weather_visuals(field, weather)
        local root = _modpath .. "rw_visuals/"
local x, y = 440, 312

        -- Create weather artifact
        local function draw(folder, texture, state, layer, flash)
            local path = root .. folder .. "/"
            local artifact = Battle.Artifact.new()
            artifact:set_texture(Engine.load_texture(path .. texture .. ".png"), true)
            artifact:set_facing(Direction.Right)
            artifact:set_offset(-x, -y - 50)
            local sprite = artifact:sprite()
            pcall(function() sprite:set_layer(layer) end)
            local animation = artifact:get_animation()
            animation:load(path .. folder .. ".animation")
            animation:set_state(state)
            animation:set_playback(Playback.Loop)
            animation:refresh(sprite)

            field:spawn(artifact, 6, 4)
        end

        for _, item in ipairs(active_weather(weather)) do
            local visual = item.config.visual
            if visual ~= false then
                visual = visual or {}
                local folder = visual.folder or item.name
                local texture = item.texture or visual.texture or folder
                local state = visual.state or weather.state or "LOW"
                local ok, err = pcall(draw, folder, texture, state, visual.layer or -100, item.timer)
                if not ok then print("[RealWeather] Visual", item.name, tostring(err)) end
            end
        end
    end

    -- Character statuses. Keep one duration per status, shared by all teams.
    local STATUS = {
        blind   = function(hit, time) return hit:blind(time) end,
        stun    = function(hit, time) return hit:stun(time) end,
        root    = function(hit, time) return hit:root(time) end,
        confuse = function(hit, time) return hit:confuse(time) end,
        freeze  = function(hit, time) return hit:freeze(time) end,
    }

    local function apply_statuses(ctx)
        if #ctx.order == 0 then return end
        local function make_hit()
            local hit = HitProps.new():dmg(0)
            for _, name in ipairs(ctx.order) do
                local duration = frames(math.floor(ctx.seconds[name] * 60 + 0.5))
                hit = STATUS[name](hit, duration)
            end
            return hit
        end

        -- Defer until the first combat update so the actors have spawned.
        local spell = Battle.Spell.new(Team.Other)
        spell:set_hit_props(make_hit())
        local applied = false
        spell.update_func = function(self)
            if applied then self:delete() return end
            applied = true
            local targets = ctx.field:find_characters(function(c) return c:get_health() > 0 end)
            local queued = {}
            for _, character in ipairs(targets) do
                local ok, result = pcall(function() return character:hit(make_hit()) end)
                if not ok or result == false then
                    -- Engines without direct hits queue one attack per occupied tile.
                    local tile = character:get_current_tile()
                    if tile then
                        local key = tile:y() * 8 + tile:x()
                        if not queued[key] then
                            queued[key] = true
                            tile:attack_entities(self)
                        end
                    end
                end
            end
        end
        ctx.field:spawn(spell, 1, 1)
    end

    -- Reusable effects. Each handler receives the battle context and one rule.
    local EFFECTS = {}

    function EFFECTS.status(ctx, rule)
        local name, seconds = rule.name, rule.seconds
        if not STATUS[name] or type(seconds) ~= "number" or seconds <= 0 then
            error("Invalid status or duration: " .. tostring(name))
        end
        if not ctx.seconds[name] then ctx.order[#ctx.order + 1] = name end
        ctx.seconds[name] = math.max(ctx.seconds[name] or 0, seconds)
    end

-- Lightning strike
function EFFECTS.strike(ctx, rule)
    local field = ctx.field
    local path = _modpath .. "rw_visuals/thunderstorm/thunder"
    local texture = Engine.load_texture(path .. ".png")
    local thunder_audio = Engine.load_audio(path .. ".ogg")

    local function interval()
        return math.random(rule.min_seconds * 60, rule.max_seconds * 60)
    end

    local timer = Battle.Spell.new(Team.Other)
    local remaining = interval()

    timer.update_func = function()
        remaining = remaining - 1
        if remaining > 0 then return end
        remaining = interval()

        local x, y = math.random(1, 6), math.random(1, 3)
        local bolt = Battle.Spell.new(Team.Other)
        bolt:highlight_tile(Highlight.Flash)
        bolt:set_texture(texture, true)
        bolt:set_hit_props(HitProps.new():dmg(rule.damage):elem(Element.Elec):impact())

        local anim = bolt:get_animation()
        anim:load(path .. ".animation")
        anim:set_state("1")
        anim:set_playback(Playback.Once)
        anim:refresh(bolt:sprite())

        anim:on_complete(function()
            bolt:delete()
        end)

local active = false

anim:on_frame(2, function()
    active = true
    Engine.play_audio(thunder_audio, AudioPriority.Highest)
end, true)

bolt.update_func = function(self)
    if active then
        self:get_current_tile():attack_entities(self)
    end
end

anim:on_complete(function()
    bolt:delete()
end)

        field:spawn(bolt, x, y)
    end

    field:spawn(timer, 1, 1)
end

    function EFFECTS.tiles(ctx, rule)
        local state = TileState[rule.state]
        local amount = rule.amount
        if type(amount) == "table" then amount = amount[ctx.intensity] or 0 end
        if not state or not amount or amount <= 0 then return end
        -- Share one pool so different rules never overwrite an earlier choice.
        if not ctx.pool then
            ctx.pool = {}
            for y = 1, 3 do
                for x = 1, 6 do
                    local tile = ctx.field:tile_at(x, y)
                    if tile and tile:get_state() == TileState.Normal then
                        ctx.pool[#ctx.pool + 1] = tile
                    end
                end
            end
        end
        local pool = ctx.pool
        for i = 1, math.min(amount, #pool) do
            local index = math.random(1, #pool)
            local tile = pool[index]
            pool[index] = pool[#pool]
            pool[#pool] = nil
            tile:set_state(state)
        end
    end

    -- Periodic weather tiles
    function EFFECTS.periodic_tiles(ctx, rule)
        local state = TileState[rule.state]
        local seconds = rule.interval

        if type(seconds) == "table" then seconds = seconds[ctx.intensity] end
        if not state or type(seconds) ~= "number" or seconds <= 0 then return end

        local interval = math.max(1, math.floor(seconds * 60 + 0.5))
        local remaining = interval
        local timer = Battle.Spell.new(Team.Other)

        timer.update_func = function()
            remaining = remaining - 1
            if remaining > 0 then return end
            remaining = interval

            local pool = {}

            for y = 1, 3 do
                for x = 1, 6 do
                    local tile = ctx.field:tile_at(x, y)
                    local current = tile and tile:get_state()

if current ~= state and (current == TileState.Normal or current == TileState.Cracked) then
    pool[#pool + 1] = tile
end
                end
            end

            if #pool > 0 then
                pool[math.random(1, #pool)]:set_state(state)
            end
        end

        ctx.field:spawn(timer, 1, 1)
    end

    local function apply_field_effects(field, weather)
        local ctx = { field = field, intensity = weather.state or "LOW", seconds = {}, order = {} }
        for _, item in ipairs(active_weather(weather)) do
            for _, rule in ipairs(item.config.effects or {}) do
                local handler = EFFECTS[rule.type]
                if handler then
                    local ok, err = pcall(handler, ctx, rule)
                    if not ok then print("[RealWeather] Effect", item.name, tostring(err)) end
                else
                    print("[RealWeather] Unknown effect", tostring(rule.type))
                end
            end
        end
        apply_statuses(ctx)
    end

    -- Preserve the original encounter and isolate visual and field errors.
    local function run(label, action, mob, weather)
        local ok, err = pcall(function() action(mob:get_field(), weather) end)
        if not ok then print("[RealWeather] " .. label, tostring(err)) end
    end
    local build = package_build
    function package_build(mob, data, ...)
        local weather = type(data) == "table" and data.rw_battle_visuals
        if weather and data.rw_no_data then data = nil end
        local result = build(mob, data, ...)
        if type(weather) == "table" then
            if apply_effects then run("Field", apply_field_effects, mob, weather) end
            if show_visuals then run("Visuals", apply_weather_visuals, mob, weather) end
        end
        return result
    end
end
]==]
client = client:gsub("__RW_VISUALS__", tostring(BATTLE_VISUALS))
client = client:gsub("__RW_FIELD__", tostring(FIELD_EFFECTS))

-- Server | weather snapshot
local manager

local function snapshot(area_id)
    local function prop(name)
        local value = Net.get_area_custom_property(area_id, name)
        return type(value) == "string" and value:lower():match("^%s*(.-)%s*$") or ""
    end
    local rw = manager or rawget(_G, "__real_weather_initialized")
    local state

    -- Use the Real Weather instance when available.
    if rw and rw.get_state then
        state = rw.get_state(area_id)
        if not state then return nil end
        if rw.effects and rw.effects.battle_layers then
            return rw.effects.battle_layers(area_id)
        end
    else
        -- Fallback to map properties.
        local mode = prop("Weather_mode")
        if mode ~= "auto" and mode ~= "cus" and mode ~= "sync" then
            return nil
        end
        state = {
            condition = prop("Weather_condition"),
            intensity = prop("Weather_intensity"),
            secondary_effects = {}
        }
        for name in prop("Weather_secondary_effects"):gmatch("[^,%s]+") do
            table.insert(state.secondary_effects, name)
        end
    end
    local condition = state.condition
    if not condition or condition == "" then return nil end
    local mode, phase = prop("Ambient_day_night"), prop("Day_time")
    local day = phase == "morning" or phase == "afternoon" or phase == "day"
    local daytime = (mode == "sync" or mode == "cus") and (day or phase == "night" or phase == "dawn")
    if not daytime then
        local time = os.date("*t")
        local minutes = time.hour * 60 + time.min
        day = minutes > 360 and minutes <= 1080
    end
    local layers = {}
    if condition ~= "clear" and (condition ~= "sunny" or day) then
        local variable = condition == "rain" or condition == "snow"
        local states = { low = "LOW", medium = "MEDIUM", high = "HIGH" }
        layers.primary = condition
        layers.state = variable and states[state.intensity] or "LOW"
    end
    local lightning = condition == "thunderstorm" or condition == "hailstorm"
    for _, name in ipairs(state.secondary_effects or {}) do
        if name == "lightning" then lightning = true end
        if name == "eclipse" and day then layers.eclipse = true end
        if name == "blood_moon" and not day then layers.moon = daytime and "blood_moon" or "blood_moon2" end
    end
    if lightning then layers.lightning = { minimum = 5, maximum = 15, duration = 0.033 } end
    if next(layers) then return layers end
end

-- ZIP | DEFLATE decoder
local function inflate(bytes, size)
    assert(size <= 4194304, "entry.lua exceeds 4 MiB")
    local pos, bits, count = 1, 0, 0

    local function take(n)
        while count < n do
            bits = bits | (assert(bytes:byte(pos), "Truncated DEFLATE data") << count)
            pos = pos + 1
            count = count + 8
        end
        local value = bits & ((1 << n) - 1)
        bits = bits >> n
        count = count - n
        return value
    end

    -- Huffman decoder
    local function decoder(lengths)
        local lookup = {}
        local code = 0
        for n = 1, 15 do
            code = code * 2
            lookup[n] = {}
            for i, length in ipairs(lengths) do
                if length == n then
                    lookup[n][code] = i - 1
                    code = code + 1
                end
            end
        end
        return function()
            local value = 0
            for n = 1, 15 do
                value = value * 2 + take(1)
                local symbol = lookup[n][value]
                if symbol then return symbol end
            end
            error("Invalid Huffman code")
        end
    end

    -- DEFLATE trees
    local function trees(kind)
        local a = {}
        local b = {}
        if kind == 1 then
            for i = 0, 287 do
                a[i + 1] = i < 144 and 8 or i < 256 and 9 or i < 280 and 7 or 8
            end
            for i = 1, 32 do b[i] = 5 end
        else
            local na = take(5) + 257
            local nb = take(5) + 1
            local nc = take(4) + 4
            local order = {
                16, 17, 18, 0, 8, 7, 9,
                6, 10, 5, 11, 4, 12, 3,
                13, 2, 14, 1, 15
            }
            local lengths = {}
            local all = {}
            for i = 1, 19 do
                lengths[order[i] + 1] =
                    i <= nc and take(3) or 0
            end
            local symbol = decoder(lengths)
            while #all < na + nb do
                local s = symbol()
                local value = s
                local n = 1
                if s == 16 then
                    value = assert(all[#all])
                    n = 3 + take(2)
                elseif s == 17 then
                    value = 0
                    n = 3 + take(3)
                elseif s == 18 then
                    value = 0
                    n = 11 + take(7)
                end
                for i = 1, n do all[#all + 1] = value end
            end
            for i = 1, na do a[i] = all[i] end
            for i = 1, nb do b[i] = all[na + i] end
        end
        return decoder(a), decoder(b)
    end
    local base = {
        3, 4, 5, 6, 7, 8, 9, 10,
        11, 13, 15, 17, 19, 23, 27,
        31, 35, 43, 51, 59, 67, 83,
        99, 115, 131, 163, 195, 227, 258
    }
    local output = {}
    local final
    repeat
        final = take(1)
        local kind = take(2)
        assert(kind ~= 3)
        if kind == 0 then
            count = 0
            bits = 0
            local n = take(16)
            assert(n + take(16) == 65535)
            for i = 1, n do
                output[#output + 1] = string.char(take(8))
            end
        else
            local literal, distance = trees(kind)
            while true do
                local s = literal()
                if s == 256 then break end
                if s < 256 then
                    output[#output + 1] = string.char(s)
                else
                    local n = assert(base[s - 256])
                    if s >= 265 and s < 285 then
                        n = n + take((s - 261) // 4)
                    end
                    local d = distance()
                    local extra = d // 2 - 1
                    local back = d + 1
                    if d >= 4 then
                        back = 1
                            + ((2 + d % 2) << extra)
                            + take(extra)
                    end
                    for i = 1, n do
                        output[#output + 1] = assert(output[#output - back + 1])
                    end
                end
                assert(#output <= size)
            end
        end
        assert(#output <= size)
    until final == 1
    assert(#output == size)
    return table.concat(output)
end

-- ZIP CRC32
local crc_table = {}
for i = 0, 255 do
    local value = i
    for j = 1, 8 do
        value = (value >> 1) ~ ((value & 1) == 1 and 0xedb88320 or 0)
    end
    crc_table[i] = value
end

local function crc32(data)
    local value = 0xffffffff
    for i = 1, #data do
        value = (value >> 8) ~ crc_table[(value ~ data:byte(i)) & 255]
    end
    return value ~ 0xffffffff
end

-- File reading
local function read(path)
    local file = assert(io.open(path, "rb"))
    local contents = file:read("*a")
    file:close()
    return assert(contents)
end

-- Virtual encounter package
local pack = string.pack
local unpack = string.unpack

local function build_zip(zip)
    local ending = assert(zip:find("PK\5\6", math.max(1, #zip - 65556), true), "Invalid ZIP")
    local entries = unpack("<I2", zip, ending + 10)
    local cursor = unpack("<I4", zip, ending + 16) + 1
    local files, index, total = {}, {}, 0

    local function add(name, body)
        local metadata = pack("<I2I2I2I2I2I4I4I4I2I2",
            20, 0, 0, 0, 33, crc32(body), #body, #body, #name, 0)
        local record = "PK\3\4"
            .. metadata
            .. name
            .. body
        index[#index + 1] = "PK\1\2"
            .. pack("<I2", 20)
            .. metadata
            .. pack("<I2I2I2I4I4", 0, 0, 0, 0, total)
            .. name
        files[#files + 1] = record
        total = total + #record
    end
    local source
    for i = 1, entries do
        assert(zip:sub(cursor, cursor + 3) == "PK\1\2", "Invalid ZIP directory or unsupported ZIP64")
        local flags, method = unpack("<I2I2", zip, cursor + 8)
        local crc, compressed, size, n, e, c = unpack("<I4I4I4I2I2I2", zip, cursor + 16)
        local offset = unpack("<I4", zip, cursor + 42) + 1
        local name = zip:sub(cursor + 46, cursor + 45 + n)
        local following = cursor + 46 + n + e + c
        assert(flags & 1 == 0 and zip:sub(offset, offset + 3) == "PK\3\4")
        local ln, le = unpack("<I2I2", zip, offset + 26)
        local start = offset + 30 + ln + le
        local last = start + compressed - 1
        if name == "entry.lua" then
            assert(not source and (method == 0 or method == 8), "Incompatible entry.lua")
            source = zip:sub(start, last)
            if method == 8 then source = inflate(source, size) end
            assert(crc32(source) == crc and source:find("package_build", 1, true), "Invalid entry.lua")
            if source:find("rw_battle_visuals", 1, true) then
                return zip
            end

            -- Add weather logic to the virtual encounter.
            add(name, source .. "\n" .. client)
        else
            assert(not name:match("^rw_visuals/"), "rw_visuals folder already exists")
            if flags & 8 ~= 0 then
                last = last + (zip:sub(last + 1, last + 4) == "PK\7\8" and 16 or 12)
            end
            index[#index + 1] =
                zip:sub(cursor, cursor + 41)
                .. pack("<I4", total)
                .. zip:sub(cursor + 46, following - 1)
            files[#files + 1] = zip:sub(offset, last)
            total = total + last - offset + 1
        end
        cursor = following
    end
    assert(source, "Missing entry.lua")

    -- Weather assets
    local function asset(path)
        add("rw_visuals/" .. path, read("assets/real_weather/" .. path))
    end

    -- Field effect assets
    if FIELD_EFFECTS then
        asset("thunderstorm/thunder.png")
        asset("thunderstorm/thunder.animation")
        asset("thunderstorm/thunder.ogg")
    end

    -- Weather visual assets
    if BATTLE_VISUALS then
        local weather_assets = {
            "rain", "snow", "fog", "hail", "clouds", "thunderstorm", "hailstorm",
            "snow_grains", "sandstorm", "sunny", "eclipse", "blood_moon"
        }

        for _, name in ipairs(weather_assets) do
            asset(name .. "/" .. name .. ".png")
            asset(name .. "/" .. name .. ".animation")
        end

        asset("blood_moon/blood_moon2.png")
    end
    local directory = table.concat(index)
    return table.concat(files)
        .. directory
        .. "PK\5\6"
        .. pack("<I2I2I2I2I4I4I2", 0, 0, #index, #index, #directory, total, 0)
end

-- Virtual package cache
local cache = {}

local function virtual_path(path)
    if cache[path] then return cache[path] end
    local disk = assert(path:match("^/server/(assets/.+)$"), "Invalid encounter package path")
    assert(not disk:find("..", 1, true) and not disk:find("\\", 1, true))
    local bytes = build_zip(read(disk))
    local target = "/server/assets/rw_battle/"
        .. string.format("%08x_%08x.zip", crc32(path), crc32(bytes))
    if not Net.has_asset or not Net.has_asset(target) then
        assert(Net.update_asset(target, bytes) ~= false, "Net.update_asset rejected the virtual ZIP")
        if Net.has_asset then
            assert(Net.has_asset(target), "Virtual encounter unavailable")
        end
    end
    cache[path] = target
    return target
end

-- Prepare encounter weather
function M.prepare(area_id, data)
    if data ~= nil and type(data) ~= "table" then return data end
    local layers = snapshot(area_id)

    -- Support encounters without custom data.
    if data == nil then
        if layers then
            return { rw_no_data = true, rw_battle_visuals = layers }
        end
        return nil
    end
    if not layers and not data.rw_battle_visuals then return data end
    local copy = {}
    for key, value in pairs(data) do copy[key] = value end
    copy.rw_battle_visuals = layers
    return copy
end

-- Encounter adapter
local log_ok,battle_log=pcall(function() return require("scripts/logger/logger").register_subsystem("real_weather","BATTLE") end)
function M.prepare_shared(player_id, path, data)
    local name = path:lower():match("([^/]+)$")
    if name ~= "ezencounters.zip" and name ~= "ezencounters-liberation-debuglib.zip" then return data end
    local area_id = Net.get_player_area(player_id)
    local copy = M.prepare(area_id, data)
    if log_ok then pcall(battle_log.info,battle_log,"BATTLE_WEATHER_STATIC",player_id,area_id,path,tostring(copy and copy.rw_battle_visuals~=nil)) end
    return copy
end
local function adapt(player_id, path, data)
    local area_id = Net.get_player_area(player_id)
    local copy = M.prepare(area_id, data)
    if log_ok then pcall(battle_log.info,battle_log,"BATTLE_WEATHER",player_id,area_id,path,tostring(copy and copy.rw_battle_visuals~=nil)) end
    if copy and copy.rw_battle_visuals then return virtual_path(path), copy end
    return path, copy
end

-- Encounter integration
local installed = {}

local function attach(api)
    if not api or installed[api] or type(api.initiate_encounter) ~= "function" then
        return
    end
    local original = api.initiate_encounter
    api.initiate_encounter = function(player_id, path, data, ...)
        if (data == nil or type(data) == "table")
            and type(path) == "string"
            and packages[path:lower():match("([^/]+)$")] then
            local ok, new_path, new_data = pcall(adapt, player_id, path, data)
            if ok then
                path = new_path
                data = new_data
            else
                print("[RealWeather] Starting original encounter:", tostring(new_path))
            end
        end
        if data == nil and select("#", ...) == 0 then
            return original(player_id, path)
        end
        return original(player_id, path, data, ...)
    end
    installed[api] = true
end

-- Installation
function M.install(weather)
    manager = weather or manager
    for _, api in pairs({ Net, Async }) do
        local ok, err = pcall(attach, api)
        if not ok then
            print("[RealWeather] Encounter API unavailable:", tostring(err))
        end
    end
end

M.install()
_G.__rw_battle_adapter = M
return M
