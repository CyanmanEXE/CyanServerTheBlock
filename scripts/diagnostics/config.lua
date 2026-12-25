-- Read only the root config. Never take a deletion path or command from it.
local function load_config()
    local chunk, err = loadfile('debug-config.lua', 't', {})
    if not chunk then error(err, 0) end
    local cfg = chunk()
    if type(cfg) ~= 'table' then error('expected a returned table', 0) end
    for _, key in ipairs({'debugging_on', 'fresh_logs_on_boot', 'printing_on', 'console_colors', 'log_prints'}) do
        if cfg[key] ~= nil and type(cfg[key]) ~= 'boolean' then
            error(key .. ' must be true or false', 0)
        end
    end
    return cfg
end

local ok, cfg = pcall(load_config)
if not ok then
    print('[logger] Could not read debug-config.lua. Keeping existing logs. ' .. tostring(cfg))
    cfg = {}
end
return cfg
