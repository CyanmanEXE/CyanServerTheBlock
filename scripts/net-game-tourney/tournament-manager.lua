local V = require("scripts/net-game-tourney/npc-versions")
-- tournament-manager.lua
local TournamentManager = {}

local TournamentCore = require("scripts/net-game-tourney/tournament-core")
local TournamentFlow = require("scripts/net-game-tourney/tournament-flow")
local TournamentUI = require("scripts/net-game-tourney/tournament-ui")
local tournament_npcs = require("scripts/net-game-tourney/tournament-npcs")
local State = require("scripts/net-game-tourney/tournament-state")
local EzLobby = require("scripts/activityAPI/lobby")
local MatchRules = require("scripts/net-game-tourney/match-rules")
local HostSettings = require("scripts/net-game-tourney/host-settings")
local BattleRewards = require("scripts/net-game-tourney/battle-rewards")

local async = function(fn)
    local co = coroutine.create(fn)
    return Async.promisify(co)
end

local await = function(value)
    return Async.await(value)
end

local SETTINGS = {
    scheduled_enabled = true,
    default_schedule_every_hours = 1,
    default_schedule_start_minute = 0,
    default_schedule_start_second = 0,
    default_schedule_hour_offset = 0,
    registration_lead_seconds = 10 * 60,
    start_grace_seconds = 10,
    npc_only_tournaments_enabled = true,
    battle_timeout_seconds = 10 * 60,
    auto_start_when_full = false,   -- global fallback (only used if board has no explicit type)
    manual_start_enabled = false,
}

local waiting_queues = {}
local active_interactions = {}
local last_scheduler_second = nil
local initialized = false

local function board_key(area_id, object_id)
    return tostring(area_id) .. ":" .. tostring(object_id)
end

local function to_bool_or(value, fallback)
    if value == nil then return fallback end
    if type(value) == "boolean" then return value end

    local s = tostring(value):lower()
    if s == "true" or s == "yes" or s == "1" or s == "on" then return true end
    if s == "false" or s == "no" or s == "0" or s == "off" then return false end
    return fallback
end

local function clamp_int(value, fallback, min_value, max_value)
    local n = math.floor(tonumber(value) or fallback or 0)
    if min_value ~= nil and n < min_value then n = min_value end
    if max_value ~= nil and n > max_value then n = max_value end
    return n
end

local function is_scheduled_based(board_type)
    if not board_type then return SETTINGS.scheduled_enabled end
    local t = board_type:lower()
    return t == "scheduled" or t == "mixed_timer"
end

local function should_auto_start_on_full(board_type)
    if not board_type then return SETTINGS.auto_start_when_full end
    local t = board_type:lower()
    if t == "hosted" then return false end
    return t == "full_wait" or t == "mixed_timer" or (t == "scheduled" and SETTINGS.auto_start_when_full)
end

