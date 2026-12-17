local logger = require('scripts/logger/logger').register('helpers')
local helpers = {}
local ezutil = require('scripts/ezlibs-scripts/utils/ezutil')
local urlencode = require('scripts/ezlibs-scripts/urlencode')
local ezcache = require('scripts/ezlibs-scripts/ezcache')
local locks = {}
local locks_by_player = {}

function async(p)
    local co = coroutine.create(p)
    return Async.promisify(co)
end

function await(v) return Async.await(v) end

function first_value_from_table(tbl)
    local first_index
    for i, value in pairs(tbl) do
        if type(i) == "number" and (first_index == nil or i < first_index) then
            first_index = i
        end
    end
    if first_index then return tbl[first_index] end
    return next(tbl) and select(2, next(tbl)) or nil
end

function get_table_length(tbl)
    return ezutil.table_count(tbl)
end

function helpers.indexOf(array, value)
    for i, v in ipairs(array) do
        if v == value then
            return i
        end
    end
    return nil
end

function helpers.extract_numbered_properties(object,property_prefix)
    local out_table = {}
    for key, value in pairs(object.custom_properties or {}) do
        if type(key) == "string" and key:sub(1, #property_prefix) == property_prefix then
            local index = tonumber(key:sub(#property_prefix + 1))
            if index and index >= 1 and index % 1 == 0 and value ~= "" and value ~= nil then
                out_table[index] = value
            end
        end
    end
    return out_table
end

function helpers.clear_table(tbl)
    local count = #tbl
    for i = 0, count do
        tbl[i] = nil
    end
end

function helpers.create_bbs_option(text,id)
    if id == nil then
        id = text
    end
    return {id= text, read= true, title=text, author= ""}
end

function helpers.deep_copy(orig)
    return ezutil.deep_copy(orig)
end

function helpers.split(string, delimiter)
    local table = {}
    for tag, line in string:gmatch('([^' .. delimiter .. ']+)') do
        table[#table + 1] = tag
    end
    return table
end

function helpers.get_safe_player_secret(player_id)
    local player_secret = Net.get_player_secret(player_id)
    local secert_substr = player_secret:sub(2, 32)
    return urlencode.string(secert_substr)
end

function helpers.safe_require(script_path)
    local status, err = pcall(function() require(script_path) end)
    if status == true then
        return require(script_path)
    else
        if string.find(err, "module '" .. script_path .. "' not found") then
            logger:warn("(safe_require) no script found at " .. script_path)
        else
            logger:warn("(safe_require) error loading script " .. script_path)
            logger:warn("(safe_require) reason " .. err)
        end
    end
end

function helpers.date_string_to_timestamp(date_string)
    local current_date = os.date("*t")
    local date_parts = helpers.split(date_string," ")
    if #date_parts < 6 then
        return nil
    end
    local date_part_keys = {"sec","min","hour","day","month","year"}
    for index, value in ipairs(date_parts) do
        if value ~= "*" then
            local date_part_key = date_part_keys[index]
            current_date[date_part_key] = tonumber(value)
        end
    end
    return os.time{year=current_date.year, month=current_date.month, day=current_date.day, hour=current_date.hour, min=current_date.min, sec=current_date.sec}
end

function helpers.is_now_before_date(date_string)
    local timestamp_a = os.time()
    local timestamp_b = helpers.date_string_to_timestamp(date_string)
    if timestamp_b and timestamp_a < timestamp_b then
        return true
    end
    return false
end

function helpers.position_overlaps_something(position,area_id)
    local player_ids = Net.list_players(area_id)

    for i = 1, #player_ids, 1 do
        local player_pos = Net.get_player_position(player_ids[i])
        if
            math.abs(player_pos.x - position.x) < position.size and
            math.abs(player_pos.y - position.y) < position.size and
            player_pos.z == position.z
        then
            return true
        end
    end

    return false
end

function helpers.get_lock(player_id,lock_id,timeout)
    if locks[lock_id] == nil then
        if not locks_by_player[player_id] then
            locks_by_player[player_id] = {}
        end
        local lock = {
            release=function()
                if locks_by_player[player_id] then
                    locks_by_player[player_id][lock_id] = nil
                end
                locks[lock_id] = nil
            end
        }
        locks_by_player[player_id][lock_id] = lock
        locks[lock_id] = lock
        if timeout then
            Async.sleep(timeout).and_then(function ()
                lock.release()
            end)
        end
        return lock
    end
    return false
end

function helpers.read_item_information(area_id, item_object_id)
    local item_info_object = ezcache.get_object_by_id_cached(area_id,item_object_id)
    if not item_info_object then
        logger:warn("[helpers] missing item object " .. tostring(item_object_id) .. " in " .. tostring(area_id))
        return false
    end
    local item_props = item_info_object.custom_properties or {}
    local item = {}
    item.name = item_props["Name"]
    item.amount = tonumber(item_props["Amount"] or 1)
    item.description = item_props["Description"] or "???"
    item.type = item_props["Type"] or (item_info_object.type == "keyitem" and "keyitem" or "item")
    item.price = tonumber(item_props["Price"] or 999999)
    if (item.type == "keyitem" or item.type == "item" ) and not item.name then
        logger:warn("[helpers] item "..item_object_id.." needs a 'Name'")
        return false
    end
    if item.type == "keyitem" and item.description == "???" then
        logger:warn("[helpers] key item "..item_object_id.."("..item.name..") should have a 'Description'")
        return false
    end
    return item
end

-- ============================================================================
-- Cross‑platform directory creation
-- ============================================================================
function helpers.ensure_directory(path)
    -- Remove trailing slashes for mkdir command
    local dir = path:gsub("[/\\]+$", "")
    if dir == "" then return end

    -- Try LuaFileSystem first
    local has_lfs, lfs = pcall(require, "lfs")
    if has_lfs then
        local attr = lfs.attributes(dir)
        if not attr then
            local ok, err = pcall(lfs.mkdir, dir)
            if ok then
                logger:info("[helpers] Created directory:", dir)
            else
                logger:warn("[helpers] Warning: Could not create directory", dir, "error:", err)
            end
        elseif attr.mode ~= "directory" then
            logger:warn("[helpers] Warning:", dir, "exists but is not a directory.")
        end
        return
    end

    -- Fallback: use os.execute with platform detection
    local command
    if package.config:sub(1,1) == '\\' then -- Windows
        command = 'if not exist "' .. dir .. '" mkdir "' .. dir .. '"'
    else -- Unix-like
        command = 'mkdir -p "' .. dir .. '"'
    end
    local success = pcall(os.execute, command)
    if success then
        logger:info("[helpers] Created directory via os.execute:", dir)
    else
        logger:warn("[helpers] Warning: Could not create directory", dir, "via os.execute. Please create it manually.")
    end
end

Net:on("player_disconnect", function(event)
    if locks_by_player[event.player_id] then
        for lock_id, lock in pairs(locks_by_player[event.player_id]) do
            lock.release()
        end
    end
end)

return helpers