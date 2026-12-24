local Scope=require("scripts/net-games/visual_scope")
local EzLobby = require("scripts/activityAPI/lobby")
local PlayerControl = require("scripts/player-interface/main")
-- tournament-flow.lua
local TournamentFlow = {}

local constants = require("scripts/net-game-tourney/tournament-constants")
local TournamentCore = require("scripts/net-game-tourney/tournament-core")
local TournamentUI = require("scripts/net-game-tourney/tournament-ui")
local State = require("scripts/net-game-tourney/tournament-state")

local async = function(fn)
    local co = coroutine.create(fn)
    return Async.promisify(co)
end

local await = function(value)
    return Async.await(value)
end

local BATTLE_TIMEOUT_SECONDS = 10 * 60
local HostSettings = require("scripts/net-game-tourney/host-settings")
local MatchRules = require("scripts/net-game-tourney/match-rules")
local BattleRewards = require("scripts/net-game-tourney/battle-rewards")
local FADE_SECONDS = 0.3

local presentation_state = {}
local retained_board_capture = {}
local BOARD_OWNER="net-game-tourney/board-presentation"
local function presentation_log(message,pid,detail)
    local ok,logger=pcall(require,"scripts/logger/logger")
    if not ok or type(logger.register_subsystem)~="function" then return end
    local registered,stream=pcall(logger.register_subsystem,"net-game-tourney","PRESENTATION",
        {console=false,maxBufferSize=1})
    if registered and stream and stream.info_data then
        pcall(stream.info_data,stream,message,{player_id=pid,detail=tostring(detail or "")})
    end
end

local function viewer_owns(tournament,pid)
    if not tournament or not Net.is_player(pid) then return false end
    local id=tournament.config.lobby_id
    return EzLobby.owns(pid,id,"tournament",nil,"active")
end

local function for_each_viewer(tournament, callback)
    if not tournament or type(callback) ~= "function" then return end

    local seen = {}

    for _, participant in ipairs(tournament.participants or {}) do
        if participant.type == "player"
            and participant.wants_updates ~= false
            and viewer_owns(tournament,participant.id)
        then
            seen[participant.id] = true
            callback(participant.id, participant)
        end
    end

    for player_id, spectator in pairs(tournament.spectators or {}) do
        if not seen[player_id]
            and spectator.wants_updates ~= false
            and viewer_owns(tournament,player_id)
        then
            callback(player_id, spectator)
        end
    end
end

local function viewer_is_in_active_match(tournament, player_id)
    for _, match in pairs(tournament.active_spectator_matches or {}) do
        if match then
            if match.player1 and match.player1.type == "player" and match.player1.id == player_id then
                return true
            end
            if match.player2 and match.player2.type == "player" and match.player2.id == player_id then
                return true
            end
        end
    end
    return false
end

local function participant_for_player(tournament, player_id)
    for _, participant in ipairs(tournament.participants or {}) do
        if participant.type == "player" and participant.id == player_id then
            return participant
        end
    end
    return nil
end

-- Each presentation has a unique lifetime. Closing it invalidates pending
-- fade/squash jobs before removing visuals, and only its session owns the HUD.
local function finalize_presentation(player_id,state)
    if presentation_state[player_id]~=state then return end
    presentation_state[player_id]=nil
    state.phase="closed"
    TournamentUI.invalidate_player_visual_jobs(player_id)
    state.visuals:dispose("board_closed")
    if state.music_area then
        pcall(TournamentUI.release_tournament_music,state.music_area)
        state.music_area=nil
    end
    if state.fade_owned and Net.is_player(player_id) then
        TournamentUI.fade_from_black(player_id,FADE_SECONDS)
    end
    state.fade_owned=false
end

local function board_valid(player_id,tournament,state)
    return presentation_state[player_id]==state and state.control:is_alive()
        and viewer_owns(tournament,player_id)
        and Net.get_player_area(player_id)==state.area_id
        and TournamentUI.visual_job_is_valid(player_id,state.visual_epoch)
end

local function can_present(player_id)
    -- Native widgets cannot be dismissed through the custom UI APIs.
    return not (Net.is_player_battling and Net.is_player_battling(player_id))
        and not (Net.is_player_in_widget and Net.is_player_in_widget(player_id))
end