local function apply_board_properties(queue, object)
    if not queue or not object then return end

    local props = object.custom_properties or {}

    queue.name = props["Tournament Name"]
        or props["Name"]
        or queue.name
        or "WCity Tournament"

    queue.theme = props["Board Background"]
        or props["Tournament Background"]
        or props["board_theme"]
        or queue.theme
        or "red_orange_bn4"

    queue.title = props["Board Title"]
        or props["board_title"]
        or queue.title

    queue.title_banner_key = props["Tournament Title"]
        or props["Tournament Title Banner"]
        or props["Title Banner"]
        or queue.title_banner_key

    queue.grid_key = props["Board Grid"] or queue.grid_key
    queue.bracket_style = props["Board Bracket"] or queue.bracket_style
    queue.topper_style = props["Board Topper"] or queue.topper_style
    queue.frame_style = props["Board Mug Frame"] or queue.frame_style
    queue.overlay_style = props["Board Path Overlay"] or queue.overlay_style
    queue.banner_color = props["Board Banner Color"] or queue.banner_color
    queue.title_font = props["Board Title Font"] or queue.title_font
    queue.title_color = props["Board Title Color"] or queue.title_color
    queue.bracket_color = props["Board Bracket Color"] or queue.bracket_color
    queue.progress_color = props["Board Progress Color"] or queue.progress_color


    queue.npc_pool_key = props["Tournament NPC Pool"]
        or props["NPC Pool"]
        or queue.npc_pool_key
        or "default"

    queue.pvp_mode = props["Tournament PVP Mode"]
        or props["PVP Mode"]
        or queue.pvp_mode
        or "auto"

    local force_hp = props["Tournament Force PVP HP"]
    if force_hp == nil then force_hp = props["Force PVP HP"] end
    queue.force_pvp_hp = to_bool_or(force_hp, queue.force_pvp_hp)
    queue.pvp_hp = tonumber(props["Tournament PVP HP"] or props["PVP HP"]) or queue.pvp_hp
    queue.npc_hp = tonumber(props["Tournament NPC HP"]) or queue.npc_hp

    queue.schedule_every_hours = tonumber(
        props["Tournament Every Hours"]
        or props["Every Hours"]
        or props["Schedule Every Hours"]
    ) or queue.schedule_every_hours or SETTINGS.default_schedule_every_hours

    queue.schedule_hour_offset = tonumber(
        props["Tournament Hour Offset"]
        or props["Schedule Hour Offset"]
        or props["Hour Offset"]
    ) or queue.schedule_hour_offset or SETTINGS.default_schedule_hour_offset

    queue.schedule_start_minute = tonumber(
        props["Tournament Start Minute"]
        or props["Start Minute"]
    ) or queue.schedule_start_minute or SETTINGS.default_schedule_start_minute

    queue.schedule_start_second = tonumber(
        props["Tournament Start Second"]
        or props["Start Second"]
    ) or queue.schedule_start_second or SETTINGS.default_schedule_start_second

    queue.registration_lead_seconds = tonumber(
        props["Registration Lead Seconds"]
        or props["Tournament Registration Seconds"]
        or props["Registration Seconds"]
    ) or queue.registration_lead_seconds or SETTINGS.registration_lead_seconds

    queue.battle_timeout_seconds = tonumber(
        props["Tournament Battle Timeout Seconds"]
        or props["Battle Timeout Seconds"]
        or props["Match Timeout Seconds"]
    ) or queue.battle_timeout_seconds or SETTINGS.battle_timeout_seconds

    -- Explicit opt-in on the authored board; missing/removed properties reset
    -- to off, rather than preserving a previous enabled queue.
    queue.battle_rewards = BattleRewards.normalize({
        enabled = to_bool_or(props["Tournament Battle Rewards"], false),
        money = props["Tournament Battle Reward Money"],
        bugfrags = props["Tournament Battle Reward BugFrags"],
    })

    queue.winner_money_reward = math.max(0, math.floor(tonumber(
        props["Tournament Money Reward"]
        or props["Money Reward"]
        or props["Winner Money"]
    ) or queue.winner_money_reward or 0))

    queue.winner_gp_reward = math.max(0, math.floor(tonumber(
        props["Tournament GP Reward"]
        or props["GP Reward"]
        or props["Winner GP"]
    ) or queue.winner_gp_reward or 0))

    queue.deduct_opposing_team_gp = to_bool_or(
        props["Tournament GP Stakes"]
        or props["Deduct Opposing Team GP"]
        or props["GP Stakes"],
        queue.deduct_opposing_team_gp or false
    )

    -- Best‑of setting
    queue.best_of = MatchRules.odd_best_of(tonumber(
        props["Tournament Best Of"]
        or props["Best Of"]
        or props["Match Best Of"]
    ) or queue.best_of or 1)

    local board_type_raw = props["Board Type"]
        or props["board_type"]
        or props["Type"]
    if board_type_raw then
        queue.board_type = tostring(board_type_raw):lower()
    else
        queue.board_type = nil
    end
end

local function get_or_create_queue(area_id, object_id, object)
    local key = board_key(area_id, object_id)
    local queue = waiting_queues[key]

    if not queue then
        queue = {
            key = key,
            board_id = tostring(object_id),
            area_id = area_id,
            lobby_id = nil,
            status = "waiting",
            active_tournament_id = nil,
            created_time = os.time(),
            board_type = nil,
        }
        waiting_queues[key] = queue
    end

    apply_board_properties(queue, object)
    if queue.status=="waiting" and not EzLobby.get(queue.lobby_id) then
        local lobby,err=EzLobby.create("tournament",{
            key=queue.key,area_id=queue.area_id,min_players=0,max_players=8,
            require_ready=false,allow_spectators=true,persistent=true,
        })
        assert(lobby,err)
        queue.lobby_id=lobby.id
    end
    return queue
end

local function get_queue_schedule_period(queue)
    local hours = tonumber(queue.schedule_every_hours or SETTINGS.default_schedule_every_hours) or 1
    if hours <= 0 then hours = 1 end
    return math.max(60, math.floor(hours * 60 * 60))
end

