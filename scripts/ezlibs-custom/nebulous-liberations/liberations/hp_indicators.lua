-- Current-HP digits for Liberation mission participants and enemies.
-- Each viewer gets private world map-element bots for other players and
-- enemies. A viewer never receives an HP indicator for their own player.
-- Enemy/boss indicators use the enemy bot origin (enemy.x, enemy.y) and hide
-- during tile movement.

local Numbers = require("scripts/net-games/world_numbers")
local GuardEffect = require("scripts/ezlibs-custom/nebulous-liberations/liberations/guard_effect")

local HPIndicators = {}

local DIGIT_ASSETS = require("scripts/ezlibs-custom/nebulous-liberations/liberations/constants").HPDigits
local CELL_WIDTH = 8 -- seven pixels of artwork plus one pixel of spacing
local DIGIT_HEIGHT = 11
local HALF_HEIGHT = math.ceil(DIGIT_HEIGHT / 2)

local function hp_digits(target)
    local maximum = target.max_health
    if target.hp == 0 or (maximum and maximum > 0 and target.hp * 4 < maximum) then
        return DIGIT_ASSETS.red
    end
    return DIGIT_ASSETS.white
end

local function provide_digits(provide, recipient)
    for _, path in ipairs(DIGIT_ASSETS.paths) do
        local ok, result = pcall(provide, recipient, path)
        if not ok or result == false then
            print("[Liberations][HPIndicators] Failed to provide " .. path
                .. " to " .. tostring(recipient) .. ": " .. tostring(result))
        end
    end
end

local ACTOR_Z_LIFT = 3
-- The damage line is 12 screen pixels above the 11px HP digits, with
-- a further +1 world Z layer (projection compensated).
local DAMAGE_VERTICAL_OFFSET = HALF_HEIGHT + 12
local DAMAGE_Z_LIFT = ACTOR_Z_LIFT + 1
local DAMAGE_SECONDS = .8
local instances_by_area = {}
local instances_by_enemy = setmetatable({}, { __mode = "k" })
local instances_by_player = {}

local function safe_id(value)
    return tostring(value):gsub("[^%w_-]", "_")
end

local function target_key(target_type, target_id)
    return target_type .. "_" .. safe_id(target_id)
end

local function label_key(target)
    local prefix=target.type=="player" and "libhp_player_" or "libhp_"
    return prefix..target.key
end

local function render_for(state,viewer,target)
    local key=label_key(target)
    if target.hidden or state.away[viewer] or state.numbers.suppressed[viewer]
        or (target.type=="player" and (target.id==viewer or state.away[target.id])) then
        state.numbers:clear_private(viewer,key)
        return
    end
    local ok,err=state.numbers:draw_private(viewer,key,target.hp,target.position,hp_digits(target))
    if not ok then
        print("[Liberations] HP label failed for "..key..": "..tostring(err or "invalid label"))
    end
end

local function render_target(state,target)
    for viewer in pairs(state.viewers) do render_for(state,viewer,target) end
end

local function redraw_viewer(state,viewer)
    for _,target in pairs(state.targets) do render_for(state,viewer,target) end
end

local function add_target(instance, target_type, target_id, hp, position, maximum)
    local state = instance and instance.hp_indicator_state
    if not state then return end

    local key = target_key(target_type, target_id)
    local target = state.targets[key]
    if not target then
        target = {
            key = key,
            type = target_type,
            id = target_id,
            hp = math.max(0, math.floor(tonumber(hp) or 0)),
            position = position or { x = 0, y = 0, z = 0 },
            hidden = false,
        }
        state.targets[key] = target
    else
        target.hp = math.max(0, math.floor(tonumber(hp) or target.hp or 0))
        if position then target.position = position end
    end
    target.max_health = tonumber(maximum)
    render_target(state, target)
end