local function close_interrupted_ui(player_id)
    -- Only reference initialized modules, so the flow does not introduce a
    -- circular dependency or allocate an unused UI subsystem on startup.
    local dialogue=package.loaded["scripts/net-games/dialogue/dialogue"]
    if type(dialogue)=="table" and dialogue.force_close then dialogue.force_close(player_id,"tournament_board") end
    local menus=package.loaded["scripts/net-games/menuAPI/main"]
    if type(menus)=="table" and menus.close_all then
        -- Sessions are already closed. Flush deferred close promises and
        -- release any deliberate keep_locked menu lease under the new capture.
        menus.close_all(player_id,{reason="tournament_board"})
    end
end

local function release_retained_board(player_id)
    if retained_board_capture[player_id] then
        retained_board_capture[player_id]=nil
        pcall(PlayerControl.release_capture,player_id,BOARD_OWNER..":retained")
    end
end

local function open_board_for_player(player_id, tournament)
    return async(function()
        if not viewer_owns(tournament,player_id) then return false end
        local existing=presentation_state[player_id]
        if existing then
            if existing.tournament_id==tournament.id and existing.phase=="visible"
                and board_valid(player_id,tournament,existing) then
                return true -- duplicate open must not redraw or reset the current board
            elseif existing.phase=="opening" and existing.tournament_id==tournament.id then
                return false
            end
            await(TournamentFlow.close_board_for_player(player_id,false))
        end
        if not viewer_owns(tournament,player_id) or not can_present(player_id) then
            return false
        end

        local control,err=PlayerControl.begin_screen_takeover(player_id,BOARD_OWNER,"tournament_board")
        if not control then
            presentation_log("Board presentation skipped",player_id,err)
            return false
        end
        local state={tournament_id=tournament.id,control=control,phase="opening",
            area_id=Net.get_player_area(player_id)}
        TournamentUI.invalidate_player_visual_jobs(player_id)
        state.visual_epoch=TournamentUI.get_visual_epoch(player_id)
        state.visuals=Scope.new(function()
            return state.phase=="visible" and board_valid(player_id,tournament,state)
        end)
        state.visuals:defer(function() TournamentUI.cleanup_ui_elements(player_id) end)
        presentation_state[player_id]=state
        control:on_close(function() finalize_presentation(player_id,state) end)
        release_retained_board(player_id)

        -- Previous UI on_close callbacks may attempt to open their next screen.
        -- The exclusive board session is already active, so they cannot.
        local ok,why=pcall(close_interrupted_ui,player_id)
        if not ok or not board_valid(player_id,tournament,state) or not can_present(player_id) then
            control:close("board_handoff_failed")
            presentation_log("Board UI handoff aborted",player_id,why)
            return false
        end
        local music_ok,music_area=pcall(TournamentUI.acquire_tournament_music,state.area_id)
        if music_ok then state.music_area=music_area end

        state.fade_owned=true
        TournamentUI.fade_to_black(player_id,FADE_SECONDS)
        await(Async.sleep(FADE_SECONDS))
        if state.phase~="opening" or not board_valid(player_id,tournament,state) or not can_present(player_id) then
            -- A close job owns the fade if it has already begun closing.
            if state.phase=="opening" then control:close("board_open_cancelled") end
            return false
        end

        local draw_ok,draw_result=pcall(TournamentUI.show_board,player_id,tournament)
        if not draw_ok or draw_result==false then
            control:close("board_draw_failed")
            presentation_log("Board presentation draw failed",player_id,draw_result)
            return false
        end
        state.phase="visible"
        TournamentUI.fade_from_black(player_id,FADE_SECONDS)
        state.fade_owned=false
        await(Async.sleep(FADE_SECONDS))
        local valid=state.phase=="visible" and board_valid(player_id,tournament,state)
        if not valid and state.phase=="visible" then control:close("board_open_cancelled") end
        return valid
    end)
end

function TournamentFlow.close_board_for_player(player_id, keep_locked)
    local state=presentation_state[player_id]
    if not state then
        if not keep_locked then release_retained_board(player_id) end
        return async(function() return true end)
    end
    if state.close_job then return state.close_job end
    state.phase="closing"
    TournamentUI.invalidate_player_visual_jobs(player_id)
    local job=async(function()
        if Net.is_player(player_id) then
            state.fade_owned=true
            TournamentUI.fade_to_black(player_id,FADE_SECONDS)
            await(Async.sleep(FADE_SECONDS))
        end
        -- A disconnect or transfer may already have disposed this exact state.
        if presentation_state[player_id]~=state then return true end
        if keep_locked and Net.is_player(player_id) then
            local ok=pcall(PlayerControl.acquire_capture,player_id,BOARD_OWNER..":retained")
            if ok then retained_board_capture[player_id]=true end
        else release_retained_board(player_id) end
        state.control:close("board_closed")
        return true
    end)
    state.close_job=job
    return job