local function get_queue_schedule_times(queue, now)
    now = math.floor(tonumber(now or os.time()) or os.time())

    local period = get_queue_schedule_period(queue)
    local period_hours = math.max(1, math.floor(period / 3600))

    local hour_offset = clamp_int(
        queue.schedule_hour_offset or SETTINGS.default_schedule_hour_offset,
        0,
        0,
        23
    ) % period_hours

    local minute = clamp_int(
        queue.schedule_start_minute or SETTINGS.default_schedule_start_minute,
        0,
        0,
        59
    )

    local second = clamp_int(
        queue.schedule_start_second or SETTINGS.default_schedule_start_second,
        0,
        0,
        59
    )

    local date = os.date("*t", now)
    local day_start = os.time({
        year = date.year,
        month = date.month,
        day = date.day,
        hour = 0,
        min = 0,
        sec = 0,
    })

    local first_today = day_start + (hour_offset * 3600) + (minute * 60) + second
    local prev = first_today

    if prev > now then prev = prev - period end

    local steps = math.floor((now - prev) / period)
    prev = prev + (steps * period)
    if prev > now then prev = prev - period end

    return prev, prev + period, period
end

local function seconds_until_next_scheduled_tournament(queue)
    if SETTINGS.scheduled_enabled ~= true then return 0 end
    local _, next_start = get_queue_schedule_times(queue, os.time())
    return math.max(0, next_start - os.time())
end

local function tournament_registration_is_open(queue)
    if SETTINGS.scheduled_enabled ~= true then return true end

    if queue.board_type == "instant" or queue.board_type == "hosted" then
        return true
    end

    local lead = tonumber(queue.registration_lead_seconds or SETTINGS.registration_lead_seconds) or 600
    return seconds_until_next_scheduled_tournament(queue) <= lead
end

local function format_duration(seconds)
    seconds = math.max(0, math.ceil(tonumber(seconds or 0) or 0))
    local minutes = math.floor(seconds / 60)
    local secs = seconds % 60

    if minutes > 0 then
        return string.format("%dm %02ds", minutes, secs)
    end

    return tostring(secs) .. "s"
end

local function lobby_for(queue)
    return EzLobby.get(queue.lobby_id)
end
-- Hosted settings belong to the actual EzLobby, not the re-scanned map object.
local function effective_settings(queue, lobby)
    local overrides = lobby and #lobby.player_ids>0 and lobby.settings or {}
    return HostSettings.resolve(queue, overrides)
end

local function can_edit_settings(queue, pid)
    local lobby = queue and lobby_for(queue)
    return queue and queue.board_type=="hosted" and queue.status=="waiting"
        and lobby and lobby.state=="open" and lobby.host_id==pid and pid~=nil
        and EzLobby.is_available(pid,{lobby_id=lobby.id,area_id=queue.area_id})
end

-- Public server-side host configuration API. A nil value restores the board default.
function TournamentManager.set_host_setting(area_id, object_id, pid, key, value, keep_format)
    local queue=waiting_queues[board_key(area_id,object_id)]
    if not can_edit_settings(queue,pid) then return false,"Only the waiting host can change settings." end
    local ok,err=HostSettings.validate(key,value)
    if not ok then return false,err end
    local lobby=lobby_for(queue)
    local settings=lobby.settings
    if key=="pvp_hp" then
        settings.pvp_hp=type(value)=="number" and value or nil
        if value==nil then settings.force_pvp_hp=nil
        else settings.force_pvp_hp=value~=false end
    else
        if key=="title" and value~=nil then value=HostSettings.normalize_title(value) end
        if HostSettings.is_color(key) and value~=nil then value=HostSettings.normalize_color(value) end
        settings[key]=value
        -- Inline settings have an independent format row, so even Best of 1
        -- stays within that format. Existing API calls still choose the
        -- corresponding format when setting the series length directly.
        if keep_format and value~=nil and (key=="best_of" or key=="first_to") then
            settings.match_format=effective_settings(queue,lobby).match_format
        elseif key=="best_of" and value~=nil then settings.match_format=value==1 and "single" or "best_of"
        elseif key=="first_to" and value~=nil then settings.match_format="first_to" end
    end
    return EzLobby.set_settings(lobby.id,pid,settings)
end

function TournamentManager.reset_host_settings(area_id, object_id, pid)
    local queue=waiting_queues[board_key(area_id,object_id)]
    if not can_edit_settings(queue,pid) then return false,"Only the waiting host can change settings." end
    return EzLobby.set_settings(queue.lobby_id,pid,{})
end

local function waiting_registration(pid,role)
    local lobby,actual=EzLobby.get_for_player(pid)
    if lobby and lobby.activity=="tournament" and lobby.state=="open" and actual==role then
        return lobby
    end
end
local function remove_registration(pid,role)
    local lobby=waiting_registration(pid,role)
    if not lobby then return false end
    return EzLobby.leave(lobby.id,pid,"withdraw")
