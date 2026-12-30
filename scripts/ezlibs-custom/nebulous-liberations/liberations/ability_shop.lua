-- Dedicated Liberation Ability Prog shop. The NPC itself is spawned/handled
-- by eznpcs; its synthetic Dialogue event calls this module.
-- Uses the existing MenuAPI scroll_list and its built-in gold palette.
local MenuAPI = require("scripts/net-games/menuAPI/main")
local EzMemory = require("scripts/ezlibs-scripts/ezmemory")
local Ownership = require("scripts/ezlibs-custom/nebulous-liberations/liberations/ability_ownership")
local Logger = require("scripts/logger/logger")
local log = Logger.register("nebulous-liberations"):register_subsystem("ability-shop")

local Shop = {}
Shop.EVENT_NAME = "Liberation Ability Shop"
Shop.OBJECT_TYPE = "Liberation Ability Prog"

-- Same canonical item names and descriptions as the existing eznpcs grant
-- event: preserve player inventories and Liberation ability resolution.
Shop.catalog = {
    { id = "HeroSwrd",   name = "Hero Sword",   description = "A Hero Sword Chip. Use it in Liberations!" },
    { id = "WideSwrd",   name = "Wide Sword",   description = "A Wide Sword Chip. Use it in Liberations!" },
    { id = "OldSaber",   name = "Old Saber",    description = "A Saber projection hilt, scarred with age. Use it in Liberations!" },
    { id = "Guard",      name = "Guard",        description = "Guards you and your teammates!" },
    { id = "HevyShld",   name = "Heavy Shield", description = "A heavy shield, great for defense. Use it in Liberations!" },
    { id = "HexSickle",  name = "Hex Sickle",   description = "A wicked scythe which cleaves most anything. Use it in Liberations!" },
    { id = "NumGadgt",   name = "Num Gadget",   description = "A gadget that's constantly calculating outcomes. Use it in Liberations!" },
    { id = "GutsHamr",   name = "Guts Hammer",  description = "A hammer that takes guts to wield. Use it in Liberations!" },
    { id = "ShdwShoe",   name = "Shadow Shoe",  description = "Delicate shoes that let you walk on air. Wear them in Liberations!" },
    { id = "CrosBmb",    name = "Cross Bomb",   description = "A hefty bomb to blow up panels in a plus shape. Use it in Liberations!" },
    { id = "Burner",     name = "Burner",       description = "A powerful fire blast to burn up what stands in your way. Use it in Liberations!" },
    { id = "Blaster",    name = "Blaster",      description = "A well rounded buster that fires in a T shape. Use it in Liberations!" },
    { id = "Bazooka",    name = "Bazooka",      description = "A destructive and powerful weapon. Use it in Liberations!" },
}

local by_id = {}
for _, ability in ipairs(Shop.catalog) do by_id[ability.id] = ability end

local function is_true(value)
    return value == true or value == 1 or value == "1"
        or (type(value) == "string" and value:lower() == "true")
end

function Shop.ensure_items()
    for _, item in ipairs(Shop.catalog) do
        -- Reuse the existing item ID; creating a duplicate would lose ownership.
        local id = EzMemory.get_item_id_by_name(item.id)
        if not id then EzMemory.create_or_update_item(item.id, item.description, true) end
    end
end

-- "Owned" means currently equipped; permanent unlocks are tracked separately.
function Shop.is_owned(player_id, ability_id)
    return Ownership.get_equipped(player_id) == Ownership.normalize(ability_id)
end

Shop.is_unlocked = Ownership.is_unlocked
Shop.unlock = Ownership.unlock
Shop.get_equipped = Ownership.get_equipped
Shop.is_supported = Ownership.is_supported

-- Switch inventory equipment while keeping all previously purchased/earned
-- abilities in persistent unlock memory. Existing legacy grant events use this.
function Shop.grant(player_id, ability_id)
    -- HexScyth uses the canonical HexSickle item. LongSwrd is different
    -- from HeroSwrd and remains available for legacy quiz grants only.
    local id = Ownership.normalize(ability_id)
    if not id or (not by_id[id] and id ~= "LongSwrd") then
        return false, "unknown ability: " .. tostring(ability_id)
    end
    Shop.ensure_items()
    if id == "LongSwrd" and not EzMemory.get_item_id_by_name(id) then
        EzMemory.create_or_update_item(id, "A Long Sword Chip. Use it in Liberations!", true)
    end
    return Ownership.equip(player_id, id)
end

