-- One native sink and one print hook per server Lua environment.
local key = '__onb_diagnostics_printer_v1'
local existing = rawget(_G, key)
if existing then return existing end

local cfg = require('scripts/diagnostics/config')
local native = print
local enabled = cfg.printing_on ~= false
local colors = cfg.console_colors ~= false
local capture = cfg.log_prints == true and cfg.debugging_on ~= false
local stream, capturing, warned
local P = {}
local codes = {
    black=30, red=31, green=32, yellow=33, blue=34, magenta=35, cyan=36, white=37,
    gray=90, bright_red=91, bright_green=92, bright_yellow=93, bright_blue=94,
    bright_magenta=95, bright_cyan=96, bright_white=97,
}
local levels = {debug='gray', info='cyan', warn='yellow', error='bright_red'}

function P.is_enabled() return enabled end
function P.set_enabled(value)
    assert(type(value)=='boolean', 'printing requires a boolean')
    enabled = value
end

local function join(...)
    local parts = {}
    for i=1,select('#', ...) do parts[i] = tostring((select(i,...))) end
    return table.concat(parts, '\t')
end

-- Internal logger output must never flow back into the console log.
local function write(name, text)
    local code = colors and codes[name]
    if code then native('\27['..code..'m'..text..'\27[0m')
    else native(text) end
end
function P.logger_output(level, message)
    if enabled then write(levels[level], message) end
end

local function record(text)
    if not stream then
        stream = require('scripts/logger/logger').register('console', {
            console=false, maxBufferSize=1, logIfChanged=false
        })
        stream._printer_sink = true
    end
    -- Do not persist ANSI styling, even for manually styled messages.
    stream:info((text:gsub('\27%[[%d;]*m','')))
end

local function output(name, ...)
    if not enabled and not capture then return end
    if not capture and (not colors or not codes[name]) then
        native(...)
        return
    end
    local text = join(...)
    if enabled then write(name, text) end
    if capture and not capturing then
        capturing = true
        local ok = pcall(record, text)
        capturing = false
        if not ok and not warned then
            warned = true
            P.logger_output('warn','[printer] Could not save console output')
        end
    end
end

function P.print(...) output(nil, ...) end
function P.color(name, ...) output(name, ...) end
rawset(_G,key,P)
_G.print = P.print
return P
