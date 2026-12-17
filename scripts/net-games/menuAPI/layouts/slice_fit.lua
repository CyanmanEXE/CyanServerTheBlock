-- Shared fit policy for all measured MenuAPI panels (virtual coordinates).
-- The core renderer remains opt-in; themes may choose a compact header.
local M = {}

M.keys = {
    "slice_fit_x", "slice_fit_y", "slice_fit_padding",
    "header_slice_fit_x", "header_slice_fit_y", "header_slice_fit_padding",
    "body_slice_fit_x", "body_slice_fit_y", "body_slice_fit_padding",
}

local function setting(layout, panel, key)
    local value = layout[panel .. "_" .. key]
    if value == nil then value = layout[key] end
    if value == nil then value = layout["default_" .. panel .. "_" .. key] end
    return value
end

function M.metrics(layout, border, track)
    local result = {}
    for _, name in ipairs({"header", "body"}) do
        local fx = setting(layout, name, "slice_fit_x") == true
        local fy = setting(layout, name, "slice_fit_y") == true
        local pad = tonumber(setting(layout, name, "slice_fit_padding"))
        if not pad or pad ~= pad or pad == math.huge or pad == -math.huge then pad = 3 end
        -- Use half-virtual-pixel steps and reserve at least one pixel per border.
        pad = math.max(1, math.min(border + 2, math.floor(pad * 2) / 2))
        local p = {
            fit_x = fx, fit_y = fy,
            pad_x = fx and pad or border + 2,
            pad_y = fy and pad or border + 2,
            min_w = fx and 1.5 or 2 * border + 1,
            min_h = fy and 1.5 or 2 * border + 1,
        }
        -- The separate 5-slice scrollbar still has fixed 7px end pieces.
        -- Reserve a positive track segment on each side of the panel seam.
        if track then p.min_h = math.max(p.min_h, (name == "header" and border or 2 * border) + 0.5) end
        result[name] = p
    end
    result.min_w = math.max(result.header.min_w, result.body.min_w)
    return result
end

-- Reserve the measured content area so the art is allowed to compress around
-- it, rather than letting the center grow only after the text overflows.
function M.draw_options(metrics, name, width, height, tint)
    local out = {}
    for key, value in pairs(tint) do out[key] = value end
    if not metrics then return out end
    local p = metrics[name]
    out.fit_x, out.fit_y = p.fit_x, p.fit_y
    if p.fit_x then out.min_inner_width = math.max(1, (width - 2 * p.pad_x) * 2) end
    if p.fit_y then out.min_inner_height = math.max(1, (height - 2 * p.pad_y) * 2) end
    return out
end

function M.signature(metrics)
    if not metrics then return "" end
    local fields = {}
    for _, name in ipairs({"header", "body"}) do
        local p = metrics[name]
        for _, key in ipairs({"fit_x", "fit_y", "pad_x", "pad_y"}) do
            fields[#fields + 1] = tostring(p[key])
        end
    end
    return table.concat(fields, "|")
end

function M.profile_layout(layout, profile)
    local result = {}
    for key, value in pairs(layout) do result[key] = value end
    for _, key in ipairs(M.keys) do
        if layout["profile_" .. key] ~= nil then result[key] = layout["profile_" .. key] end
        if profile[key] ~= nil then result[key] = profile[key] end
    end
    return result
end

return M
