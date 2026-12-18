-- All dimensions in physical (480x320) pixels. SlicedPanel draws children
-- from their natural sizes; a fixed envelope and space_between distribute
-- extra width equally to either side of the text.
local M = {}

function M.measure(labels, icons, ui, screen_w, screen_h)
    local text_w, text_h, icon_w, icon_h = 0, 0, 0, 0
    for _, label in pairs(labels) do
        text_w = math.max(text_w, label.width)
        text_h = math.max(text_h, label.height)
    end
    for _, icon in pairs(icons) do
        icon_w = math.max(icon_w, (tonumber(icon.width) or 16) * ui.ROLE_ICON_SCALE)
        icon_h = math.max(icon_h, (tonumber(icon.height) or 16) * ui.ROLE_ICON_SCALE)
    end
    local child_pad = ui.ROLE_PANEL_CHILD_PADDING
    local width = 2 * ui.ROLE_PANEL_PADDING.horizontal + 6 * child_pad
        + 2 * icon_w + text_w + 2 * ui.ROLE_ICON_GAP
    local height = 2 * ui.ROLE_PANEL_PADDING.vertical + 2 * child_pad
        + math.max(text_h, icon_h)
    -- Round to even physical pixels so the backdrop's center stays exact.
    width, height = math.ceil(width / 2) * 2, math.ceil(height / 2) * 2
    return {width=width, height=height, x=math.max(0, (screen_w-width)/2),
        y=math.max(0, math.min(ui.ROLE_PANEL_Y, screen_h-height))}
end

-- Use the actual renderer's sprite definitions for measurement; synthetic
-- fixtures can supply the same Builder/SlicedPanel interface offline.
function M.build(Displayer, TextLayout, player_id, panel_id, role, style, Config)
    local ui = Config.UI
    local icons, labels = {}, {}
    for _, name in ipairs({"Kicker", "Defender"}) do
        local state = name == "Kicker" and ui.ROLE_ICON_STATE_KICKER or ui.ROLE_ICON_STATE_DEFENDER
        icons[name] = Displayer.Builder.spriteDef(
            Config.ASSETS.ROLE_ICONS_TEXTURE, Config.ASSETS.ROLE_ICONS_ANIMATION,
            state, {sx=1, sy=1})
        local metrics = TextLayout.measure(name, {font="THICK", scale=ui.ROLE_TEXT_SCALE})
        labels[name] = {width=metrics.width * 2, height=metrics.height * 2}
    end
    -- Measure BOTH roles with the same actual sprite definitions the panel
    -- will render. The frame size stays identical even if one icon is wider.
    local screen_w, screen_h = Displayer:getScreenDimensions()
    local bounds = M.measure(labels, icons, ui, screen_w, screen_h)

    local function make_icon_child()
        return Displayer.Builder.panelSpritesChild({icons[role]}, {
            sprite_scale=ui.ROLE_ICON_SCALE, columns=1,
            column_spacing=0, row_spacing=0, sprite_align="center", valign="middle",
        })
    end

    local options = Displayer.Builder.rowPanelOptions({
        auto_size=false, width=bounds.width, height=bounds.height,
        padding=ui.ROLE_PANEL_PADDING, child_padding=ui.ROLE_PANEL_CHILD_PADDING,
        main_axis_spacing=ui.ROLE_ICON_GAP,
        -- Equal spare space pushes icons to the padded edges. The two icons
        -- of any given role are identical, so the text is exactly centered.
        main_axis_alignment="space_between", cross_axis_alignment="center",
        z=101, slice_scale=ui.ROLE_PANEL_SLICE_SCALE,
        children={
            make_icon_child(),
            Displayer.Builder.panelTextChild(role, {
                font="THICK", scale=ui.ROLE_TEXT_SCALE,
                color={r=255,g=255,b=255,a=255},
                -- The fixed panel positions this measured text child; asking
                -- TextLayout to center inside its available width as well
                -- would apply a second alignment offset.
                halign="left", valign="middle",
            }),
            make_icon_child(),
        },
    })
    local panel, err = Displayer.SlicedPanel.createWithChildren(
        player_id, panel_id, bounds.x, bounds.y, style, options)
    if not panel then return nil, err end
    local w, h = panel:getSize()
    if w ~= bounds.width or h ~= bounds.height then
        Displayer.SlicedPanel.remove(player_id, panel_id)
        return nil, "role panel size mismatch"
    end
    return panel
end

return M