end

-- Network transfer/disconnect aborts animations immediately. The original
-- owner's close handler releases only the presentation lease and its sprites.
function TournamentFlow.interrupt_board_for_player(player_id,reason)
    local state=presentation_state[player_id]
    if state then
        if state.control:is_alive() then state.control:close(reason or "board_interrupted")
        else finalize_presentation(player_id,state) end
    end
    release_retained_board(player_id)
end

function TournamentFlow.cleanup_stale_presentations()
    local stale={}
    for pid,state in pairs(presentation_state) do
        local tournament=State.get_tournament(state.tournament_id)
        if not viewer_owns(tournament,pid) or not state.control:is_alive()
            or Net.get_player_area(pid)~=state.area_id then
            stale[#stale+1]=pid
        end
    end
    for _,pid in ipairs(stale) do
        TournamentFlow.interrupt_board_for_player(pid,"board_owner_lost")
    end
end

function TournamentFlow.show_board_to_all(tournament_id)
    return async(function()
        local tournament = State.get_tournament(tournament_id)
        if not tournament then return false end

        local jobs = {}
        for_each_viewer(tournament, function(player_id)
            jobs[#jobs + 1] = open_board_for_player(player_id, tournament)
        end)

        for _, job in ipairs(jobs) do
            await(job)
        end

        return true
    end)
end

function TournamentFlow.hide_board_from_all(tournament_id, keep_locked)
    return async(function()
        -- The presentation registry is authoritative for teardown even if
        -- the tournament record has already been deleted.
        local jobs = {}
        for player_id, state in pairs(presentation_state) do
            if state.tournament_id == tournament_id then
                jobs[#jobs + 1] = TournamentFlow.close_board_for_player(player_id, keep_locked == true)
            end
        end

        for _, job in ipairs(jobs) do
            await(job)
        end

        return true
    end)
end


-- Close any presentation boards still associated with this tournament.
-- This is cleanup only; it does not reopen or refresh boards during battles.
local function close_live_boards_for_tournament(tournament_id)
    local jobs = {}

    for player_id, state in pairs(presentation_state) do
        if state.tournament_id == tournament_id then
            jobs[#jobs + 1] = TournamentFlow.close_board_for_player(player_id, false)
        end
    end

    for _, job in ipairs(jobs) do
        await(job)
    end
end

local function round_key(round)
    if round == 1 then return "round1" end
    if round == 2 then return "round2" end
    return "round3"
end

local function await_with_timeout(promise, timeout_seconds)
    return async(function()
        local completed = false
        local value = nil

        if not promise or not promise.and_then then
            return { timed_out = false, value = nil }
        end

        promise.and_then(function(result)
            value = result
            completed = true
        end)

        timeout_seconds = tonumber(timeout_seconds or 0) or 0

        if timeout_seconds <= 0 then
            while not completed do
                await(Async.sleep(0.25))
            end
            return { timed_out = false, value = value }
        end

        local elapsed = 0
        while not completed and elapsed < timeout_seconds do
            local step = math.min(1.0, timeout_seconds - elapsed)
            await(Async.sleep(step))
            elapsed = elapsed + step
        end

        return {
            timed_out = not completed,
            value = value,
        }
    end)
end

local function enemy_survived(stats)
    if not stats or type(stats.enemies) ~= "table" then return false end

    for _, enemy in ipairs(stats.enemies) do
        if tonumber(enemy.health or 0) > 0 then
            return true
        end
    end

    return false
end

local function stats_says_player_won_encounter(stats)
    if not stats then return false end

    if stats.ran or stats.fled or stats.escape then
        return false
    end

    local reason = tonumber(stats.reason or 0) or 0
    if reason == 1 then
        return true
    elseif reason == 2 or reason == 3 or reason == 4 then
        return false
    end

    local hp = tonumber(stats.health or stats.player_hp or stats.hp or 0) or 0
    if hp <= 0 then return false end
    if enemy_survived(stats) then return false end

    return true
end

local function get_hp_state(player_id)
    local max_hp = 0
    local hp = 0

    pcall(function()
        max_hp = tonumber(Net.get_player_max_health(player_id or 0) or 0) or 0
    end)

    pcall(function()
        if Net.get_player_health then
            hp = tonumber(Net.get_player_health(player_id) or 0) or 0
        else
            hp = max_hp
        end
    end)

    if hp <= 0 then hp = max_hp end
    return { hp = hp, max = max_hp }
end

local function restore_hp(player_id, state)
    if not state or not state.max or state.max <= 0 or not Net.is_player(player_id) then
        return
    end

    local hp = math.min(tonumber(state.hp or state.max) or state.max, state.max)
    pcall(Net.set_player_max_health, player_id, state.max)
    pcall(Net.set_player_health, player_id, hp)

    if Net.get_area_custom_property then
        local area_id = Net.get_player_area(player_id)
        if area_id and Net.get_area_custom_property(area_id, "Honor Saved HP") == "true" then
            print("UNIMPLEMENTED")
        end
    end
end

-- The existing pvp_hp/force_pvp_hp config keys now define the temporary
-- HP rule for every human tournament fighter, including NPC encounters.
local function tournament_battle_hp(tournament)
    local force_hp=tournament.config.force_pvp_hp
    if force_hp==nil then
        force_hp=tostring(tournament.config.pvp_mode or "auto"):lower()~="wcity"
    end
    if force_hp~=true then return nil end
    local hp=tournament.config.pvp_hp
    if type(hp)~="number" or not HostSettings.validate("pvp_hp",hp) then
        hp=HostSettings.PVP_HP_DEFAULT
    end
    return hp
end

local function apply_battle_hp(player_id,hp)
    if not hp then return nil end
    local original=get_hp_state(player_id)
    -- If there is no restorable snapshot, don't permanently change live HP.
    if original.max<=0 then
        print("[Flow] Could not snapshot tournament HP for "..tostring(player_id))
        return nil
    end
    local max_ok,max_result=pcall(Net.set_player_max_health,player_id,hp)
    local hp_ok,hp_result=pcall(Net.set_player_health,player_id,hp)
    if not max_ok or max_result==false or not hp_ok or hp_result==false then
        restore_hp(player_id,original)
        print("[Flow] Could not apply tournament HP for "..tostring(player_id))
        return nil
    end
    return original
end

local function battle_session(tournament)
    return {activity="tournament",lobby_id=tournament.config.lobby_id}
end

local function close_board_if_open(player_id,tournament)
    local state=presentation_state[player_id]
    if state and state.tournament_id==tournament.id and viewer_owns(tournament,player_id) then
        return TournamentFlow.close_board_for_player(player_id,false)
    end
    return async(function() return true end)
end

local function restore_if_not_switched(tournament,pid,hp)
    local lobby=EzLobby.get_for_player(pid)
    if lobby and lobby.id~=tournament.config.lobby_id then return end
    restore_hp(pid,hp)
end

local function run_player_vs_player(tournament, match, reward_candidates)
    return async(function()
        local p1 = match.player1.id
        local p2 = match.player2.id

        local session=battle_session(tournament)
        local reward_scope=BattleRewards.scope(tournament.config.battle_rewards,session)
        if match.player1.disconnected then return p2,p1 end
        if match.player2.disconnected then return p1,p2 end
        if not await(EzLobby.wait_for_battle({p1,p2},session,tournament.config.battle_timeout_seconds or BATTLE_TIMEOUT_SECONDS)) then
            if not EzLobby.can_start_battle(p1,session) then return p2,p1 end
            return p1,p2
        end
        await(close_board_if_open(p1,tournament))
        await(close_board_if_open(p2,tournament))

        local hp1,hp2
        local prepared=false
        local cleanup_done=false
        local function cleanup()
            if cleanup_done or not prepared then return end
            cleanup_done=true
            if Net.is_player(p1) then
                pcall(PlayerControl.release_capture,p1,"net-game-tourney/tournament-flow")
                restore_if_not_switched(tournament,p1,hp1)
            end
            if Net.is_player(p2) then
                pcall(PlayerControl.release_capture,p2,"net-game-tourney/tournament-flow")
                restore_if_not_switched(tournament,p2,hp2)
            end
        end

        -- Shared dispatch checks both exact reservations before applying
        -- any HP/input changes, and revalidates immediately before the engine.
        local ok,battle_promise,blocked=EzLobby.initiate_pvp(p1,p2,{
            session=session,prepare=function()
                prepared=true
                local hp=tournament_battle_hp(tournament)
                hp1=apply_battle_hp(p1,hp)
                hp2=apply_battle_hp(p2,hp)
                pcall(PlayerControl.acquire_capture,p1,"net-game-tourney/tournament-flow")
                pcall(PlayerControl.acquire_capture,p2,"net-game-tourney/tournament-flow")
                reward_scope.prepare(reward_candidates)
            end,
        })
        if not ok then
            reward_scope.clear()
            cleanup()
            print("[Flow] Could not initiate PvP: "..tostring(battle_promise))
            if blocked==p2 then return p1,p2 end
            return p2,p1
        end
        if not battle_promise or not battle_promise.and_then then reward_scope.clear() end
        if battle_promise and battle_promise.and_then then
            battle_promise.and_then(function()
                cleanup()
            end)
        end

        local timeout = await(await_with_timeout(
            battle_promise,
            tournament.config.battle_timeout_seconds or BATTLE_TIMEOUT_SECONDS
        ))

        if timeout.timed_out then
            reward_scope.clear()
            local winner_id, loser_id
            if math.random(1, 2) == 1 then
                winner_id, loser_id = p1, p2
            else
                winner_id, loser_id = p2, p1
            end

            print(string.format(
                "[Flow] PvP timeout: %s vs %s; random winner=%s",
                tostring(match.player1.name),
                tostring(match.player2.name),
                tostring(winner_id)
            ))

            return winner_id, loser_id
        end

        cleanup()
        if type(timeout.value)~="table" or timeout.value.cancelled or timeout.value.missing_battle_results then reward_scope.clear() end

        local result = timeout.value
        if result and result.ran then
            if result.player_id == p1 then
                return p2, p1
            elseif result.player_id == p2 then
                return p1, p2
            end
        end

        if result and tonumber(result.health or 0) > 0 then
            return p1, p2
        end

        return p2, p1
    end)
end

local function run_player_vs_npc(tournament, player, npc, reward_candidates)
    return async(function()
        local player_id = player.id

        local session=battle_session(tournament)
        local reward_scope=BattleRewards.scope(tournament.config.battle_rewards,session)
        if player.disconnected or not await(EzLobby.wait_for_battle({player_id},session,tournament.config.battle_timeout_seconds or BATTLE_TIMEOUT_SECONDS)) then
            return npc.id,player_id
        end
        await(close_board_if_open(player_id,tournament))
        local original_hp
        local prepared=false
        local cleanup_done=false
        local function cleanup()
            if cleanup_done or not prepared then return end
            cleanup_done=true
            if Net.is_player(player_id) then
                pcall(PlayerControl.release_capture,player_id,"net-game-tourney/tournament-flow")
                restore_if_not_switched(tournament,player_id,original_hp)
            end
        end

        -- This payload controls presentation, not grants. The NPC package
        -- consumes no_results when it builds the battle. Default to hidden,
        -- and enable the result screen only for a possible match-winning victory
        -- with successful reward registration.
        local battle_data={no_results=true,no_battle_rewards=true}
        local ok,battle_promise=EzLobby.initiate_encounter(player_id,npc.id,battle_data,{
            session=session,prepare=function()
                prepared=true
                original_hp=apply_battle_hp(player_id,tournament_battle_hp(tournament))
                pcall(PlayerControl.acquire_capture,player_id,"net-game-tourney/tournament-flow")
                if reward_scope.prepare(reward_candidates) then
                    battle_data.no_results=false
                    battle_data.no_battle_rewards=false
                end
            end,
        })
        if not ok then
            reward_scope.clear()
            cleanup()
            print("[Flow] Could not initiate NPC encounter: "..tostring(battle_promise))
            return npc.id,player_id
        end
        if not battle_promise or not battle_promise.and_then then reward_scope.clear() end
        if battle_promise and battle_promise.and_then then
            battle_promise.and_then(function()
                cleanup()
            end)
        end

        local timeout = await(await_with_timeout(
            battle_promise,
            tournament.config.battle_timeout_seconds or BATTLE_TIMEOUT_SECONDS
        ))

        if timeout.timed_out then
            reward_scope.clear()
            print(string.format(
                "[Flow] PvE timeout: %s vs %s; NPC advances",
                tostring(player.name),
                tostring(npc.name)
            ))
            return npc.id, player.id
        end

        cleanup()
        if type(timeout.value)~="table" or timeout.value.cancelled or timeout.value.missing_battle_results then reward_scope.clear() end

        if stats_says_player_won_encounter(timeout.value) then
            return player.id, npc.id
        end

        return npc.id, player.id
    end)
end

function TournamentFlow.resolve_npc_battle(tournament_id, round, match_index, match)
    return async(function()
        local tournament = State.get_tournament(tournament_id)
        if not tournament then return end

        local max_battles = MatchRules.max_battles(match)
        for battle_index = 1, max_battles do
            if match.completed then break end
            local result = TournamentCore.get_npc_battle_result(
                tournament_id,
                round,
                match_index,
                match.player1.id,
                match.player2.id,
                battle_index
            )
            if result then
                TournamentCore.record_battle(
                    tournament_id,
                    round,
                    match_index,
                    result.winner_id,
                    result.loser_id,
                    battle_index
                )
            end
            -- Small delay between battles if requested
            if not match.completed and battle_index < max_battles then
                await(Async.sleep(0.25))
            end
        end
    end)
end

function TournamentFlow.start_player_battle(tournament_id, round, match_index, match)
    return async(function()
        local tournament = State.get_tournament(tournament_id)
        if not tournament then return end

        local max_battles = MatchRules.max_battles(match)
        for battle_index = 1, max_battles do
            -- Skip if match already completed (should not happen)
            if match.completed then break end

            local winner_id, loser_id
            -- Recalculate after every recorded battle. A scheduled last
            -- initial fight may only tie the series, not win it.
            local reward_candidates=BattleRewards.eligible_players(match)

            if match.player1.type == "player" and match.player2.type == "player" then
                winner_id, loser_id = await(run_player_vs_player(tournament, match, reward_candidates))
            elseif match.player1.type == "player" and match.player2.type ~= "player" then
                winner_id, loser_id = await(run_player_vs_npc(tournament, match.player1, match.player2, reward_candidates))
            elseif match.player2.type == "player" and match.player1.type ~= "player" then
                winner_id, loser_id = await(run_player_vs_npc(tournament, match.player2, match.player1, reward_candidates))
            else
                -- Should not reach here; handled by resolve_npc_battle
                return
            end

            if winner_id and loser_id then
                TournamentCore.record_battle(
                    tournament_id,
                    round,
                    match_index,
                    winner_id,
                    loser_id,
                    battle_index
                )
            end

            -- If match is now completed, we can break early
            if match.completed then break end

            -- Short pause between battles
            if not match.completed and battle_index < max_battles then
                await(Async.sleep(0.5))
            end
        end
    end)
end

local function match_should_show_battle_progress(match, tournament)
    if not match then return false end
    if tournament.config.npc_only == true then return true end

    return match.player1.type == "player" or match.player2.type == "player"
end

function TournamentFlow.run_round_battles(tournament_id, round)
    return async(function()
        local tournament = State.get_tournament(tournament_id)
        if not tournament then return end

        local matches = tournament.matches[round_key(round)]
        if not matches then return end

        tournament.active_spectator_matches = {}

        for match_index, match in ipairs(matches) do
            if match_should_show_battle_progress(match, tournament) then
                tournament.active_spectator_matches[match_index] = match
            end
        end

        -- The bracket board stays closed for the entire battle phase.
        -- It is shown again only after every match in this round has resolved.
        local jobs = {}

        for match_index, match in ipairs(matches) do
            jobs[#jobs + 1] = async(function()
                if match.player1.type == "player" or match.player2.type == "player" then
                    await(TournamentFlow.start_player_battle(
                        tournament_id,
                        round,
                        match_index,
                        match
                    ))
                else
                    await(TournamentFlow.resolve_npc_battle(
                        tournament_id,
                        round,
                        match_index,
                        match
                    ))
                end

                tournament.active_spectator_matches[match_index] = nil

                if match.loser and match.loser.type == "player" and round < 3 then
                    match.loser.spectating = true
                    match.loser.wants_updates = true
                end

            end)
        end

        for _, job in ipairs(jobs) do
            await(job)
        end

        tournament.active_spectator_matches = {}
        -- This helper awaits its own close jobs and returns no promise, so call
        -- it directly rather than passing its nil return value to await().
        close_live_boards_for_tournament(tournament_id)
    end)
end

local function current_viewer_jobs(tournament, fn)
    local jobs = {}

    for_each_viewer(tournament, function(player_id)
        local state = presentation_state[player_id]
        if state and state.phase=="visible" and state.tournament_id == tournament.id then
            jobs[#jobs + 1] = fn(player_id, state)
        end
    end)

    return jobs
end

function TournamentFlow.squash_winner_before_move(tournament_id, round, match_index)
    return async(function()
        local tournament = State.get_tournament(tournament_id)
        if not tournament then return end

        local match = tournament.matches[round_key(round)]
            and tournament.matches[round_key(round)][match_index]
        if not match or not match.winner then return end

        local index = TournamentUI.get_participant_original_index(tournament, match.winner.id)
        if not index then return end

        local jobs = current_viewer_jobs(tournament, function(player_id, state)
            return TournamentUI.squash_mugshot(
                player_id,
                tournament_id,
                index,
                state.visual_epoch
            )
        end)

        for _, job in ipairs(jobs) do
            await(job)
        end
    end)
end

function TournamentFlow.unsquash_winner_after_move(tournament_id, round, match_index)
    return async(function()
        local tournament = State.get_tournament(tournament_id)
        if not tournament then return end

        local match = tournament.matches[round_key(round)]
            and tournament.matches[round_key(round)][match_index]
        if not match or not match.winner then return end

        local index = TournamentUI.get_participant_original_index(tournament, match.winner.id)
        if not index then return end

        local jobs = current_viewer_jobs(tournament, function(player_id, state)
            pcall(Net.play_sound_for_player, player_id, "/server/assets/tourney/sfx/mug-bleep.ogg")
            return TournamentUI.unsquash_mugshot(
                player_id,
                tournament_id,
                index,
                state.visual_epoch
            )
        end)

        for _, job in ipairs(jobs) do
            await(job)
        end
    end)
end

function TournamentFlow.greyscale_specific_loser(tournament_id, round, match_index)
    return async(function()
        local tournament = State.get_tournament(tournament_id)
        if not tournament then return end

        local match = tournament.matches[round_key(round)]
            and tournament.matches[round_key(round)][match_index]
        if not match or not match.loser then return end

        for_each_viewer(tournament, function(player_id)
            local state = presentation_state[player_id]
            if state and state.phase=="visible" and state.tournament_id == tournament.id then
                TournamentUI.tint_loser(player_id, tournament, match.loser.id)
            end
        end)
    end)
end

function TournamentFlow.move_winner_for_match(tournament_id, round, match_index)
    return async(function()
        local tournament = State.get_tournament(tournament_id)
        if not tournament then return end

        local match = tournament.matches[round_key(round)]
            and tournament.matches[round_key(round)][match_index]
        if not match or not match.winner then return end

        local new_positions = TournamentCore.calculate_round_positions(tournament_id, round)
        if not new_positions then return end

        local new_pos = nil
        for _, pos in ipairs(new_positions) do
            if pos.participant_id == match.winner.id then
                new_pos = pos
                break
            end
        end
        if not new_pos then return end

        for i, pos in ipairs(tournament.ui_state.positions or {}) do
            if pos.participant_id == match.winner.id then
                tournament.ui_state.positions[i] = {
                    participant_id = match.winner.id,
                    x = new_pos.x,
                    y = new_pos.y,
                    z = new_pos.z,
                }
                break
            end
        end
        tournament.ui_state.round = round

        for_each_viewer(tournament, function(player_id)
            local state = presentation_state[player_id]
            if state and state.phase=="visible" and state.tournament_id == tournament.id then
                TournamentUI.move_participant(
                    player_id,
                    tournament,
                    match.winner.id,
                    new_pos
                )
            end
        end)
    end)
end

function TournamentFlow.spawn_progress_bar_for_match(tournament_id, round, match_index)
    return async(function()
        local tournament = State.get_tournament(tournament_id)
        if not tournament then return {} end

        local overlays = {}
        for_each_viewer(tournament, function(player_id)
            pcall(Net.play_sound_for_player, player_id, "/server/assets/tourney/sfx/bar-move.ogg")
            local state = presentation_state[player_id]
            if state and state.phase=="visible" and state.tournament_id == tournament.id then
                local overlay_id = TournamentUI.add_progress_bar_with_overlay(
                    player_id,
                    tournament,
                    round,
                    match_index
                )
                if overlay_id then
                    local remove=state.visuals:guard(function()
                        TournamentUI.remove_progress_bar_overlay(player_id,overlay_id)
                    end,overlay_id)
                    overlays[player_id]={id=overlay_id,epoch=state.visual_epoch,remove=remove}
                end
            end
        end)

        return overlays
    end)
end

function TournamentFlow.remove_progress_bar_overlays(overlays)
    for _,overlay in pairs(overlays or {}) do
        if overlay.remove then overlay.remove() end
    end
end

-- =========================================================================
-- MODIFIED: process_round_one_by_one
-- New order: spawn bar -> squash -> move -> wait -> remove bar -> unsquash
-- =========================================================================
function TournamentFlow.process_round_one_by_one(tournament_id, round)
    return async(function()
        local tournament = State.get_tournament(tournament_id)
        if not tournament then return end

        local matches = tournament.matches[round_key(round)]
        if not matches then return end

        for match_index, match in ipairs(matches) do
            if match.completed then
                if match.loser then
                    await(TournamentFlow.greyscale_specific_loser(
                        tournament_id,
                        round,
                        match_index
                    ))
                end

                if match.winner then
                    -- NEW ORDER:
                    -- 1. Spawn progress bar overlay (winner still full size)
                    local overlays = await(TournamentFlow.spawn_progress_bar_for_match(
                        tournament_id,
                        round,
                        match_index
                    ))
                    
                    -- 2. Squash the winner (overlay visible)
                    await(TournamentFlow.squash_winner_before_move(
                        tournament_id,
                        round,
                        match_index
                    ))
                    await(Async.sleep(0.3))

                    -- 3. Move the winner to the next bracket (still squashed, overlay visible)
                    await(TournamentFlow.move_winner_for_match(
                        tournament_id,
                        round,
                        match_index
                    ))

                    -- 4. Keep the mask until the last (fully transparent)
                    -- reveal frame has arrived. The final tier is longer.
                    -- Do not count the squash time; it may finish early for
                    -- viewers whose mugshot is already squashed.
                    local hold=0.6
                    if constants.reveal_enabled(tournament.config) then
                        local reveal=constants.progress_reveal_seconds[round] or 0
                        hold=math.max(hold,reveal-0.3+0.1)
                    end
                    await(Async.sleep(hold))
                    -- 5. Remove the overlay
                    TournamentFlow.remove_progress_bar_overlays(overlays)

                    -- 6. Unsquash the winner (now back to full size)
                    await(TournamentFlow.unsquash_winner_after_move(
                        tournament_id,
                        round,
                        match_index
                    ))
                    
                    await(Async.sleep(0.3))
                end

                if match_index < #matches then
                    await(Async.sleep(0.5))
                end
            end
        end

        tournament.revealed_rounds[round] = true
    end)
end

function TournamentFlow.announce_champion(tournament_id)
    return async(function()
        local tournament = State.get_tournament(tournament_id)
        if not tournament then return end

        local winner = TournamentCore.get_winner(tournament_id)
        if not winner then return end

        tournament.champion = winner

        for_each_viewer(tournament, function(player_id)
            local state = presentation_state[player_id]
            if state and state.phase=="visible" and state.tournament_id == tournament.id then
                TournamentUI.show_champion_indicator(player_id, tournament)
                pcall(Net.play_sound_for_player, player_id, "/server/assets/tourney/sfx/cheer.ogg")
            end
        end)
    end)
end

function TournamentFlow.run_tournament(tournament_id)
    return async(function()
        local tournament = State.get_tournament(tournament_id)
        if not tournament then return end

        tournament.current_round = 0
        tournament.status = "starting"
        TournamentCore.update_positions(tournament_id, 0)

        await(TournamentFlow.show_board_to_all(tournament_id))
        await(Async.sleep(2.0))
        await(TournamentFlow.hide_board_from_all(tournament_id, false))

        for round = 1, 3 do
            tournament.current_round = round
            tournament.status = "round_" .. tostring(round)

            -- Matchups remain visible through the tournament bracket UI.
            -- Do not send round matchup lists as chat messages.
            await(TournamentFlow.run_round_battles(tournament_id, round))

            if not TournamentCore.is_round_complete(tournament_id, round) then
                print("[Flow] ERROR: Round " .. tostring(round) .. " did not complete")
                await(TournamentFlow.hide_board_from_all(tournament_id, false))
                if type(tournament.config.on_complete) == "function" then
                    tournament.config.on_complete(tournament_id, nil, "round_incomplete")
                end
                TournamentCore.cleanup_tournament(tournament_id)
                return
            end

            await(TournamentFlow.show_board_to_all(tournament_id))
            await(Async.sleep(1.0))
            await(TournamentFlow.process_round_one_by_one(tournament_id, round))
            await(Async.sleep(1.0))

            if round < 3 then
                await(TournamentFlow.hide_board_from_all(tournament_id, false))

                if not TournamentCore.advance_round(tournament_id) then
                    print("[Flow] ERROR: Failed to advance after round " .. tostring(round))
                    if type(tournament.config.on_complete) == "function" then
                        tournament.config.on_complete(tournament_id, nil, "advance_failed")
                    end
                    TournamentCore.cleanup_tournament(tournament_id)
                    return
                end
            end
        end

        local champion = TournamentCore.get_winner(tournament_id)
        tournament.champion = champion
        tournament.status = "finished"

        await(TournamentFlow.announce_champion(tournament_id))
        await(Async.sleep(3.0))
        await(TournamentFlow.hide_board_from_all(tournament_id, false))

        if type(tournament.config.on_complete) == "function" then
            tournament.config.on_complete(tournament_id, champion, nil)
        end

        TournamentCore.cleanup_tournament(tournament_id)
    end)
end

function TournamentFlow.handle_player_disconnect(player_id)
    TournamentFlow.interrupt_board_for_player(player_id,"disconnect")
end

return TournamentFlow