-- Data-only bridge from the systemd repository monitor to ezannounce.
-- No generated Lua is loaded and no tracked announcement feed is modified.
local logger = require('scripts/logger/logger').register('ezannounce'):register_subsystem("deployment")
local M = {}
local DEFAULT_NOTICE = "/run/net-battle-server-repo-monitor/notice"
local POLL_SECONDS = 2
local MAX_NOTICE_BYTES = 512
local STALE_GRACE = 180
local started = false

local function read_notice(path, now)
    local f = io.open(path, "rb")
    if not f then return nil end
    local data = f:read(MAX_NOTICE_BYTES + 1)
    f:close()
    if not data or #data > MAX_NOTICE_BYTES then return nil end
    local token, state, deadline = data:match("^ONB_UPDATE_NOTICE_V1\n([%w%-]+)\n(%a+)\n(%d+)\n$")
    if not token or #token > 128 or #deadline > 12 then return nil end
    deadline = tonumber(deadline)
    if state ~= "pending" and state ~= "cancelled" then return nil end
    if deadline < now - STALE_GRACE or deadline > now + 86400 then return nil end
    return {token=token,state=state,deadline=deadline}
end
M.read_notice = read_notice

local function ack(path, token, now)
    local dir = path:match("^(.*)/[^/]+$")
    if not dir then return false end
    local tmp, target = dir.."/ack/ack.tmp", dir.."/ack/ack"
    local f = io.open(tmp, "wb")
    if not f then return false end
    local wrote = f:write(token, " ", tostring(now), "\n")
    local closed = f:close()
    if not wrote or not closed then return false end
    return os.rename(tmp, target) == true
end

local function current_players()
    local players = {}
    -- Enumerate every area (including instances) rather than only players
    -- whose persistent announcement mailbox happened to initialize.
    for _, area in ipairs(assert(Net.list_areas(), "No area list")) do
        for _, id in ipairs(assert(Net.list_players(area), "No player list")) do
            if not Net.is_player or Net.is_player(id) then players[id] = true end
        end
    end
    return players
end

local function can_show_message(id)
    for _, name in ipairs({"is_player_battling", "is_player_in_widget", "is_player_input_locked"}) do
        local check = Net[name]
        -- If the native API can't confirm a free player, email + ring alone
        -- is safer than interrupting a battle or a captured MenuAPI input.
        if type(check) ~= "function" then return false end
        local ok, busy = pcall(check, id)
        if not ok or busy then return false end
    end
    local interface = package.loaded["scripts/player-interface/main"]
    if interface and interface.get_active and interface.get_active(id) then return false end
    return true
end

local function timing(deadline, now)
    local remaining = deadline - now
    if remaining <= 0 then return "shortly" end
    if remaining <= 10 then return "in a few seconds" end
    if remaining < 60 then return "in less than a minute" end
    if remaining == 60 then return "in about 1 minute" end
    return "in about "..math.ceil(remaining/60).." minutes"
end

-- Construct a session-only email using the authored maintenance example's
-- icon, sender, title and message style. IDs are unique per deployment/phase.
local function send_mail(email, bus, id, notice, phase, now)
    local cancelled = phase == "cancelled"
    local when = timing(notice.deadline, now)
    local body = cancelled
        and "The planned server update has been cancelled. The server will remain online."
        or ("The server will restart "..when.." for a server update.\nPlease log out to avoid issues.")
    local mail = {
        id = "ANN_UPDATE_"..notice.token.."_"..phase,
        icon = 1, from = "Admin",
        title = cancelled and "Server Maintenance Cancelled" or "Server Maintenance",
        body = body, mug_texture_path = "", mug_animation_path = "", read = false,
    }
    -- Don't schedule a blind textbox in the middle of a battle/minigame.
    -- Ring now; the caller shows one toast-style dialogue when safe.
    local ok, sent = pcall(email.send_temp, id, mail, {notify=false})
    if not ok or sent ~= true then return false end
    if Net.ring_player_hud then pcall(Net.ring_player_hud, id) end
    pcall(function() bus:emit("announcement_sent", {player_id=id,announcement_id=mail.id}) end)
    return true
end

function M.new(email, bus, options)
    options = options or {}
    local clock = options.clock or os.time
    local path = options.path or (os.getenv and os.getenv("ONB_UPDATE_NOTICE_PATH")) or DEFAULT_NOTICE
    local read = options.read_notice or read_notice
    local write_ack = options.ack or ack
    local players = options.players or current_players
    local active, states = nil, {}
    local ack_error = false
    local controller = {}

    function controller.disconnect(id) states[id] = nil end

    function controller.poll()
        local now = clock()
        local notice = read(path, now)
        if not notice and active and active.state == "pending" then
            -- Notice removed before restart means the old online process
            -- can report cancellation, including unexpected monitor exit.
            notice = {token=active.token,state="cancelled",deadline=now}
        end
        if not notice then
            active, states = nil, {}
            return
        end
        if not active or notice.token ~= active.token then
            active, states = notice, {}
            ack_error = false
        end
        active = notice
        local online = players()
        for id in pairs(states) do
            if not online[id] then states[id] = nil end
        end
        local all_sent = true
        for id in pairs(online) do
            local st = states[id]
            if not st then st = {}; states[id] = st end
            local phase
            if notice.state == "cancelled" then
                if (st.initial or st.reminder) and not st.cancelled then phase="cancelled" end
            elseif notice.deadline - now <= 60 then
                if not st.reminder then phase="reminder" end
            elseif not st.initial and not st.reminder then
                phase="initial"
            end
            if phase then
                if send_mail(email, bus, id, notice, phase, now) then
                    st[phase], st.popup = true, phase
                    st.failure_phase = nil
                else
                    all_sent = false
                    if st.failure_phase ~= phase then
                        st.failure_phase = phase
                        logger:warn("Maintenance email dispatch failed for player:", tostring(id), phase)
                    end
                end
            end
            if st.popup and can_show_message(id) and Net.message_player then
                local text = st.popup == "cancelled"
                    and "Server Maintenance: the planned restart was cancelled."
                    or ("Server Maintenance: restart "..timing(notice.deadline, now)..". Check your mail.")
                local ok, result = pcall(Net.message_player, id, text)
                if ok and result ~= false then st.popup = nil end
            end
        end
        -- Only acknowledge after dispatching mail to every currently online
        -- player. Empty servers can acknowledge; late joins get time-left mail.
        if notice.state == "pending" and all_sent then
            if not write_ack(path, notice.token, now) then
                if not ack_error then
                    ack_error = true
                    logger:warn("Maintenance announcement ACK could not be written:", path)
                end
                return false
            end
            ack_error = false
        end
        return true
    end
    return controller
end

function M.start(email, bus)
    if started then return end
    started = true
    local controller = M.new(email, bus)
    Net:on("player_disconnect", function(ev)
        if ev then controller.disconnect(ev.player_id) end
    end)
    local function poll()
        local ok, err = pcall(controller.poll)
        if not ok then logger:warn("Maintenance notice poll failed:", tostring(err)) end
        if Async and Async.sleep then Async.sleep(POLL_SECONDS).and_then(poll) end
    end
    poll()
end

return M
