-- Only a local draft. The waiting ActivityAPI lobby remains the authority
-- once the host confirms; cancel never mutates party/lobby/health state.
local H={}
local P="scripts/ezlibs-custom/nebulous-liberations/liberations/"
local STEPS={1,10,100,1000}
local Health=require(P.."versus_health")
local valid_hp=Health.valid_hp
local function safe(fn,...)
    if type(fn)~="function" then return nil end
    local ok,result=pcall(fn,...)
    if ok then return result end
end

-- Read the same sources as Mission:spawn_boss, without spawning anything.
-- If the authored boss cannot be resolved, say "Map HP" rather than guessing.
function H.defaults(area)
    local boss=valid_hp(safe(Net.get_area_custom_property,area,"Versus Boss HP"))
    local liberator=valid_hp(safe(Net.get_area_custom_property,area,"Versus Liberator HP"))
    if not boss then
        local ok,value=pcall(function()
            local Constants=require(P.."constants")
            local Config=require(P.."enemy_config")
            local Templates=require(P.."enemy_templates")
            for _,id in ipairs(Net.list_objects(area) or {}) do
                local obj=Net.get_object_by_id(area,id)
                local props=obj and obj.custom_properties or {}
                if obj and (obj.type=="Boss Dark Panel" or (props.Boss and props.Boss~="")) then
                    local cfg=Config.resolve(area,obj,Constants.CustomProperties.BossHealthOverride,"Boss")
                    local name=props[Constants.CustomProperties.Boss]
                    if not name and obj.type=="Boss Dark Panel" then name=cfg.template_name end
                    if not name or name=="" then return nil end
                    local template=Templates[tostring(name)]
                    -- Config.resolve includes the legacy Boss Health Override
                    -- and the referenced Bot Config/area defaults.
                    return cfg.max_hp or (template and template.max_health)
                end
            end
        end)
        if ok and type(value)=="number" and value>0 and value<math.huge then boss=value end
    end
    return {boss_hp=boss,liberator_hp=liberator}
end

function H.label(key,value,defaults)
    local manual=valid_hp(value)
    if manual then return tostring(manual) end
    local fallback=defaults and defaults[key]
    if fallback then return "Map "..tostring(fallback) end
    return key=="liberator_hp" and "Own HP" or "Map HP"
end

-- Quick adjustment follows the configured grid, not an offset from the
-- current value. The exact editor still accepts every integer in range.
-- In particular, 1 -> 100 and 9999 -> 9900 for a 100 HP increment.
local function step_hp(value,step,delta)
    local next_hp=value
    if delta>0 then
        next_hp=(math.floor(value/step)+1)*step
    elseif delta<0 then
        next_hp=(math.ceil(value/step)-1)*step
    end
    return math.max(Health.MIN,math.min(Health.MAX,next_hp))
end