end
local function remove_player_from_queue(pid) return remove_registration(pid,"player") end
local function remove_waiting_spectator(pid) return remove_registration(pid,"spectator") end
local function prune_busy_queue_participants(queue)
    if queue then EzLobby.prune_waiting(queue.lobby_id) end
end

local function grant_winner_rewards(tournament, champion)
    if not tournament or not champion or champion.type ~= "player" or not Net.is_player(champion.id) then
        return
    end

    local money = math.max(0, math.floor(tonumber(tournament.config.winner_money_reward) or 0))
    local gp = math.max(0, math.floor(tonumber(tournament.config.winner_gp_reward) or 0))

    if money > 0 then
        if Net.get_player_money and Net.set_player_money then
            local current = tonumber(Net.get_player_money(champion.id) or 0) or 0
            pcall(Net.set_player_money, champion.id, current + money)
        else
            print("UNIMPLEMENTED")
        end
    end

    if gp > 0 then
        print("UNIMPLEMENTED")
    end

    if tournament.config.deduct_opposing_team_gp == true then
        print("UNIMPLEMENTED")
    end
end

local function finish_queue_tournament(queue_key, tournament_id, champion, error_reason)
    local queue = waiting_queues[queue_key]
    local tournament = State.get_tournament(tournament_id)

    if tournament and champion then
        grant_winner_rewards(tournament, champion)
    end

    if queue and queue.active_tournament_id==tournament_id then
        queue.status = "waiting"
        queue.active_tournament_id = nil
        EzLobby.finish(queue.lobby_id,"tournament_finished")
        queue.lobby_id = nil
        queue.created_time = os.time()
        local lobby,err=EzLobby.create("tournament",{
            key=queue.key,area_id=queue.area_id,min_players=0,max_players=8,
            require_ready=false,allow_spectators=true,persistent=true,
        })
        if lobby then queue.lobby_id=lobby.id else print("[Tournament Manager] "..tostring(err)) end
    end

    if error_reason then
        print("[Tournament Manager] Tournament ended with error: " .. tostring(error_reason))
    end
end