-- Numbered properties are strings from Tiled. Cost is only charged when
-- Enable Costs is true. Omitted/zero Cost N means Free when enabled.
function Shop.read_offerings(properties)
    properties = properties or {}
    local enable_costs = is_true(properties["Enable Costs"])
    local offerings, seen = {}, {}
    for i = 1, #Shop.catalog do
        local id = properties["Ability " .. i]
        if type(id) == "string" then id = id:match("^%s*(.-)%s*$") end
        if id and id ~= "" then
            if by_id[id] and not seen[id] then
                seen[id] = true
                local raw_cost = tonumber(properties["Cost " .. i]) or 0
                local cost = math.max(0, math.floor(raw_cost))
                offerings[#offerings + 1] = {
                    id = id, name = by_id[id].name,
                    cost = enable_costs and cost or 0,
                    costs_enabled = enable_costs,
                    requires_unlock = is_true(properties["Requires Unlock " .. i]),
                }
            else
                log:warn_data("Unknown ability on Gold Prog", {
                    slot = i, ability = tostring(id),
                })
            end
        end
    end
    return offerings
end

local Darkloid=require("scripts/ezlibs-custom/nebulous-liberations/liberations/darkloid")
local tabs={"Liberation Abilities","Darkloid Abilities"}

local function order_cost(id)
    local Ability=require("scripts/ezlibs-custom/nebulous-liberations/liberations/ability")
    local n=Ability.cost_for_item(id)
    if n and n>0 then return n..(n==1 and " Order Point" or " Order Points") end
end

local function tint(r,g,b) return {r=r,g=g,b=b,color_mode=2} end
local themes={
    {bg_tint=tint(217,168,72),title_tint=tint(94,57,12),row_tint=tint(80,57,24),
     right_tint=tint(83,55,21),highlight_tint=tint(18,65,143),active_tint=tint(20,83,43)},
    {bg_tint=tint(194,169,221),title_tint=tint(65,39,86),row_tint=tint(52,37,72),
     right_tint=tint(65,37,86),highlight_tint=tint(255,246,255),active_tint=tint(52,17,86)}
}
local function apply_theme(st,header)
    local theme=themes[header.index]
    header.active_tint=theme.active_tint
    if st then
        for key,value in pairs(theme) do
            if key~="active_tint" then st[key]=value end
        end
    end
end

-- Keep gameplay help separate from the inventory item descriptions.
local guard_help="Block boss and special enemy attacks against yourself and allies within two tiles."
local descriptions={
    HeroSwrd="Win a battle to liberate three panels straight ahead.",
    WideSwrd="Win a battle to liberate three panels side by side in front of you.",
    OldSaber="Win a battle to clear two wide rows joined by a diagonal slash.",
    Guard=guard_help, HevyShld=guard_help,
    HexSickle="Win a battle to clear a row of three panels two tiles ahead and remove traps.",
    NumGadgt="Search a 3 by 2 area for items and disarm traps without liberating the panels.",
    GutsHamr="Clear up to five panels straight ahead without a battle. Items are destroyed.",
    ShdwShoe="Walk across eligible dark panels. Enemies still block your path.",
    CrosBmb="Win a battle to clear a cross of five panels and remove traps.",
    Burner="Win a battle to clear a 3 by 3 area. Traps and items are destroyed.",
    Blaster="Win a battle to clear four panels in a T shape.",
    Bazooka="Clear a 5 by 5 area without a battle. Traps and items are destroyed.",
    munition="Arm this piece for this turn. Each player hit is surrounded by dark panels, even if damage is blocked.",
    repair="Restore 20% of the selected piece's max HP. Cannot revive a piece. Once per boss phase.",
    step="Move the selected piece again before it attacks. Once per boss phase."
}

