-- Conductor UI and the transition to a Player Interface cinematic.
local Menu=require("scripts/net-games/menuAPI/main")
local Player=require("scripts/player-interface/main")
local Tracks=require("scripts/indy-trains/tracks")
local M={}
local handoff="indy-trains:boarding"

local function status(s,r)
    if r.calibration then
        if Tracks.busy(s.train) or Tracks.freight(s.train)>0 then return "Busy",false end
        return nil,true
    end
    if r.kind=="label" then return nil,false end
    if r.kind=="message" then return nil,true end
    if r.server and not r.server.online then return "Offline",false end
    if Tracks.busy(s.train) or Tracks.busy(r.dest) then return "Busy",false end
    if Tracks.freight(s.train)>0 or Tracks.freight(r.dest)>0 then return "Wait",true end
    return r.server and "Remote" or nil,true
end

function M.open(pid,s,available,board)
    if Menu.is_open(pid) or Player.get_active(pid) or Player.CameraFocus.get_current(pid) or not available() then return end
    local routes=s.routes
    if s.train.calibrate then
        routes={}
        for i,r in ipairs(s.routes) do routes[i]=r end
        routes[#routes+1]={title="Calibrate Train",calibration=true}
    end
    local function rows()
        local list={}
        for i,r in ipairs(routes) do
            local right,enabled=status(s,r)
            list[i]={id="route_"..i,text=r.title,right=right,enabled=enabled}
        end
        return list
    end
    return Menu.live(pid,{
        type="option_menu",title="Where to?",visible_rows=6,auto_cancel=true,
        vertical_navigation_priority=true,scroll_navigation="browse",
        counter=false,centered=true,
        width_samples={"Destination"},layout={right_width_samples={"Offline","Remote","Busy","Wait"}},refresh_interval=.2,
        is_valid=function() return available() and not Player.CameraFocus.get_current(pid) end,
        build_rows=rows,close_on_select=false,
        on_select=function(row,_,st)
            if not st.view:is_current() or not available() or Player.CameraFocus.get_current(pid) then return true end
            local i=tonumber(row.id:match("^route_(%d+)$"))
            local route=routes[i]
            if not route then return true end
            local _,allowed=status(s,route)
            if not allowed then st.view:invalidate() return true end
            if route.kind=="message" then
                if st.view:close("select") then
                    Net.message_player(pid,route.value,s.mug,s.anim)
                end
                return true
            end
            -- Hold one shared lock across the switch between root sessions.
            -- A failed reservation or camera acquisition must release it too.
            Player.acquire_capture(pid,handoff)
            local ok,err=pcall(function()
                if st.view:close("select") and available() then board(route) end
            end)
            Player.release_capture(pid,handoff)
            if not ok then error(err) end
            return true
        end
    })
end

function M.owns(q)
    return q.session and q.session:is_alive()
        and Player.CameraFocus.is_current(q.session.camera_handle)
end

function M.begin(q,interrupted)
    if q.session then
        assert(M.owns(q),"train camera is no longer current")
        return
    end
    local session,err=Player.begin_scripted_camera(q.pid,"indy-trains",{capture=true})
    assert(session,err or "unable to acquire train controls")
    q.session=session
    session:on_close(function()
        if q.session~=session then return end
        q.session=nil
        if q.faded and Player.CameraFocus.is_current(session.camera_handle) then
            pcall(function() Player.get_camera_controller(q.pid):fadePlayerCamera({r=0,g=0,b=0,a=0},0) end)
        end
        interrupted(q)
    end)
    q.camera=assert(session:camera())
end

function M.fade(q,alpha,seconds)
    assert(M.owns(q),"train cannot fade another camera")
    local controller=assert(Player.get_camera_controller(q.pid),"missing camera controller")
    q.faded=alpha~=0 or seconds>0
    controller:fadePlayerCamera({r=0,g=0,b=0,a=alpha},seconds)
end

function M.restore(q,disconnected)
    local session=q.session
    if not session then return end
    if not disconnected and q.faded and M.owns(q) then pcall(M.fade,q,0,0) end
    q.session,q.camera=nil,nil
    if session:is_alive() then session:close("train_finished") end
end
return M