local function create_tournament_from_queue(queue, automatic)
    prune_busy_queue_participants(queue)

    local lobby=lobby_for(queue)
    if not lobby or lobby.state~="open" then return nil,"Registration unavailable." end
    local npc_only = #lobby.player_ids == 0
    if npc_only and not (automatic and SETTINGS.npc_only_tournaments_enabled) then
        return nil, "Nobody is registered."
    end

    if queue.npc_pool_key and queue.npc_pool_key ~= "default" then
        print("UNIMPLEMENTED")
    end

    local rules = effective_settings(queue, lobby)
    local missing=HostSettings.npcs_needed(rules,#lobby.player_ids)
    if missing>0 then
        return nil, "Need "..missing.." more NPC"..(missing==1 and "." or "s.")
    end

    local roster,err=EzLobby.begin(lobby.id,lobby.host_id,{system=true})
    if not roster then return nil,err end
    local function failed(message,tournament_id)
        if tournament_id then TournamentCore.cleanup_tournament(tournament_id) end
        EzLobby.rollback(roster.id,"setup_failed")
        return nil,message
    end
    rules = effective_settings(queue, roster)
    local tournament_id = TournamentCore.create_tournament({
        host_id = roster.host_id,
        lobby_id = roster.id,
        name = queue.name,
        theme = rules.theme,
        title = rules.title,
        grid_key = rules.grid_key,
        topper_style = rules.topper_style,
        frame_style = rules.frame_style,
        overlay_style = rules.overlay_style,
        banner_color = rules.banner_color,
        title_font = rules.title_font,
        title_color = rules.title_color,
        bracket_color = rules.bracket_color,
        progress_color = rules.progress_color,

        title_banner_key = rules.title_banner_key,
        type = "scheduled",
        board_id = queue.board_id,
        area_id = queue.area_id,
        pvp_mode = queue.pvp_mode or "auto",
        force_pvp_hp = rules.force_pvp_hp,
        pvp_hp = rules.pvp_hp,
        npc_hp = rules.npc_hp,
        match_format = rules.match_format,
        first_to = rules.first_to,
        allowed_npc_ids = rules.allowed_npc_ids,
        npc_versions = rules.npc_versions,
        battle_timeout_seconds = rules.battle_timeout_seconds,
        battle_rewards = BattleRewards.normalize(rules.battle_rewards),
        winner_money_reward = queue.winner_money_reward or 0,
        winner_gp_reward = queue.winner_gp_reward or 0,
        deduct_opposing_team_gp = queue.deduct_opposing_team_gp == true,
        npc_only = npc_only,
        best_of = rules.best_of,
    })

    if not tournament_id then
        return failed("Could not create tournament.")
    end

    for _, player_id in ipairs(roster.player_ids) do
        if Net.is_player(player_id) then
            local mug = Net.get_player_mugshot(player_id)
            local added = TournamentCore.add_participant(tournament_id, {
                id = player_id,
                type = "player",
                name = Net.get_player_name(player_id) or tostring(player_id),
                mugshot = mug and mug.texture_path or nil,
                weight = 50,
            })

            if not added then
                return failed("Could not add a registered player.",tournament_id)
            end
        end
    end

    local tournament = State.get_tournament(tournament_id)
    local slots_needed = 8 - #tournament.participants

    if slots_needed > 0 then
        local npcs, npc_err = tournament_npcs.get_unique_random_npcs(tournament_id, slots_needed, rules.npc_versions)
        if not npcs then return failed(npc_err,tournament_id) end
        for _, npc in ipairs(npcs) do
            if not TournamentCore.add_participant(tournament_id, npc) then
                return failed("Could not fill tournament with NPCs.",tournament_id)
            end
        end
    end

    if not TournamentCore.initialize_tournament(tournament_id) then
        return failed("Could not initialize tournament.",tournament_id)
    end

    tournament = State.get_tournament(tournament_id)
    tournament.config.on_complete = function(id, champion, error_reason)
        finish_queue_tournament(queue.key, id, champion, error_reason)
    end

    for _,player_id in ipairs(roster.spectator_ids) do
        if Net.is_player(player_id) then
            TournamentCore.add_spectator(tournament_id,player_id,Net.get_player_name(player_id) or tostring(player_id))
        end
    end
    if not EzLobby.commit(roster.id,tournament_id) then return failed("Could not commit tournament.",tournament_id) end
    queue.status = "running"
    queue.active_tournament_id = tournament_id

    return tournament_id, nil
end

local function start_queue_tournament(queue, automatic)
    if not queue or queue.status ~= "waiting" then return false end

    local tournament_id, err = create_tournament_from_queue(queue, automatic)
    if not tournament_id then
        print("[Tournament Manager] Start failed: " .. tostring(err))
        return false,err
    end

    print(string.format(
        "[Tournament Manager] Tournament %s started (id=%d)",
        tostring(queue.name or "Tournament"),
        tournament_id
    ))

    TournamentFlow.run_tournament(tournament_id)
    return true
end

local function add_player_to_queue(queue,player_id)
    if queue.status~="waiting" then return false,"This tournament has already started." end
    if not tournament_registration_is_open(queue) then return false,"Registration is closed." end
    local lobby=lobby_for(queue)
    if not lobby then return false,"Registration unavailable." end
    local was_empty=#lobby.player_ids==0
    local ok,err=EzLobby.join(queue.lobby_id,player_id,{ready=true})
    if not ok then return false,err end
    if was_empty and queue.board_type=="hosted" then
        -- Persistent board lobbies can outlive all of their players.
        -- A fresh host starts from Tiled defaults, not the previous group's overrides.
        EzLobby.set_settings(queue.lobby_id,player_id,{})
    end
    local board_type=queue.board_type
    local player_count=#lobby_for(queue).player_ids
    if board_type=="instant" and player_count>=1 then
        return start_queue_tournament(queue,true)
    elseif should_auto_start_on_full(board_type) and player_count>=8 then
        return start_queue_tournament(queue,true)
    elseif (board_type==nil or board_type=="scheduled") and SETTINGS.auto_start_when_full and player_count>=8 then
        return start_queue_tournament(queue,true)
    end
    return true
end
local function add_waiting_spectator(queue,player_id)
    if queue.status~="waiting" then return false,"This tournament has already started." end
    return EzLobby.spectate(queue.lobby_id,player_id)
end

local function run_scheduled_start(queue)
    if not queue or queue.status ~= "waiting" then return false end

    prune_busy_queue_participants(queue)

    if lobby_for(queue) and #lobby_for(queue).player_ids > 0 then
        return start_queue_tournament(queue, true)
    end

    if SETTINGS.npc_only_tournaments_enabled then
        return start_queue_tournament(queue, true)
    end

    return false
end

local function update_scheduler()
    if SETTINGS.scheduled_enabled ~= true then return end

    local now = os.time()
    if last_scheduler_second == now then return end
    last_scheduler_second = now

    for _, queue in pairs(waiting_queues) do
        prune_busy_queue_participants(queue)

        if not is_scheduled_based(queue.board_type) then
            goto continue
        end

        local prev_start, next_start = get_queue_schedule_times(queue, now)
        local seconds_to_next = math.max(0, next_start - now)
        local registration_lead = tonumber(queue.registration_lead_seconds or SETTINGS.registration_lead_seconds) or 600
        local grace = tonumber(SETTINGS.start_grace_seconds or 10) or 10

        if queue.status == "waiting"
            and seconds_to_next <= registration_lead
            and queue._last_registration_open_announce_at ~= next_start
        then
            queue._last_registration_open_announce_at = next_start
            print("[Tournament Manager] Registration open: " .. tostring(queue.name or queue.key))
        end

        if now >= prev_start
            and (now - prev_start) <= grace
            and queue._last_start_attempt_at ~= prev_start
        then
            queue._last_start_attempt_at = prev_start
            run_scheduled_start(queue)
        end

        ::continue::
    end
end

local function scan_tournament_boards()
    local areas = Net.list_areas and Net.list_areas() or {}

    for _, area_id in ipairs(areas) do
        local objects = Net.list_objects and Net.list_objects(area_id) or {}

        for _, object_id in next, objects do
            local object = Net.get_object_by_id(area_id, object_id)

            if object and (object.type == "Tournament Board" or object.class == "Tournament Board") then
                local resolved_id = object.id or object_id
                get_or_create_queue(area_id, resolved_id, object)
            end
        end
    end
end

local function spectate_active_tournament(queue, player_id)
    local tournament_id = queue and queue.active_tournament_id
    local tournament = tournament_id and State.get_tournament(tournament_id) or nil

    if not tournament then
        return false, "Tournament not found."
    end

    if EzLobby.owns(player_id,queue.lobby_id,"tournament","player","active") then
        local participant = nil
        for _, p in ipairs(tournament.participants or {}) do
            if p.type == "player" and p.id == player_id then
                participant = p
                break
            end
        end

        if participant and participant.eliminated then
            participant.spectating = true
            participant.wants_updates = true
            return true, nil
        end

        return false, "You are already playing in this tournament."
    end

    local joined,err=EzLobby.spectate(queue.lobby_id,player_id)
    if not joined then return false,err end
    local added,why=TournamentCore.add_spectator(tournament_id,player_id,Net.get_player_name(player_id) or tostring(player_id))
    if not added then EzLobby.leave(queue.lobby_id,player_id,"spectator_setup_failed"); return false,why end
    return true,nil
end

function TournamentManager.handle_board_interaction(player_id, board_object, area_id)
    return async(function()
        if active_interactions[player_id] then return end
        local token={}
        active_interactions[player_id] = token
        local function current_interaction()
            return active_interactions[player_id]==token and Net.is_player(player_id) and Net.get_player_area(player_id)==area_id
        end
        local function done()
            if active_interactions[player_id]==token then active_interactions[player_id]=nil end
        end

        if not Net.is_player(player_id) or not board_object or not board_object.id then
            done()
            return
        end

        local queue = get_or_create_queue(area_id, board_object.id, board_object)
        local expected_lobby=queue.lobby_id
        local function still_current()
            return current_interaction() and queue.lobby_id==expected_lobby
        end
        prune_busy_queue_participants(queue)

        local BoardMenu=require("scripts/net-game-tourney/board-menu")
        local PartyMenu=require("scripts/ezlibs-scripts/ezparty-menu")
        local function can_kick_members()
            return still_current() and can_edit_settings(queue,player_id)
                and PartyMenu.can_kick(player_id,{kind="lobby",id=expected_lobby})
        end
        local notice
        local function append_notice(out, message)
            if not message then return end
            local line=""
            for word in tostring(message):gmatch("%S+") do
                if #line+#word+1>24 and line~="" then
                    out[#out+1]={id="notice:"..#out,text=line,selectable=false}; line=""
                end
                line=line=="" and word or line.." "..word
            end
            if line~="" then out[#out+1]={id="notice:"..#out,text=line,selectable=false} end
        end
        local function rows()
            local lobby=lobby_for(queue)
            local members=lobby and lobby.player_ids or {}
            local out={title="Tournament lobby ("..#members.."/8)",
                scroll_navigation="browse",scrollbar_rows="selectable",scrollbar_position="viewport",scrollbar_thumb="fixed"}
            for _,row in ipairs(PartyMenu.lobby_roster_rows(lobby,player_id)) do
                out[#out+1]=row
            end
            append_notice(out,notice)
            local function action(id,text) out[#out+1]={id=id,text=text,highlight_tint={r=35,g=90,b=180,color_mode=2}} end
            local registered=waiting_registration(player_id,"player")
            local watching=waiting_registration(player_id,"spectator")
            if queue.status=="running" then action("spectate","Spectate")
            elseif registered and registered.id==queue.lobby_id then
                if registered.host_id==player_id and queue.board_type=="hosted" then
                    action("start","Start")
                    if can_kick_members() then action("kick_member","Kick member") end
                end
                action("withdraw","Withdraw")
            elseif watching and watching.id==queue.lobby_id then
                action("stay","Keep Spectating"); action("stop","Stop Spectating")
            else
                if tournament_registration_is_open(queue) then action("register","Register") end
                action("next","Spectate Next")
            end
            if queue.status=="waiting" then
                local editable=can_edit_settings(queue,player_id)
                action("settings",editable and "Battle Settings" or "View Rules")
                local rules=effective_settings(queue,lobby)
                out[#out].right=rules.match_format=="single" and "Single"
                    or (rules.match_format=="first_to" and "FT"..rules.first_to or "BO"..rules.best_of)
                if editable then action("visuals","Board Visuals") end
            end
            action("cancel","Cancel")
            if queue.status~="running" and SETTINGS.scheduled_enabled and is_scheduled_based(queue.board_type) then
                out[#out+1]={id="timer",text="Starts in "..format_duration(seconds_until_next_scheduled_tournament(queue)),enabled=false}
            end
            return out
        end
        -- These bookmarks live only as long as this board interaction.
        local board_memory={}
        local visual_memory,battle_memory={},{}
        local function open_settings(section)
            local settings_memory=section=="visual" and visual_memory or battle_memory
            local prompt_notice
            local function waiting()
                local lobby=lobby_for(queue)
                return still_current() and queue.status=="waiting" and lobby and lobby.state=="open"
            end
            local function editable()
                return waiting() and can_edit_settings(queue,player_id)
            end
            local host=editable()
            local function valid()
                return host and editable() or not host and waiting()
            end
            local error_message
            local function apply(key,value,keep_format)
                if not editable() then return false end
                local ok,err=TournamentManager.set_host_setting(area_id,board_object.id,player_id,key,value,keep_format)
                if not ok then error_message=err or "Could not change setting." end
                return ok
            end
            local function open_npcs(parent)
                BoardMenu.select(player_id,function()
                    local lobby=lobby_for(queue)
                    return HostSettings.npc_rows(effective_settings(queue,lobby),#lobby.player_ids)
                end,editable,function(row,state)
                    if not editable() then return false end
                    local function update(navi,rank,on)
                        local tokens=effective_settings(queue,lobby_for(queue)).npc_versions
                        apply("allowed_npc_ids",V.edit(tournament_npcs.NPC_LIST,tokens,navi,rank,on))
                    end
                    if row.id=="npc_all" then update(nil,nil,true)
                    elseif row.id=="npc_none" then update(nil,nil,false)
                    elseif row.id=="npc_default" then apply("allowed_npc_ids",nil)
                    elseif row.id=="ranks" or row.id:sub(1,4)=="npc:" then
                        local navi=row.id~="ranks" and row.id:sub(5) or nil
                        BoardMenu.select(player_id,function()
                            return HostSettings.version_rows(effective_settings(queue,lobby_for(queue)),navi)
                        end,editable,function(choice)
                            if choice.on==nil or not editable() then return false end
                            update(navi,choice.rank,choice.on)
                            return true
                        end,{parent=state})
                    else return false end
                    return true
                end,{parent=parent})
            end
            while valid() do
                local chosen=await(BoardMenu.select(player_id,function()
                    local settings_rows=HostSettings.rows(effective_settings(queue,lobby_for(queue)),host,section)
                    if prompt_notice then settings_rows.title=prompt_notice end
                    return settings_rows
                end,valid,host and function(row,st)
                    if not editable() then return true end
                    if row.id=="reset" then
                        local ok,err=true,nil
                        local lobby=lobby_for(queue)
                        for _,key in ipairs(HostSettings.section_keys(section)) do lobby.settings[key]=nil end
                        ok,err=EzLobby.set_settings(lobby.id,player_id,lobby.settings)
                        if not ok then error_message=err or "Could not reset settings." end
                        return true
                    elseif row.id=="allowed_npc_ids" then
                        open_npcs(st)
                        return true
                    elseif row.id=="title" or HostSettings.is_color(row.id) then
                        -- Close MenuAPI before a native text prompt. The awaiting
                        -- board coroutine owns the prompt, never a tick callback.
                        return false
                    elseif row.adjust then
                        -- A resets just the field; B/Back leaves applied settings intact.
                        apply(row.id,nil,true)
                        return true
                    end
                    return false
                end or nil,{selection_memory=settings_memory,on_horizontal=host and function(row,delta)
                    if not editable() then return end
                    local changed,value=HostSettings.step(effective_settings(queue,lobby_for(queue)),row.id,delta)
                    if changed then apply(row.id,value,true) end
                end or nil}))
                if not host or not editable() or (chosen~="title" and not HostSettings.is_color(chosen)) then break end
                local current=effective_settings(queue,lobby_for(queue))
                local cap=chosen=="title" and 30 or 7
                local input=await(Async.prompt_player(player_id,cap,current[chosen]))
                if not editable() then break end
                prompt_notice=nil
                if input~=nil and input~="" then
                    local accepted=HostSettings.validate(chosen,input)
                    if accepted then
                        apply(chosen,input)
                        if error_message then break end
                    else
                        -- Invalid text is not a reason to exit settings; reopen
                        -- the same field so the host can correct it immediately.
                        prompt_notice=chosen=="title" and "Invalid title text" or "Invalid RGB color"
                    end
                end
            end
            if error_message then return false,error_message end
            return true
        end
        while still_current() do
            local choice=await(BoardMenu.select(player_id,rows,still_current,nil,{selection_memory=board_memory}))
            if not still_current() or not choice or choice=="cancel" or choice=="stay" then break end
            local allowed=false
            for _,r in ipairs(rows()) do if r.id==choice and r.enabled~=false and r.selectable~=false then allowed=true end end
            if allowed then
                local ok,err
                notice=nil
                if choice=="register" then ok,err=add_player_to_queue(queue,player_id)
                elseif choice=="next" then ok,err=add_waiting_spectator(queue,player_id)
                elseif choice=="withdraw" then ok,err=remove_player_from_queue(player_id)
                elseif choice=="stop" then ok,err=remove_waiting_spectator(player_id)
                elseif choice=="spectate" then
                    ok,err=spectate_active_tournament(queue,player_id)
                    if ok then break end
                elseif choice=="settings" then ok,err=open_settings("battle")
                elseif choice=="visuals" then ok,err=open_settings("visual")
                elseif choice=="kick_member" then
                    await(PartyMenu.kick_menu(player_id,{kind="lobby",id=expected_lobby,valid=can_kick_members}))
                    ok=true -- cancellation or a stale selection is not an error
                elseif choice=="start" then
                    if can_edit_settings(queue,player_id) then
                        local started,reason=start_queue_tournament(queue,false)
                        if started then break end
                        ok,err=false,reason or "Could not start tournament."
                    else ok,err=false,"Only the waiting host can start." end
                end
                if choice:sub(1,7)=="member:" then ok=true end
                if not ok then notice=err or "Tournament action failed." end
                if queue.status=="running" then break end
                await(Async.sleep(0.15))
            end
        end

        done()
    end)
end

function TournamentManager.handle_player_disconnect(player_id)
    active_interactions[player_id] = nil
    TournamentFlow.handle_player_disconnect(player_id)
    TournamentCore.handle_player_disconnect(player_id)
end

function TournamentManager.cleanup_orphaned_tournaments()
    TournamentCore.cleanup_orphaned_tournaments()
    for _,queue in pairs(waiting_queues) do
        if queue.status=="running" and not State.get_tournament(queue.active_tournament_id) then
            finish_queue_tournament(queue.key,queue.active_tournament_id,nil,"orphaned")
        end
    end
end

function TournamentManager.cleanup_expired_queues()
    scan_tournament_boards()
    for _, queue in pairs(waiting_queues) do
        prune_busy_queue_participants(queue)
    end
end

function TournamentManager.handle_battle_result(player_id, battle_data)
    -- Async.initiate_pvp/initiate_encounter promises are the authoritative source
    -- for tournament match results. The server-wide battle_results event is not
    -- used to resolve tournament matches.
end

function TournamentManager.configure(values)
    for key, value in pairs(values or {}) do
        SETTINGS[key] = value
    end
end

function TournamentManager.scan_tournament_boards()
    scan_tournament_boards()
end

function TournamentManager.get_queue(area_id, object_id)
    local queue=waiting_queues[board_key(area_id,object_id)]
    if not queue then return nil end
    local view={}
    for k,v in pairs(queue) do view[k]=v end
    view.lobby=lobby_for(queue)
    view.effective_settings=effective_settings(queue,view.lobby)
    return view
end

function TournamentManager.init()
    if initialized then return end
    initialized = true
    EzLobby.install()

    print("[Tournament Manager] Initializing tournament system...")
    scan_tournament_boards()

    Net:on("tick", function()
        update_scheduler()
    end)
end

return TournamentManager