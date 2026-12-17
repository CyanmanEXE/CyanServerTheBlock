-- Map-facing recruitment. EzParty owns social state; EzLobby owns activity state.
-- Require this module from a custom script to open the same lightweight prompts.
local Party = require("scripts/ezlibs-scripts/ezparty")
local Lobby = require("scripts/ezlibs-scripts/ezlobby")
local Emotes = require("scripts/libs/emotes")
local I = {}
local enabled_areas, boards, prompts, party_regions = {}, {}, {}, {}
local registered, elapsed = false, 0

local function net(name, ...)
    if Net and type(Net[name]) == "function" then
        local ok, value = pcall(Net[name], ...)
        if ok then return value end
    end
end
local function area_of(pid)
    if net("is_player", pid) == true then return net("get_player_area", pid) end
end
local function name(pid) return net("get_player_name", pid) or "Player" end
local function bool(v, default)
    if v == nil then return default == true end
    return v == true or v == 1 or v == "1" or (type(v) == "string" and v:lower() == "true")
end
local function prop(area) return net("get_area_custom_properties", area) or {} end
local function config(area)
    local p, fallback = prop(area), enabled_areas[area] or {}
    return { actor=bool(p["Party Area"], fallback.actor),
        tile=bool(p["Party Tile Prompt"], fallback.tile) }
end
-- Runtime opt-in (e.g. Liberation Waiting Area). Explicit map flags win.
function I.enable_area(area, opts)
    if type(area) ~= "string" or area == "" then return false end
    opts = opts or {}
    enabled_areas[area] = { actor=opts.actor ~= false, tile=opts.tile == true }
    return true
end
function I.disable_area(area) enabled_areas[area] = nil end
function I.is_party_area(area) return config(area).actor end

-- A Party Area Trigger is a rectangle referenced by a gate (or registered by
-- a trusted script). It uses the server's world/tile coordinates and elevation.
-- Half-open bounds make a nine-tile rectangle cover exactly nine tile indices.
local function region_contains(area, region_id, pid)
    local region = party_regions[area] and party_regions[area][tostring(region_id)]
    if not region or area_of(pid) ~= area then return false end
    local pos = net("get_player_position", pid)
    return type(pos) == "table" and type(pos.x) == "number" and type(pos.y) == "number"
        and (tonumber(pos.z) or 0) == region.z
        and pos.x >= region.x and pos.x < region.x + region.w
        and pos.y >= region.y and pos.y < region.y + region.h
end

function I.is_player_in_party_region(pid, region_id)
    local area = area_of(pid)
    return area ~= nil and region_contains(area, region_id, pid) or false
end

