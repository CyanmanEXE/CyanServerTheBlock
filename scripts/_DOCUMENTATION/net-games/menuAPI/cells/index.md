# Roster cells and multi-column selection

Use `Menu.cell_rows(items, options)` with dynamic option menus. The default is a passive two-column display. Enable individual selection with `interactive=true`. The builder returns an array of physical rows. Append ordinary actions such as Back after the last row.

```lua
local Menu=require("scripts/net-games/menuAPI/main")
local function pick(pid,items)
    local rows=Menu.cell_rows(items,{columns=2,interactive=true})
    rows[#rows+1]={id="back",text="Back"}
    return Menu.select(pid,{
        type="option_menu",title="Choose Member",rows=rows,
        visible_rows=4,auto_cancel=false,layout={fixed_width=190},
        vertical_navigation_priority=true,
    })
end
```

Pass an ordered list of cells. For example, a cell can be `{id="member:24",text="Alex",right="2",enabled=true}`. The promise resolves with the selected ID or nil on cancellation. Handle the Back ID as an action. Give every cell and action a distinct, stable string or numeric ID across the entire menu. For mutable seats include the membership token in the ID. Never identify someone by display name.

## Interaction

- Left and Right skip disabled cells and stop at the row edges. Up and Down use regular list navigation, preferring the same column or the nearest available cell. A partial last row needs no padding.
- Set enabled=false or selectable=false on a cell to skip it. Fully passive rows still support browse scrolling. The scrollbar counts physical rows. Set scrollbar_include on the builder options to override participation for the group.
- on_confirm and on_select receive the cell, physical row index and state. on_move receives the physical row index, cell and state. Menu.focused_cell(state) returns the focused cell and column, or the ordinary row without a column.
- Rebuild using Menu.live and build_rows for changing rosters. The view checks the focused ID again before Confirm. Use selection_memory to restore on reopen. Always check current permissions in the game before applying an action.

## Appearance

Use text, tint, highlight_tint, right, right_tint and right_highlight_tint for labels. Set icon_texture, icon_anim, icon_state, icon_scale, icon_width, icon_height, icon_y_offset and icon_tint for an optional portrait. Portrait tint stays independent of focus.

Use trailing_icons for status sprites. Each entry accepts texture_path, animation_path, anim_state, width, height, scale, enabled, tint, disabled_tint and color_mode. Dimensions are native pixels. The shared renderer defaults to color mode 2. Disabled actions use the disabled tint. Reserve enough space for the portrait, icons and value in each column. Long labels shorten with an ellipsis. On narrow cells content that cannot fit can be omitted.

## Party integration and live checks

Party and lobby overviews retain two passive columns. Pass kick_columns=2 to ezparty-menu.select or ezparty-menu.kick_menu to opt into two-column member selection. The default picker remains a list. ActivityAPI still validates the host and membership token.

1. Open a full roster and verify the green leader, portrait placement, text and last unpaired member.
2. With the two-column picker enabled, move right, confirm, check the name and cancel twice. Verify the parent is restored with no leftover graphics.
3. Have the focused member leave before confirmation. Verify another member cannot be kicked by that input.
4. Check the Liberation commander move and attack icons after spending each action. Confirm the solo PvE Ready screen still launches.