function HPIndicators.register(instance)
    if not instance or not instance.area_id then return end
    if instance.hp_indicator_state then
        HPIndicators.destroy(instance)
    end

    local state={instance=instance,viewers={},targets={},away={}}
    state.numbers=Numbers.new(instance.area_id,{
        viewers=state.viewers,cell_width=CELL_WIDTH,offset=HALF_HEIGHT,lift=ACTOR_Z_LIFT,
    })
    state.damage=state.numbers.temporary
    instance.hp_indicator_state = state
    instances_by_area[instance.area_id] = instance

    -- Preload every possible HP numeral into the mission area and each viewer.
    -- Do this before creating the first HP bot; later HP changes can use any
    -- digit without triggering a fresh per-player asset download.
    provide_digits(Net.provide_asset, instance.area_id)
    for _, player in ipairs(instance.get_players and instance:get_players() or instance.players or {}) do
        state.viewers[player.id] = true
        instances_by_player[player.id] = instance
        provide_digits(Net.provide_asset_for_player, player.id)
    end

    for _, player in ipairs(instance.players or {}) do
        local position
        local ok, result = pcall(Net.get_player_position, player.id)
        if ok and type(result) == "table" then
            position = { x = result.x, y = result.y, z = result.z }
        else
            position = { x = player.x, y = player.y, z = player.z }
        end
        local session = instance.player_sessions and instance.player_sessions[player.id]
        add_target(instance, "player", player.id, session and session.health or 0, position,
            session and session.max_health)
    end

    for _, enemy in ipairs(instance.enemies or {}) do
        HPIndicators.add_enemy(instance, enemy)
    end
end

-- Keep the same tile center as EnemyTemplates and enemy warp destinations.
local function enemy_origin(enemy)
    return {
        x = (tonumber(enemy.x) or 0) + 0.5,
        y = (tonumber(enemy.y) or 0) + 0.5,
        z = tonumber(enemy.z) or 0,
    }
end

function HPIndicators.add_enemy(instance, enemy)
    if not instance or not enemy or not instance.hp_indicator_state then return end
    instances_by_enemy[enemy] = instance
    add_target(instance, "enemy", enemy.id, enemy.health, enemy_origin(enemy), enemy.max_health)
    local target = instance.hp_indicator_state.targets[target_key("enemy", enemy.id)]
    if target then target.object = enemy end
end

function HPIndicators.update_enemy_hp_for_enemy(enemy)
    local instance = enemy and instances_by_enemy[enemy]
    if instance then
        HPIndicators.update_enemy_hp(instance, enemy)
    end
end

function HPIndicators.update_player_hp(instance, player_id, hp)
    local state = instance and instance.hp_indicator_state
    local target = state and state.targets[target_key("player", player_id)]
    if not target then return end
    local value = math.max(0, math.floor(tonumber(hp) or 0))
    local session = instance.player_sessions and instance.player_sessions[player_id]
    local maximum = tonumber(session and session.max_health)
    if target.hp == value and target.max_health == maximum then return end
    target.hp, target.max_health = value, maximum
    render_target(state, target)
end

function HPIndicators.update_enemy_hp(instance, enemy)
    local state = instance and instance.hp_indicator_state
    if not state or not enemy then return end
    local target = state.targets[target_key("enemy", enemy.id)]
    if not target then
        HPIndicators.add_enemy(instance, enemy)
        return
    end
    local value = math.max(0, math.floor(tonumber(enemy.health) or 0))
    local maximum = tonumber(enemy.max_health)
    if target.hp == value and target.max_health == maximum then return end
    target.hp, target.max_health = value, maximum
    render_target(state, target)
end

-- Capture the actual impact position, including Guard interceptions.
function HPIndicators.show_damage(instance,target_type,target_id,amount,position)
    local state=instance and instance.hp_indicator_state
    if not state or instance.disposed or instance.versus_result then return false end
    local key=target_key(target_type,target_id)
    local target=state.targets[key]
    return state.numbers:flash(key,amount,position or (target and target.position),
        DIGIT_ASSETS.red,DAMAGE_SECONDS,DAMAGE_VERTICAL_OFFSET,DAMAGE_Z_LIFT)
end

function HPIndicators.suppress_viewer(instance,viewer_id)
    local state=instance and instance.hp_indicator_state
    if not state then return function() end end
    local release=state.numbers:suppress(viewer_id,function(viewer) redraw_viewer(state,viewer) end)
    return function(restore)
        release(restore~=false and not instance.disposed and instance.hp_indicator_state==state)
    end
end

function HPIndicators.hide_enemy(instance, enemy)
    local state = instance and instance.hp_indicator_state
    local target = state and enemy and state.targets[target_key("enemy", enemy.id)]
    if not target or target.hidden then return end
    target.hidden = true
    for viewer_id in pairs(state.viewers) do
        state.numbers:clear_private(viewer_id,label_key(target))
    end
end

