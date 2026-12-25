local Flicker=require("scripts/ezlibs-custom/nebulous-liberations/liberations/panel_flicker")
-- Create normal mission panels using the same visible object + collision
-- object pair consumed by Mission:remove_panel and Shadowstep.
local root="scripts/ezlibs-custom/nebulous-liberations/liberations/"
local kind=require(root.."constants").PanelTypes.DarkPanel
local position=require(root.."guard_effect").player_position
local mask=require("scripts/combatAPI/shapes").make({shape_type="surround",radius=1})
local log=require("scripts/logger/logger").register("nebulous-liberations"):register_subsystem("dark-munition")
local M={}

local function key(x,y,z)
    return ("%d:%d:%d"):format(math.floor(x),math.floor(y),math.floor(z))
end

local function eligible_row(m,x,y,z)
    local style=m.dark_panel_style
    local layer=m.panels[z+1]
    local row=layer and layer[y+1]
    if not row or x<0 or x>=style.columns or row[x+1] then return end
    local ok,tile=pcall(Net.get_tile,m.area_id,x,y,z)
    if not ok or type(tile)~="table" or (tonumber(tile.gid) or 0)<=0 then return end

    return row
end

local function place(m,x,y,z)
    local row=eligible_row(m,x,y,z)
    if not row then return end
    local style=m.dark_panel_style
    local function object(gid)
        return {name="",type=kind,visible=true,x=x+style.dx,y=y+style.dy,z=z,layer=z,
            width=style.width,height=style.height,custom_properties={},data={type="tile",gid=gid}}
    end
    local visual=object(style.gid)
    local panel=object(style.collision)
    local made,id=pcall(Net.create_object,m.area_id,visual)
    if not made or not id then
        log:warn_data("Dark panel visual failed",{area_id=m.area_id,x=x,y=y,z=z,error=tostring(id)})
        return
    end
    panel.visual_object_id=id
    panel.visual_gid=style.gid
    panel.source_type=kind
    local solid,collision=pcall(Net.create_object,m.area_id,panel)
    if not solid or not collision then
        pcall(Net.remove_object,m.area_id,id)
        log:warn_data("Dark panel collision failed",{area_id=m.area_id,x=x,y=y,z=z,error=tostring(collision)})
        return
    end
    panel.id=collision
    panel.enemy_config=style.enemy_config
    row[x+1]=panel
end

local function occupied(m,except)
    local blocked={}
    local function reserve(p)
        if p and p.x and p.y and p.z then blocked[key(p.x,p.y,p.z)]=true end
    end
    for _,e in ipairs(m.enemies) do if e~=except then reserve(e) end end
    for _,s in pairs(m.player_sessions) do
        reserve(s.player)
        reserve(position(s.player))
    end
    return blocked,reserve
end

function M.spread(m,attacker,records)
    local blocked,reserve=occupied(m,attacker)
    local centers={}
    for _,r in ipairs(records or {}) do
        local s=r.original_session or r.damage_session
        reserve(r.guard_origin)
        if s and s.player and m.player_sessions[s.player.id]==s and s.health>0
            and (not s.is_active or s:is_active()) and m.combat:allows(attacker,s,"Opponent") then
            -- An interceptor returns to its own tile. Use the attack's actual
            -- impact point and protect both that tile and the return tile.
            local p=r.visual_position or position(s.player)
            if p then
                reserve(p)
                centers[#centers+1]=p
            end
        end
    end
    m.pending_dark=m.pending_dark or {}
    local pending,cells=m.pending_dark,{}
    for _,p in ipairs(centers) do
        for i,line in ipairs(mask) do
            for j,hit in ipairs(line) do
                if hit==1 then
                    local x,y,z=math.floor(p.x)+j-2,math.floor(p.y)+i-2,math.floor(p.z)
                    local k=key(x,y,z)
                    if not blocked[k] then
                        blocked[k]=true
                        -- Only the attacking piece is exempt from occupancy.
                        -- Other actors, Guard returns and impact centers stay protected.
                        if not pending[k] and eligible_row(m,x,y,z) then
                            pending[k]=true
                            cells[#cells+1]={x=x,y=y,z=z,key=k}
                        end
                    end
                end
            end
        end
    end
    local phase=m.phase
    Flicker.play(m,"dark-panel",cells,function(commit)
        for _,p in ipairs(cells) do pending[p.key]=nil end
        if not commit or m.phase~=phase or not m.darkloid or m.darkloid.munition~=attacker then return end
        local now=occupied(m,attacker)
        for _,p in ipairs(cells) do
            if not now[p.key] then place(m,p.x,p.y,p.z) end
        end
    end)
end

return M