local function describe(pid,row,header)
    if not row.help then return end
    local theme=themes[header.index]
    local rows={}
    local text=require("scripts/displayer/text-layout").layout(row.help,
        {font="THICK",scale=1.25,width=167})
    for _,line in ipairs(text.pages[1]) do
        rows[#rows+1]={text=line,selectable=false,tint=theme.row_tint}
    end
    local cost=header.index==2 and row.right or row.middle
    rows[#rows+1]={text=cost or "Passive ability",selectable=false,tint=theme.active_tint}
    rows[#rows+1]={id="back",text="Back"}
    local child,err=MenuAPI.open(pid,{
        type="option_menu",title=row.text,rows=rows,
        bg_tint=theme.bg_tint,title_tint=theme.title_tint,row_tint=theme.row_tint,
        right_tint=theme.right_tint,highlight_tint=theme.highlight_tint,
        layout={centered=true,fixed_width=214,row_font="THICK",row_scale=1.25,
            row_advance=12,visible_rows=#rows,fit_all_rows=true},
        close_on_select=true,auto_cancel=false,replace_changed_glyphs=true,
    })
    if not child then log:warn_data("Ability description unavailable",{error=tostring(err)}) end
end

local function menu_rows(player_id, offerings, header)
    local rows={}
    local function add(row)
        row.single_step=true
        row.help=descriptions[row.id]
        if row.help then row.shoulder_l_hint="Press L For Description" end
        rows[#rows+1]=row
    end
    if header.index==2 then
        local active=Ownership.get_darkloid(player_id)
        header.value=active.label
        header.detail=Darkloid.points_label(active.cost)
        for _,a in ipairs(Darkloid.abilities) do
            if a.id~=active.id then add({id=a.id,text=a.label,right=Darkloid.points_label(a.cost)}) end
        end
    else
        local equipped=Shop.get_equipped(player_id)
        header.detail=order_cost(equipped or "LongSwrd")
        header.value=by_id[equipped] and by_id[equipped].name or "Long Sword"
        for _,item in ipairs(offerings) do
            if item.id~=equipped then
                local unlocked=Shop.is_unlocked(player_id,item.id)
                local supported=Shop.is_supported(item.id)
                local locked=item.requires_unlock and not unlocked
                local right
                if not supported then right="Unavailable"
                elseif unlocked then right="Unlocked"
                elseif locked then right="Locked"
                elseif item.costs_enabled then right=item.cost==0 and "Free" or item.cost.." Z" end
                add({id=item.id,text=item.name,middle=order_cost(item.id),right=right,selectable=supported and not locked})
            end
        end
    end
    add({id="cancel",text="Close"})
    return rows
end

local function player_still_here(player_id, initial_area)
    if type(Net.is_player) == "function" and not Net.is_player(player_id) then return false end
    return Net.get_player_area(player_id) == initial_area
end

function Shop.open(npc, player_id)
    return Async.create_promise(function(resolve)
        local area_id = Net.get_player_area(player_id)
        local properties = npc and npc.placeholder_custom_properties or {}
        local offerings = Shop.read_offerings(properties)
        local resolved = false
        local function finish()
            if not resolved then resolved = true; resolve(nil) end
        end
        -- Register canonical IDs and capture old inventory into persistent
        -- unlock flags before showing the shop.
        local ok, err = pcall(function()
            Shop.ensure_items()
            Ownership.sync(player_id)
        end)
        if not ok then
            log:error_data("Gold Prog item catalog unavailable", {error=tostring(err)})
            finish()
            return
        end

        -- Reserve every possible price and status so buying/equipping never
        -- changes the panel width or moves the scrollbar.
        local right_samples = {"Unavailable", "Unlocked", "Owned", "Locked", "Free"}
        for _, offer in ipairs(offerings) do
            if offer.costs_enabled then right_samples[#right_samples + 1] = tostring(offer.cost) .. " Z" end
        end
        local function show_menu()
            if not player_still_here(player_id, area_id) then finish(); return end
            local header={tabs=tabs,index=1,label="Active Ability",active_tint=themes[1].active_tint}
            local function sound(key)
                local path=MenuAPI.config[key]
                if path and Net.play_sound_for_player then pcall(Net.play_sound_for_player,player_id,path) end
            end
            local function refresh()
                MenuAPI.set_title(player_id,tabs[header.index])
                MenuAPI.set_rows(player_id,menu_rows(player_id,offerings,header),false)
            end
            local function equip(row)
                if not player_still_here(player_id,area_id) then
                    MenuAPI.close(player_id,{reason="area_changed"})
                    return
                end
                if row.id=="cancel" then
                    sound("cancel_sfx")
                    MenuAPI.close(player_id,{reason="cancel"})
                    return
                end
                if header.index==2 then
                    if Ownership.get_darkloid(player_id).id==row.id then return end
                    if Ownership.equip_darkloid(player_id,row.id) then return true end
                    MenuAPI.set_title(player_id,"Equip failed")
                    return
                end
                local selected
                for _, offer in ipairs(offerings) do
                    if offer.id == row.id then selected = offer; break end
                end
                if not selected or Shop.is_owned(player_id, row.id) then return end
                if not Shop.is_supported(row.id) then
                    MenuAPI.set_title(player_id, "Not available")
                    return
                end
                local unlocked = Shop.is_unlocked(player_id, row.id)
                if selected.requires_unlock and not unlocked then
                    MenuAPI.set_title(player_id, "Ability locked")
                    return
                end
                -- Charge only once. Re-equipping an unlocked ability is free.
                local charged = not unlocked and selected.costs_enabled and selected.cost > 0
                if charged then
                    local balance = EzMemory.get_player_money(player_id)
                    if not balance or balance < selected.cost then
                        MenuAPI.set_title(player_id, "Not enough Z")
                        return
                    end
                    if not EzMemory.spend_player_money(player_id, selected.cost) then
                        MenuAPI.set_title(player_id, "Not enough Z")
                        return
                    end
                end
                local success, grant_err = Shop.grant(player_id, row.id)
                if not success then
                    if charged then
                        EzMemory.add_player_money(player_id, selected.cost)
                    end
                    log:error_data("Gold Prog ability grant failed", {
                        player_id = player_id, ability = row.id,
                        error = tostring(grant_err),
                    })
                    MenuAPI.set_title(player_id, "Grant failed")
                    return
                end
                return true
            end
            local state,open_error=MenuAPI.open(player_id,{
                type="scroll_list",palette="gold",title=tabs[1],
                bg_tint=themes[1].bg_tint,title_tint=themes[1].title_tint,row_tint=themes[1].row_tint,
                right_tint=themes[1].right_tint,highlight_tint=themes[1].highlight_tint,
                rows=menu_rows(player_id,offerings,header),
                layout={
                    list_header=header,right_align=true,centered=true,fixed_width=214,
                    title_scale=1.1,row_scale=1.25,right_scale=1,
                    width_samples={"Heavy Shield","Dark Repair"},right_width_samples=right_samples,
                    title_width_samples={"Not available","Ability locked","Not enough Z","Grant failed"},
                    visible_rows=6, -- reserve space below the panel for the hint
                },
                close_on_select=false,hide_on_suspend=true,replace_changed_glyphs=true,
                input_policy="settings",on_close=finish,
                shoulder_l_hint={
                    palette=require("scripts/ezlibs-custom/nebulous-liberations/liberations/free_camera_palette"),
                    backdrop_texture="/server/assets/ezlibs-custom/nebulous-liberations/pulse-hint-strip.png",
                    x=4,bottom=156,max_width=106,
                    on_error=function(err) log:warn_data("Gold Prog hint unavailable",{error=tostring(err)}) end,
                },
                on_shoulder_l=function(row)
                    if row.help and player_still_here(player_id,area_id) then describe(player_id,row,header) end
                end,
                on_horizontal=function(_,_,delta,st)
                    local index=delta<0 and 1 or 2
                    if header.index~=index then
                        header.index=index
                        apply_theme(st,header)
                        refresh()
                        sound("move_sfx")
                    end
                    return true
                end,
                on_move=function() MenuAPI.set_title(player_id,tabs[header.index]) end,
                -- Handle before MenuAPI's default sound and automatic selection path.
                on_confirm=function(row)
                    if equip(row) then
                        refresh()
                        sound("choose_sfx")
                    end
                    return true
                end,
            })
            if not state then
                log:error_data("Gold Prog menu open failed", {error=tostring(open_error)})
                finish()
            end
        end

        -- Optional gold-frame welcome text, dismissed before the shop opens.
        -- The existing eznpcs Text 1 is accepted for older placed Progs.
        local welcome = properties["Welcome Text"] or properties["Text 1"]
        if type(welcome) == "string" and welcome ~= "" then
            local BNTextbox = require("scripts/net-games/bn-textbox")
            local dialogue, dialogue_error = BNTextbox.show(player_id, welcome, {
                name = "GOLD PROG",
                -- Align with the mugshot rather than the padded text region.
                nameplate_anchor = "above",
                nameplate_align = "left",
                nameplate_gap_x = -10,
                nameplate_gap_y = 63,
                -- Nameplate's bob_speed is a duration factor, not a frequency.
                nameplate_bob_amp = 4,
                nameplate_bob_speed = 0.35,
                nameplate_dur = 0.14,
                nameplate_close_dur = 0.14,
                -- Fold the gold textbox in/out alongside its nameplate.
                backdrop_animate = true,
                backdrop_open_seconds = 0.14,
                backdrop_close_seconds = 0.14,
                font = "THIN",
                text_tint = {r=145, g=95, b=20, color_mode=2},
                frame_tint = {r=207, g=160, b=58, color_mode=2},
                mugshot_texture = "/server/assets/ezlibs-assets/eznpcs/mug/prog-gold.png",
                mugshot_anim_path = "/server/assets/ezlibs-assets/eznpcs/mug/prog-gold.animation",
                on_finish = show_menu,
            })
            if not dialogue then
                log:warn_data("Gold Prog welcome dialogue unavailable", {
                    error = tostring(dialogue_error),
                })
                show_menu()
            end
        else
            show_menu()
        end
    end)
end

function Shop.register(eznpcs)
    eznpcs.add_event({
        name = Shop.EVENT_NAME,
        action = function(npc, player_id)
            return async(function()
                await(Shop.open(npc, player_id))
            end)
        end,
    })
end

return Shop
