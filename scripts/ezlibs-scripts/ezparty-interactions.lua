-- Map-facing recruitment. EzParty owns social state; EzLobby owns activity state.
-- Require this module from a custom script to open the same lightweight prompts.
local Party = require("scripts/activityAPI/party")
local Lobby = require("scripts/activityAPI/lobby")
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
    return { actor=not fallback.block_actor and bool(p["Party Area"], fallback.actor),
        tile=bool(p["Party Tile Prompt"], fallback.tile), activity=fallback.activity, mission_area_id=fallback.mission_area_id, selector=fallback.selector,max_members=fallback.max_members }
end
-- Runtime opt-in. Explicit map flags win except for an explicit menu-only
-- whole-map restriction (which must survive later gate registration).
function I.enable_area(area, opts)
    if type(area) ~= "string" or area == "" then return false end
    opts = opts or {}
    enabled_areas[area] = { actor=opts.actor ~= false, tile=opts.tile == true, activity=opts.activity, mission_area_id=opts.mission_area_id, selector=opts.selector,max_members=opts.max_members,
        block_actor=opts.block_actor==true or (enabled_areas[area] or {}).block_actor==true }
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
    return area ~= nil and (config(area).actor or (enabled_areas[area] or {}).block_actor==true or #I.get_player_party_regions(pid) > 0) or false
end

-- Menu-only regions veto direct recruitment even if a map-wide Party Area
-- or an overlapping gate would otherwise allow it. Check BOTH participants.
local function actor_recruitment_blocked(area, pid)
    if (enabled_areas[area] or {}).block_actor then return true end
    for id, region in pairs(party_regions[area] or {}) do
        if not region.actor and region_contains(area, id, pid) then return true end
    end
    return false
end

local function direct_recruitment_blocked(area, a, b)
    return actor_recruitment_blocked(area, a) or actor_recruitment_blocked(area, b)
end

local function shared_region(area, a, b)
    for _, id in ipairs(I.get_player_party_regions(a)) do
        if party_regions[area][id].actor and region_contains(area, id, b) then return id end
    end
end

-- The invitation ID stays in EzParty, with optional recruitment-region metadata.
-- The interaction layer alone interprets the geometry.
local function scope(area, region_id, opts)
    local s=region_id and party_regions[area] and party_regions[area][tostring(region_id)] or config(area)
    opts=opts or {}
    return {activity=opts.activity or s.activity or "social",mission_area_id=opts.mission_area_id or s.mission_area_id,selector=opts.selector or s.selector,max_members=opts.max_members or s.max_members}
end
local function matches(p,s)
    return p and (p.activity or "social")==s.activity and (not s.mission_area_id or p.mission_area_id==s.mission_area_id)
end
local function invite_in_scope(invite, area, recipient, region_id)
    return (not invite.area_id or invite.area_id == area)
        and (not region_id or region_contains(area, region_id, invite.from))
        and (not invite.recruitment_region_id
            or (region_contains(area, invite.recruitment_region_id, recipient)
                and region_contains(area, invite.recruitment_region_id, invite.from)))
end

local function available(pid, area, check_widget, activity)
    return Lobby.is_available(pid, {area_id=area, check_widget=check_widget,switch_activity=activity})
end
local function can_enter(pid,area,s)
    return Party.can_enter_activity(pid,s.activity,{area_id=area})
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
function I.list_joinable(player_id, region_id, opts)
    local area = area_of(player_id)
    local result = {}
    if not area or (region_id and not region_contains(area, region_id, player_id)) then return result end
    local s=scope(area,region_id,opts)
    if not can_enter(player_id,area,s) then return result end
    for _, p in ipairs(Party.list("public")) do
        if matches(p,s) and joinable(p, area, region_id) then result[#result+1] = p end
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
        and available(ctx.pid, ctx.area, false,ctx.scope.activity)
        and (not ctx.region_id or region_contains(ctx.area, ctx.region_id, ctx.pid))
        and (not ctx.actor_id or (area_of(ctx.actor_id)==ctx.area
            and not direct_recruitment_blocked(ctx.area,ctx.pid,ctx.actor_id)))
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
    if not area or prompts[pid] then return nil end
    local region_id = opts.region_id and tostring(opts.region_id)
    if region_id and not region_contains(area, region_id, pid) then return nil end
    local s=scope(area,region_id,opts)
    if not available(pid,area,not opts.npc_dialogue,s.activity) then return nil end
    local ctx = {scope=s,pid=pid, area=area, mug=opts.mug, region_id=region_id, actor_id=opts.actor_id, party_filter=opts.party_filter, menu_options=opts.menu_options}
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
    if not current or current.id ~= invite.id or not matches(p,ctx.scope) or not party_available(p, ctx.area)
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
    if not matches(p,ctx.scope) or not joinable(p, ctx.area, ctx.region_id) then message(ctx, "That party is no longer available."); return end
    local joined, err = Party.join(ctx.pid, party_id)
    if joined then cheer(ctx.pid, p.leader_id); message(ctx, "Party joined!")
    else message(ctx, err or "Unable to join.") end
end

-- Public parties and explicitly invited private parties in the current scope.
function I.list_visible(player_id, region_id, filter, opts)
    local area=area_of(player_id)
    local candidates,seen={},{}
    if not area or (region_id and not region_contains(area,region_id,player_id)) then return candidates end
    local s=scope(area,region_id,opts)
    local own=Party.get_for_player(player_id)
    local function add(p,invite)
        if not matches(p,s) or seen[p.id] or not p.leader_id or (not s.selector and area_of(p.leader_id)~=area and not Party.same_party(player_id,p.leader_id))
            or (not s.selector and region_id and not region_contains(area,region_id,p.leader_id) and not Party.same_party(player_id,p.leader_id))
            or (filter and not filter(p)) then return end
        seen[p.id]=true
        candidates[#candidates+1]={party=p,invite=invite,is_own=own~=nil and own.id==p.id,
            joinable=can_enter(player_id,area,s) and #p.members<p.max_members and party_available(p,area)}
    end
    for _,invite in ipairs(Party.list_invites()) do
        if invite.to==player_id and invite_in_scope(invite,area,player_id,region_id) then
            local p=Party.get(invite.party_id)
            if p and p.leader_id==invite.from then add(p,invite) end
        end
    end
    if own then add(own) end
    for _,p in ipairs(Party.list('public')) do add(p) end
    table.sort(candidates,function(a,b)
        if a.is_own~=b.is_own then return a.is_own end
        return a.party.id<b.party.id
    end)
    return candidates
end
local function browse(ctx)
    local function candidates() return I.list_visible(ctx.pid,ctx.region_id,ctx.party_filter,ctx.scope) end
    local function current(id)
        if not valid(ctx) then return nil end
        for _,item in ipairs(candidates()) do if item.party.id==id then return item end end
    end
    local options={}
    for k,v in pairs(ctx.menu_options or {}) do options[k]=v end
    options.valid=function() return valid(ctx) end
    options.candidates=candidates
    options.get_actions=function()
        local own=Party.get_for_player(ctx.pid)
        local actions={}
        if can_enter(ctx.pid,ctx.area,ctx.scope) then
            actions[#actions+1]={id='__create',text='Create party',action=true}
            actions[#actions+1]={id='__private_code',text='Join Private Party',action=true}
        end
        if own and not matches(own,ctx.scope) then actions[#actions+1]={id="__leave_other",text="Leave current party",action=true} end
        return actions
    end
    options.join_private=function(code)
        if not valid(ctx) or not can_enter(ctx.pid,ctx.area,ctx.scope) then return false,"Party unavailable" end
        local joined,err=Party.join_by_code(ctx.pid,code,function(p)
            return matches(p,ctx.scope) and party_available(p,ctx.area)
                and (ctx.scope.selector or not ctx.region_id or region_contains(ctx.area,ctx.region_id,p.leader_id))
                and (not ctx.party_filter or ctx.party_filter(p))
        end)
        if not joined then return false,err end
        cheer(ctx.pid,joined.leader_id)
        return true
    end
    options.options_for=function(id)
        local rows={}
        if not valid(ctx) then return rows end
        local own=Party.get_for_player(ctx.pid)
        local item=current(id)
        if id=='__leave_other' and own then rows[1]={id='leave',text='Leave party'}
        elseif id=='__create' and can_enter(ctx.pid,ctx.area,ctx.scope) then rows[1]={id='create',text=own and 'Switch & create' or 'Create party'}
        elseif item and own and own.id==id then
            rows[1]={id='leave',text='Leave party'}
            if own.leader_id==ctx.pid then rows[2]={id=own.visibility=='public' and 'private' or 'public',text=own.visibility=='public' and 'Go private' or 'Go public'} end
        elseif item and item.joinable then rows[1]={id='join',text=own and 'Switch & join' or 'Join party'}
        else rows[1]={id='unavailable',text='Unavailable',enabled=false} end
        return rows
    end
    options.apply=function(id,choice)
        if not valid(ctx) then return false,'Recruitment area or availability changed.' end
        local own=Party.get_for_player(ctx.pid)
        local item=current(id)
        if choice=='create' and id=='__create' and can_enter(ctx.pid,ctx.area,ctx.scope) then
            local created,err=Party.create(ctx.pid,{visibility='public',activity=ctx.scope.activity,mission_area_id=ctx.scope.mission_area_id,max_members=ctx.scope.max_members})
            return created,err
        elseif choice=='leave' and id=='__leave_other' and own then
            for _,m in ipairs(own.members) do if m.online and not available(m.player_id,nil,false) then return false,'A party member is busy.' end end
            return Party.leave(ctx.pid)
        elseif choice=='join' then
            if not can_enter(ctx.pid,ctx.area,ctx.scope) then return false,'Party or player is unavailable.' end
            if not item then return false,'That party is no longer in recruitment range.' end
            if #item.party.members>=item.party.max_members then return false,'Party is full.' end
            if not item.joinable then return false,'Party or player is unavailable.' end
            local joined,err
            if item.invite then joined,err=Party.accept(ctx.pid,item.invite.id)
            elseif joinable(item.party,ctx.area,not ctx.scope.selector and ctx.region_id or nil) then joined,err=Party.join(ctx.pid,id)
            else return false,'That party is no longer joinable.' end
            if not joined then return false,err or 'Unable to join party.' end
            local actual=Party.get_for_player(ctx.pid)
            if not actual or actual.id~=id then return false,'Party membership was not registered.' end
            cheer(ctx.pid,item.party.leader_id)
            return true
        elseif own and own.id==id and item then
            for _,m in ipairs(own.members) do
                if m.online and not available(m.player_id,nil,false) then return false,'A party member is busy.' end
            end
            if choice=='leave' then return Party.leave(ctx.pid)
            elseif (choice=='public' or choice=='private') and own.leader_id==ctx.pid and party_available(own,ctx.area) then
                return Party.set_visibility(ctx.pid,choice)
            end
        end
        return false,'Party action is no longer available.'
    end
    Async.await(require('scripts/ezlibs-scripts/ezparty-menu').select(ctx.pid,candidates(),options))
end
function I.browse(player_id,opts) return run(player_id,opts,browse) end
function I.prompt(player_id,opts) return run(player_id,opts,browse) end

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
        or area_of(actor) ~= area or not nearby_players(pid, actor)
        or direct_recruitment_blocked(area,pid,actor) then return false end
    local region_id = shared_region(area,pid,actor)
    if not region_id and not config(area).actor then return false end
    run(pid, {region_id=region_id,actor_id=actor}, function(ctx)
        if not available(actor, ctx.area, false,ctx.scope.activity) then message(ctx, "That player is busy."); return end
        if Party.same_party(pid, actor) and matches(Party.get_for_player(pid),ctx.scope) then message(ctx, "Already in your party."); return end
        local incoming = Party.get_invite(actor, pid)
        if incoming and matches(Party.get(incoming.party_id),ctx.scope) then
            if not invite_in_scope(incoming, ctx.area, pid, ctx.region_id) then
                message(ctx, "That invitation is for another recruitment region."); return
            end
            local answer = confirm(ctx, "Join "..name(actor).."'s party?")
            if answer == true then accept(ctx, incoming)
            elseif answer == false and valid(ctx) then Party.decline(pid, incoming.id) end
            return
        end
        local outgoing=Party.get_invite(pid, actor)
        if outgoing and matches(Party.get(outgoing.party_id),ctx.scope) then message(ctx, "Invitation already sent."); return end
        local own, other = Party.get_for_player(pid), Party.get_for_player(actor)
        if other and other.activity==ctx.scope.activity then
            if can_enter(pid,ctx.area,ctx.scope) and matches(other,ctx.scope) and joinable(other, ctx.area, ctx.region_id) then
                if confirm(ctx, "Join "..name(other.leader_id).."'s party?") then join(ctx, other.id) end
            else message(ctx, "That player already belongs to a party.") end
            return
        end
        if own and own.activity==ctx.scope.activity and (not matches(own,ctx.scope) or own.leader_id ~= pid or not party_available(own, ctx.area)
            or #own.members >= own.max_members) then
            message(ctx, "Your party cannot recruit right now."); return
        end
        if not confirm(ctx, "Recruit "..name(actor).."?") then return end
        local current = Party.get_for_player(pid)
        if (own and (not current or own.id ~= current.id)) or (not own and current)
            or (current and current.activity==ctx.scope.activity and (not matches(current,ctx.scope) or not party_available(current, ctx.area)))
            or not can_enter(actor,ctx.area,ctx.scope)
            or (ctx.region_id and not region_contains(ctx.area, ctx.region_id, actor)) then
            message(ctx, "Recruitment details changed."); return
        end
        local invite, err = Party.invite(pid, actor, {area_id=ctx.area, recruitment_region_id=ctx.region_id,party_options={activity=ctx.scope.activity,mission_area_id=ctx.scope.mission_area_id,max_members=ctx.scope.max_members}})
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

-- Gate/NPC-controlled regional recruitment. An unreferenced rectangle is
-- inert. opts.actor=false makes a registered region menu-only.
function I.register_party_area(area, object, opts)
    opts=opts or {}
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
    local actor = opts.actor ~= false
    party_regions[area] = party_regions[area] or {}
    local old = party_regions[area][id]
    if old then
        if old.x == x and old.y == y and old.w == w and old.h == h and old.z == z and old.tile == tile then
            -- Actor opt-out wins for shared rectangles regardless of registration
            -- order. Keep the existing scope conflict check for the tile menu.
            old.actor = old.actor and actor
            if old.activity==opts.activity and old.mission_area_id==opts.mission_area_id and old.selector==opts.selector and old.max_members==opts.max_members then
                return true
            end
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
    party_regions[area][id] = {x=x,y=y,w=w,h=h,z=z,tile=tile,actor=actor,activity=opts.activity,mission_area_id=opts.mission_area_id,selector=opts.selector,max_members=opts.max_members}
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
            and not direct_recruitment_blocked(area,invite.from,invite.to)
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