local function next_step(old,delta)
    for i,v in ipairs(STEPS) do
        if v==old then return STEPS[(i-1+delta)%#STEPS+1] end
    end
    return 100
end

-- opts: mission, allow_pve, allow_pvp, edit_only, initial, is_current,
-- parent (exact MenuAPI state for lobby edits), defaults (optional snapshot).
-- done(settings,reason) receives a new table after closing, or nil.
function H.open(pid,opts,done)
    opts=opts or {}
    local Menu=require("scripts/net-games/menuAPI/main")
    if Menu.get_state(pid)~=opts.parent then return nil,"Another menu owns input." end
    local allow_pve=not opts.edit_only and opts.allow_pve==true
    local allow_pvp=opts.allow_pvp==true
    if not allow_pve and not allow_pvp then return nil,"No available Liberation mode." end
    local initial=opts.initial or {}
    local mode=opts.edit_only and "versus" or initial.mode
    if mode~="versus" and mode~="cooperative" then mode=allow_pve and "cooperative" or "versus" end
    if mode=="versus" and not allow_pvp then mode="cooperative" end
    if mode=="cooperative" and not allow_pve then mode="versus" end
    local defaults=opts.defaults or H.defaults(opts.mission)
    local draft={boss_hp=valid_hp(initial.boss_hp),liberator_hp=valid_hp(initial.liberator_hp)}
    local step=100
    local committed,finished
    local function current()
        return not opts.is_current or not not opts.is_current()
    end
    local function seed(key)
        local hp=draft[key] or defaults[key]
        if not hp and key=="liberator_hp" then
            local memory=package.loaded["scripts/ezlibs-scripts/ezmemory"]
            hp=memory and safe(memory.get_effective_player_health,pid)
        end
        return math.max(Health.MIN,math.min(Health.MAX,math.floor(tonumber(hp) or 100)))
    end
    local function rows()
        local out={}
        if not opts.edit_only then
            out[#out+1]={id="mode",text="Game Mode:",value=mode=="versus" and "PvP" or "PvE",
                selectable=allow_pve and allow_pvp,
                adjust=allow_pve and allow_pvp and {kind="choice",choices={"PvE","PvP"}} or nil}
        end
        if mode=="versus" then
            for _,field in ipairs({{"boss_hp","Boss Max HP:"},{"liberator_hp","Liberator Max HP:"}}) do
                -- A custom horizontal handler maps the display/default
                -- sentinel to a numeric draft. MenuAPI draws aligned arrows.
                out[#out+1]={id=field[1],text=field[2],value=H.label(field[1],draft[field[1]],defaults),
                    adjust={kind="number",min=Health.MIN,max=Health.MAX,reserve="Map 9999"}}
            end
            out[#out+1]={id="increment",text="HP Increment:",value=step,adjust={kind="choice",choices=STEPS,reserve="1000"}}
            out[#out+1]={id="reset",text="Reset Map Defaults"}
        end
        out[#out+1]={id="continue",text=opts.edit_only and "Apply Settings" or (mode=="versus" and "Choose Teams" or "Ready Check")}
        out[#out+1]={id="cancel",text="Cancel"}
        return out
    end
    local function refresh(st)
        if Menu.get_state(pid)==st then Menu.set_rows(pid,rows(),true) end
    end
    local function check(st)
        if Menu.get_state(pid)~=st then return false end
        if current() then return true end
        Menu.close(pid,{reason="stale_host_settings"})
        return false
    end
    local function cycle_mode()
        if allow_pve and allow_pvp then mode=mode=="versus" and "cooperative" or "versus" end
    end
    return Menu.open(pid,{
        type="option_menu",title=opts.edit_only and "Versus Rules" or "Liberation Setup",rows=rows(),
        visible_rows=4,auto_cancel=false,close_on_select=false,input_policy="settings",
        selection_memory=opts.selection_memory,
        vertical_navigation_priority=true,replace_changed_glyphs=true,
        layout={anchor="bottom_right",balance_cursor_padding=true,counter=false,
            width_samples={"Liberator Max HP:","Reset Map Defaults"},
            right_width_samples={"Map 9999","Own HP","1000"}},
        on_horizontal=function(row,_,delta,st)
            if not check(st) then return true end
            local key=row.id
            if key=="mode" then cycle_mode()
            elseif key=="increment" then step=next_step(step,delta)
            elseif key=="boss_hp" or key=="liberator_hp" then
                draft[key]=step_hp(seed(key),step,delta)
            else return true end
            refresh(st)
            return true
        end,
        on_confirm=function(row,_,st)
            if not check(st) then return true end
            local key=row.id
            if key=="mode" then cycle_mode();refresh(st)
            elseif key=="increment" then step=next_step(step,1);refresh(st)
            elseif key=="boss_hp" or key=="liberator_hp" then
                Menu.open_number(pid,{
                    title=key=="boss_hp" and "Set Boss Max HP" or "Set Liberator HP",
                    value=seed(key),min=Health.MIN,max=Health.MAX,is_current=current,
                },function(value)
                    if not check(st) then return end
                    if value~=nil then draft[key]=valid_hp(value);refresh(st) end
                end)
            elseif key=="reset" then
                draft.boss_hp=nil;draft.liberator_hp=nil;refresh(st)
            elseif key=="continue" then
                committed={mode=mode}
                if mode=="versus" then
                    committed.boss_hp=draft.boss_hp;committed.liberator_hp=draft.liberator_hp
                end
                Menu.close(pid,{reason="select"})
            elseif key=="cancel" then Menu.close(pid,{reason="cancel"}) end
            return true
        end,
        on_close=function(reason)
            if finished then return end
            finished=true
            if done then done(reason=="select" and current() and committed or nil,reason) end
        end,
    })
end

return H
