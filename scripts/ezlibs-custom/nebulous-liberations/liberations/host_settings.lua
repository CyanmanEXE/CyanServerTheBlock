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
    local increments={}
    for i,v in ipairs(STEPS) do increments[i]={value=v,label=v} end
    local function hp_field(key,text,title,step)
        return {id=key,text=text,kind="number",min=Health.MIN,max=Health.MAX,
            reserve="Map 9999",editor_title=title,step=step,grid=true,
            format=function(value) return H.label(key,value,defaults) end,
            seed=function()
                local hp=defaults[key]
                if not hp and key=="liberator_hp" then
                    local memory=package.loaded["scripts/ezlibs-scripts/ezmemory"]
                    hp=memory and safe(memory.get_effective_player_health,pid)
                end
                return math.max(Health.MIN,math.min(Health.MAX,math.floor(tonumber(hp) or 100)))
            end}
    end
    local function fields(draft)
        local out={}
        if not opts.edit_only then
            out[#out+1]={id="mode",text="Game Mode:",kind="choice",enabled=allow_pve and allow_pvp,
                choices={{value="cooperative",label="PvE"},{value="versus",label="PvP"}}}
        end
        if draft.mode=="versus" then
            out[#out+1]=hp_field("boss_hp","Boss Max HP:","Set Boss Max HP",draft.increment)
            out[#out+1]=hp_field("liberator_hp","Liberator Max HP:","Set Liberator HP",draft.increment)
            out[#out+1]={id="increment",text="HP Increment:",kind="choice",choices=increments,reserve="1000"}
            out[#out+1]={id="reset",text="Reset Map Defaults",kind="reset",keys={"boss_hp","liberator_hp"}}
        end
        out[#out+1]={id="continue",kind="apply",text=opts.edit_only and "Apply Settings"
            or (draft.mode=="versus" and "Choose Teams" or "Ready Check")}
        out[#out+1]={id="cancel",kind="cancel",text="Cancel"}
        return out
    end
    return Menu.open_settings(pid,{
        parent=opts.parent,is_current=opts.is_current,stale_reason="stale_host_settings",
        title=opts.edit_only and "Versus Rules" or "Liberation Setup",fields=fields,
        initial={mode=mode,boss_hp=valid_hp(initial.boss_hp),liberator_hp=valid_hp(initial.liberator_hp),increment=100},
        selection_memory=opts.selection_memory,
        layout={anchor="bottom_right",balance_cursor_padding=true,counter=false,
            width_samples={"Liberator Max HP:","Reset Map Defaults"},
            right_width_samples={"Map 9999","Own HP","1000"}},
    },function(draft,reason)
        local result
        if draft then
            result={mode=draft.mode}
            if draft.mode=="versus" then
                result.boss_hp=draft.boss_hp
                result.liberator_hp=draft.liberator_hp
            end
        end
        if done then done(result,reason) end
    end)
end

return H