function HPIndicators.show_enemy(instance, enemy)
    local state = instance and instance.hp_indicator_state
    local target = state and enemy and state.targets[target_key("enemy", enemy.id)]
    if not target then return end
    target.position = enemy_origin(enemy)
    target.hidden = false
    render_target(state, target)
end

function HPIndicators.update_enemy_position(instance, enemy)
    local state = instance and instance.hp_indicator_state
    local target = state and enemy and state.targets[target_key("enemy", enemy.id)]
    if not target then return end
    target.position = enemy_origin(enemy)
    if target.hidden then return end
    state.numbers:move(label_key(target),target.position)
end

function HPIndicators.remove_enemy(instance, enemy)
    if instance and instance.owUnits and enemy then require("scripts/ezlibs-custom/nebulous-liberations/liberations/ai/sequence").clear(instance,enemy) end
    local state = instance and instance.hp_indicator_state
    if not state or not enemy then return end
    local key = target_key("enemy", enemy.id)
    state.numbers:clear(key)
    local target = state.targets[key]
    if not target then return end
    for viewer_id in pairs(state.viewers) do
        state.numbers:clear_private(viewer_id,label_key(target))
    end
    instances_by_enemy[enemy] = nil
    state.targets[key] = nil
end

-- Add a viewer without destroying other players' labels or Guard effects.
function HPIndicators.enter_room(instance,p)
    local state=instance.hp_indicator_state
    if not state then return HPIndicators.register(instance) end
    local id=p.id
    state.viewers[id]=true
    state.away[id]=nil
    instances_by_player[id]=instance
    provide_digits(Net.provide_asset_for_player,id)
    redraw_viewer(state,id)
    local s=instance.player_sessions[id]
    add_target(instance,"player",id,s.health,{x=p.x,y=p.y,z=p.z},s.max_health)
end

function HPIndicators.remove_player(instance, player_id)
    if instance then GuardEffect.remove_player(instance,player_id) end
    local state = instance and instance.hp_indicator_state
    if not state then return end
    local key = target_key("player", player_id)
    state.numbers:clear(key)
    local target = state.targets[key]
    if target then
        for viewer_id in pairs(state.viewers) do
            state.numbers:clear_private(viewer_id,label_key(target))
        end
        state.targets[key] = nil
    end

    state.numbers:forget(player_id)
    state.away[player_id]=nil
    state.viewers[player_id] = nil
    if instances_by_player[player_id] == instance then
        instances_by_player[player_id] = nil
    end
end

function HPIndicators.destroy(instance)
    GuardEffect.destroy(instance)
    local state = instance and instance.hp_indicator_state
    if not state then return end
    state.numbers:dispose()
    for _,target in pairs(state.targets) do
        if target.object then instances_by_enemy[target.object]=nil end
    end
    instances_by_area[instance.area_id] = nil
    for player_id in pairs(state.viewers) do
        if instances_by_player[player_id] == instance then
            instances_by_player[player_id] = nil
        end
    end
    instance.hp_indicator_state = nil
end

-- Move every viewer's private HP bots with the player's authoritative position.
Net:on("player_move", function(event)
    local instance = instances_by_player[event.player_id]
    local state = instance and instance.hp_indicator_state
    local target = state and state.targets[target_key("player", event.player_id)]
    if not target then return end

    target.position = {
        x = tonumber(event.x) or target.position.x or 0,
        y = tonumber(event.y) or target.position.y or 0,
        z = tonumber(event.z) or target.position.z or 0,
    }

    state.numbers:move(label_key(target),target.position)
end)

Net:on("player_area_transfer", function(event)
    local instance = instances_by_player[event.player_id]
    local state = instance and instance.hp_indicator_state
    if not state then return end
    local pid=event.player_id
    local key=target_key("player",pid)
    local target=state.targets[key]
    if Net.get_player_area(pid)~=instance.area_id then
        state.away[pid]=true
        state.numbers:clear(key)
        state.numbers:forget(pid)
        if target then render_target(state,target) end
        GuardEffect.remove_player(instance,pid)
        return
    end
    local returning=state.away[pid]
    state.away[pid]=nil
    if returning then redraw_viewer(state,pid) end
    if not target then return end
    local ok,position=pcall(Net.get_player_position,pid)
    if ok and type(position)=="table" then
        target.position={x=position.x,y=position.y,z=position.z}
    end
    if returning then render_target(state,target)
    else state.numbers:move(label_key(target),target.position) end
end)

return HPIndicators