function I.get_player_party_regions(pid)
    local area = area_of(pid)
    local result = {}
    for id in pairs((area and party_regions[area]) or {}) do
        if region_contains(area, id, pid) then result[#result+1] = id end
    end
    table.sort(result)
    return result
end

function I.is_player_in_party_area(pid)
    local area = area_of(pid)
    return area ~= nil and (config(area).actor or #I.get_player_party_regions(pid) > 0) or false
end

local function shared_region(area, a, b)
    for _, id in ipairs(I.get_player_party_regions(a)) do
        if region_contains(area, id, b) then return id end
    end
end

-- The invitation ID stays in EzParty, with optional recruitment-region metadata.
-- The interaction layer alone interprets the geometry.
local function invite_in_scope(invite, area, recipient, region_id)
    return (not invite.area_id or invite.area_id == area)
        and (not region_id or region_contains(area, region_id, invite.from))
        and (not invite.recruitment_region_id
            or (region_contains(area, invite.recruitment_region_id, recipient)
                and region_contains(area, invite.recruitment_region_id, invite.from)))
end

local function available(pid, area, check_widget)
    return Lobby.is_available(pid, {area_id=area, check_widget=check_widget})
end
-- A leader is the local recruitment anchor. A party associated with an
-- activity cannot be changed by these prompts, even if another member is idle.
local function party_available(party, area)
    if not party or not party.leader_id or not available(party.leader_id, area, false) then
        return false
    end
    for _, m in ipairs(party.members) do
        if m.online and not available(m.player_id, nil, false) then return false end
    end
    return true
end
local function joinable(party, area, region_id)
    return party and party.visibility == "public" and #party.members < party.max_members
        and party_available(party, area)
        and (not region_id or region_contains(area, region_id, party.leader_id))
end

-- Return only copies of joinable public parties in this area.
function I.list_joinable(player_id, region_id)
    local area = area_of(player_id)
    local result = {}
    if not area or Party.get_for_player(player_id) or not available(player_id, area, false)
        or (region_id and not region_contains(area, region_id, player_id)) then return result end
    for _, p in ipairs(Party.list("public")) do
        if joinable(p, area, region_id) then result[#result+1] = p end
    end
    return result
end

local function emote(viewer, actor, value)
    if area_of(viewer) and area_of(viewer) == area_of(actor) then
        net("exclusive_player_emote", viewer, actor, value)
    end
end
local function cheer(pid, actor)
    emote(pid, actor, Emotes.HAPPY); emote(actor, pid, Emotes.HAPPY)
    emote(pid, pid, Emotes.HAPPY); emote(actor, actor, Emotes.HAPPY)
end

local function valid(ctx)
    return prompts[ctx.pid] == ctx and area_of(ctx.pid) == ctx.area
        and available(ctx.pid, ctx.area, false)
        and (not ctx.region_id or region_contains(ctx.area, ctx.region_id, ctx.pid))
end
local function message(ctx, msg)
    if not valid(ctx) then return false end
    if ctx.mug then
        Async.await(Async.message_player(ctx.pid, msg, ctx.mug.texture_path, ctx.mug.animation_path))
    else
        Async.await(Async.message_player(ctx.pid, msg))
    end
    return valid(ctx)
end
local function quiz(ctx, a, b, c)
    if not valid(ctx) then return nil end
    local promise
    if c and ctx.mug then
        promise = Async.quiz_player(ctx.pid, a, b, c, ctx.mug.texture_path, ctx.mug.animation_path)
    elseif c then promise = Async.quiz_player(ctx.pid, a, b, c)
    else promise = Async.quiz_player(ctx.pid, a, b) end
    local response = Async.await(promise)
    if valid(ctx) then return response end
end
local function confirm(ctx, msg)
    if not message(ctx, msg) then return nil end
    local choice = quiz(ctx, "Yes", "No")
    if choice == 0 then return true end
    if choice == 1 then return false end
    return nil
end
-- One prompt per player. Revalidate after every yield; never apply responses
-- from an old map, disconnected player, or player now in an activity.
local function run(pid, opts, action)
    opts = opts or {}
    local area = area_of(pid)
    if not area or prompts[pid] or not available(pid, area, not opts.npc_dialogue) then return nil end
    local region_id = opts.region_id and tostring(opts.region_id)
    if region_id and not region_contains(area, region_id, pid) then return nil end
    local ctx = {pid=pid, area=area, mug=opts.mug, region_id=region_id}
    prompts[pid] = ctx
    return Async.promisify(coroutine.create(function()
        local ok, err = pcall(action, ctx)
        if prompts[pid] == ctx then prompts[pid] = nil end
        if not ok then print("[ezparty-interactions] Prompt failed: "..tostring(err)) end
    end))
end

local function accept(ctx, invite)
    if not valid(ctx) then return end
    local current = Party.get_invite(invite.from, ctx.pid)
    local p = current and Party.get(current.party_id)
    if not current or current.id ~= invite.id or not party_available(p, ctx.area)
        or not invite_in_scope(current, ctx.area, ctx.pid, ctx.region_id) then
        message(ctx, "That invitation is no longer available.")
        return
    end
    local joined, err = Party.accept(ctx.pid, invite.id)
    if joined then cheer(ctx.pid, invite.from); message(ctx, "Party joined!")
    else message(ctx, err or "Unable to join.") end
end

local function join(ctx, party_id)
    if not valid(ctx) then return end
    local p = Party.get(party_id)
    if not joinable(p, ctx.area, ctx.region_id) then message(ctx, "That party is no longer available."); return end
    local joined, err = Party.join(ctx.pid, party_id)
    if joined then cheer(ctx.pid, p.leader_id); message(ctx, "Party joined!")
    else message(ctx, err or "Unable to join.") end
end

local function manage(ctx, initial)
    local leader = initial.leader_id == ctx.pid
    local visibility = initial.visibility
    local choice
    if leader then
        choice = quiz(ctx, "Leave party",
            visibility == "public" and "Go private" or "Go public", "Cancel")
    else choice = quiz(ctx, "Leave party", "Cancel") end
    if choice == nil then return end
    local current = Party.get_for_player(ctx.pid)
    if not current or current.id ~= initial.id then return end
    -- Management applies to the exact party shown, not one joined meanwhile.
    -- Leader/location are required only for recruitment, not voluntary leaving.
    if choice == 0 then
        if not confirm(ctx, "Leave your current party?") then return end
        current = Party.get_for_player(ctx.pid)
        if not current or current.id ~= initial.id then return end
        for _, m in ipairs(current.members) do
            if m.online and not available(m.player_id, nil, false) then
                message(ctx, "Your party is busy. Try again after the activity."); return
            end
        end
        local ok, err = Party.leave(ctx.pid)
        message(ctx, ok and "You left the party." or (err or "Unable to leave."))
    elseif choice == 1 and leader then
        if not party_available(current, ctx.area) or current.leader_id ~= ctx.pid
            or current.visibility ~= visibility then message(ctx, "Party details changed."); return end
        local ok, err = Party.set_visibility(ctx.pid, visibility == "public" and "private" or "public")
        message(ctx, ok and (visibility == "public" and "Recruitment closed." or "Recruitment open!")
            or (err or "Unable to change recruitment."))
    end
end

local function browse(ctx)
    local candidates = {}
    for _, invite in ipairs(Party.list_invites()) do
        if invite.to == ctx.pid and invite_in_scope(invite, ctx.area, ctx.pid, ctx.region_id) then
            local p = Party.get(invite.party_id)
            if p and p.leader_id == invite.from and #p.members < p.max_members
                and party_available(p, ctx.area) then
                candidates[#candidates+1] = {invite=invite, party=p}
            end
        end
    end
    table.sort(candidates, function(a,b) return a.invite.id < b.invite.id end)
    local seen = {}
    for _, item in ipairs(candidates) do seen[item.party.id] = true end
    for _, p in ipairs(I.list_joinable(ctx.pid, ctx.region_id)) do
        if not seen[p.id] then candidates[#candidates+1] = {party=p} end
    end
    if #candidates == 0 then message(ctx, "No available parties nearby."); return end
    -- Native three-choice pages, not a persistent universal party menu.
    for index, item in ipairs(candidates) do
        local p = item.party
        if not message(ctx, name(p.leader_id).."'s party ("..#p.members.."/"..p.max_members..")"
            ..(item.invite and " - Invitation" or "").." ["..index.."/"..#candidates.."]") then return end
        local choice = quiz(ctx, "Join", index < #candidates and "Next" or "Close", "Cancel")
        if choice == 0 then
            if item.invite then accept(ctx, item.invite) else join(ctx, p.id) end
            return
        end
        if choice ~= 1 then return end
    end
end
function I.prompt(player_id, opts)
    return run(player_id, opts, function(ctx)
        local own = Party.get_for_player(ctx.pid)
        if own then manage(ctx, own); return end
        local choice = quiz(ctx, "Join party", "Create party", "Cancel")
        if choice == 0 then browse(ctx)
        elseif choice == 1 then
            local p, err = Party.create(ctx.pid, {visibility="public"})
            message(ctx, p and "Party created! Nearby players can join." or (err or "Unable to create party."))
        end
    end)
end

local function nearby_players(pid, actor)
    local a, b = net("get_player_position", pid), net("get_player_position", actor)
    if not a or not b or type(a.x) ~= "number" or type(a.y) ~= "number"
        or type(b.x) ~= "number" or type(b.y) ~= "number" then return false end
    return (tonumber(a.z) or 0) == (tonumber(b.z) or 0)
        and math.max(math.abs(math.floor(a.x)-math.floor(b.x)),
            math.abs(math.floor(a.y)-math.floor(b.y))) <= 1
end
function I.handle_actor_interaction(pid, actor, button)
    local area = area_of(pid)
    if button ~= 0 or not area or actor == pid
        or area_of(actor) ~= area or not nearby_players(pid, actor) then return false end
    local region_id
    if not config(area).actor then
        region_id = shared_region(area, pid, actor)
        if not region_id then return false end
    end
    run(pid, {region_id=region_id}, function(ctx)
        if not available(actor, ctx.area, false) then message(ctx, "That player is busy."); return end
        if Party.same_party(pid, actor) then message(ctx, "Already in your party."); return end
        local incoming = Party.get_invite(actor, pid)
        if incoming then
            if not invite_in_scope(incoming, ctx.area, pid, ctx.region_id) then
                message(ctx, "That invitation is for another recruitment region."); return
            end
            local answer = confirm(ctx, "Join "..name(actor).."'s party?")
            if answer == true then accept(ctx, incoming)
            elseif answer == false and valid(ctx) then Party.decline(pid, incoming.id) end
            return
        end
        if Party.get_invite(pid, actor) then message(ctx, "Invitation already sent."); return end
        local own, other = Party.get_for_player(pid), Party.get_for_player(actor)
        if other then
            if not own and joinable(other, ctx.area, ctx.region_id) then
                if confirm(ctx, "Join "..name(other.leader_id).."'s party?") then join(ctx, other.id) end
            else message(ctx, "That player already belongs to a party.") end
            return
        end
        if own and (own.leader_id ~= pid or not party_available(own, ctx.area)
            or #own.members >= own.max_members) then
            message(ctx, "Your party cannot recruit right now."); return
        end
        if not confirm(ctx, "Recruit "..name(actor).."?") then return end
        local current = Party.get_for_player(pid)
        if (own and (not current or own.id ~= current.id)) or (not own and current)
            or (current and not party_available(current, ctx.area))
            or not available(actor, ctx.area, false)
            or (ctx.region_id and not region_contains(ctx.area, ctx.region_id, actor)) then
            message(ctx, "Recruitment details changed."); return
        end
        local invite, err = Party.invite(pid, actor, {area_id=ctx.area, recruitment_region_id=ctx.region_id})
        if invite then emote(actor, pid, Emotes.QUESTION); message(ctx, "Invitation sent!")
        else message(ctx, err or "Unable to invite.") end
    end)
    return true
end

function I.handle_tile_interaction(pid, x, y, z, button)
    local area = area_of(pid)
    if button ~= 0 or not area or not config(area).tile then return false end
    I.prompt(pid)
    return true
end

function I.register_board(area, object)
    if not area or not object or object.id == nil then return false end
    boards[area] = boards[area] or {}
    boards[area][tostring(object.id)] = true
    return true
end
function I.handle_object_interaction(pid, object_id, button)
    local area = area_of(pid)
    if button ~= 0 or not area or not boards[area] or not boards[area][tostring(object_id)] then return false end
    local object = net("get_object_by_id", area, object_id)
    if not object or (object.type ~= "Party Recruitment Board" and object.class ~= "Party Recruitment Board") then return false end
    -- Only real, nearby board objects on the player's current floor.
    local pos = net("get_player_position", pid)
    if not pos or type(pos.x) ~= "number" or type(pos.y) ~= "number"
        or (tonumber(pos.z) or 0) ~= (tonumber(object.z) or 0)
        or not tonumber(object.x) or not tonumber(object.y) then return true end
    local x, y = tonumber(object.x), tonumber(object.y)
    local w, h = math.max(0, tonumber(object.width) or 0), math.max(0, tonumber(object.height) or 0)
    if pos.x < x-1.5 or pos.x > x+w+1.5 or pos.y < y-1.5 or pos.y > y+h+1.5 then return true end
    I.prompt(pid)
    return true
end

function I.register_trigger(area, object)
    local triggers = require("scripts/ezlibs-scripts/eztriggers/eztriggers")
    return triggers.add_tile_interaction_trigger(area, object, 0, function(pid)
        I.prompt(pid)
        return true
    end)
end

-- Gate-controlled regional recruitment. An unreferenced Tiled rectangle is
-- inert; the gate calls this API after resolving its object reference.
function I.register_party_area(area, object)
    if type(area) ~= "string" or area == "" or not object or object.id == nil
        or (object.type ~= "Party Area Trigger" and object.class ~= "Party Area Trigger")
        or not object.data or object.data.type ~= "rect" then
        return false, "Expected a Party Area Trigger rectangle in this map."
    end
    local x, y, w, h = tonumber(object.x), tonumber(object.y), tonumber(object.width), tonumber(object.height)
    local z = tonumber(object.z) or 0
    if not x or not y or not w or not h or w <= 0 or h <= 0 then
        return false, "Party Area Trigger needs positive rectangle dimensions."
    end
    local id = tostring(object.id)
    local tile = bool((object.custom_properties or {})["Party Tile Prompt"], true)
    party_regions[area] = party_regions[area] or {}
    local old = party_regions[area][id]
    if old then
        if old.x == x and old.y == y and old.w == w and old.h == h and old.z == z and old.tile == tile then
            return true -- more than one gate may reference the same region
        end
        return false, "Party Area Trigger already has different geometry or settings."
    end
    if tile then
        local triggers = require("scripts/ezlibs-scripts/eztriggers/eztriggers")
        local ok, err = triggers.add_tile_interaction_trigger(area, object, 0, function(pid)
            if not region_contains(area, id, pid) then return false end
            I.prompt(pid, {region_id=id})
            return true
        end)
        if not ok then return false, err end
    end
    party_regions[area][id] = {x=x,y=y,w=w,h=h,z=z,tile=tile}
    return true
end

function I.unregister_party_area(area, region_id)
    local id = tostring(region_id)
    local region = party_regions[area] and party_regions[area][id]
    if not region then return false end
    if region.tile then
        require("scripts/ezlibs-scripts/eztriggers/eztriggers").remove_tile_interaction_trigger(area, id)
    end
    party_regions[area][id] = nil
    if next(party_regions[area]) == nil then party_regions[area] = nil end
    return true
end

function I.handle_player_transfer(pid) prompts[pid] = nil end
function I.handle_player_disconnect(pid) prompts[pid] = nil end
function I.on_tick(dt)
    elapsed = elapsed + (tonumber(dt) or 0)
    if elapsed < 1 then return end
    elapsed = 0
    for _, invite in ipairs(Party.list_invites()) do
        local area = invite.area_id
        if area and area_of(invite.from) == area and area_of(invite.to) == area
            and invite_in_scope(invite, area, invite.to)
            and (config(area).actor or shared_region(area, invite.from, invite.to)) then
            emote(invite.to, invite.from, Emotes.QUESTION)
        end
    end
end
function I.register(npcs)
    if registered then return end
    registered = true
    local registry = require("scripts/ezlibs-scripts/object_registry")
    registry.register_handler("Party Recruitment Trigger", function(area, object)
        local ok, err = I.register_trigger(area, object)
        if not ok then print("[ezparty-interactions] Invalid trigger "..tostring(area).."/"..tostring(object.id)..": "..tostring(err)) end
    end)
    -- A gate resolves the cached rectangle by its Tiled object reference.
    -- These metadata objects must not remain client-interactable.
    registry.register_handler("Party Area Trigger", function() end)
    -- Boards must remain real map objects so the client can interact with them.
    registry.register_handler("Party Recruitment Board", I.register_board, false)
    npcs.add_event({name="Party Recruitment", action=function(npc, pid, dialogue)
        return I.prompt(pid, {npc_dialogue=true, mug=npcs.get_dialogue_mugshot(npc, pid, dialogue)})
    end})
end
return I
