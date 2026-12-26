-- Opt-in map author tool. Only the scratch copy is edited. Its preview bots
-- are owned by the reserved station, so all normal release paths remove them.
local Player=require("scripts/player-interface/main")
local Menu=require("scripts/net-games/menuAPI/main")
local position=require("scripts/indy-trains/alignment").position
local M={}
local steps={1/64,1/32,1/16,1/8,1/4,1/2,1}
local function copy(src)
    local dest={}
    for k,v in pairs(src) do dest[k]=v end
    return dest
end
local function draft(t)
    local d=copy(t)
    d.adjust={}
    for role,v in pairs(t.adjust) do d.adjust[role]=copy(v) end
    return d
end
local function output(t,d)
    local lines={"[trains] Calibration "..t.area.." / "..t.name.." ("..t.dir..")",
        "Car Count = "..d.cars,"Car Spacing = "..d.spacing,"Passenger Car = "..d.seat}
    for _,role in ipairs({"Passenger","Car","Driver","Engine","Pedestal","Lightpath","Exit"}) do
        for _,axis in ipairs({"x","y","z"}) do
            if d.adjust[role][axis]~=t.adjust[role][axis] then
                lines[#lines+1]=role.." "..axis:upper().." Offset = "..d.adjust[role][axis]
            end
        end
    end
    print(table.concat(lines,"\n"))
end
local function field(key,label,value,reserve)
    return {id=key,text=label,value=tostring(value),adjust={kind="choice",reserve=reserve or "-0.015625"}}
end

function M.open(pid,t,token,create,spawn,remove,cleanup)
    local session=assert(Player.begin_scripted_camera(pid,"indy-trains:preview",{capture=true}))
    local closed=false
    token.idle=0
    local function dispose()
        if closed then return end
        closed=true
        cleanup()
    end
    session:on_close(dispose)
    token.close=function()
        if closed then return end
        if session:is_alive() then session:close("preview_finished") end
        dispose()
    end
    token.valid=function()
        return not closed and session:is_alive() and t.owner==token
            and Player.CameraFocus.is_current(session.camera_handle)
            and (not Net.is_player or Net.is_player(pid)) and Net.get_player_area(pid)==t.area
    end
    local camera=assert(session:camera())
    local avatar=assert(Net.get_player_avatar(pid),"preview requires a player avatar")
    assert(avatar.texture_path and avatar.animation_path,"incomplete avatar")
    local roles={"Passenger","Car","Engine","Driver","Lightpath"}
    if t.profile.Pedestal then roles[#roles+1]="Pedestal" end
    if not t.fixed_exit then roles[#roles+1]="Exit" end
    local roleIndex,stepIndex=1,3
    local d=draft(t)
    create(t,t.stop)
    d.bots=t.bots
    spawn(d,"Lightpath",d.stop)
    spawn(d,"Passenger",d.stop,avatar)
    local function draw(focus)
        local role=roles[roleIndex]
        if role=="Exit" and not d.bots.Exit then spawn(d,"Exit",d.stop,avatar)
        elseif role~="Exit" then remove(d,"Exit") end
        for i=2,8 do
            if i<=d.cars then
                if not d.bots[i] then spawn(d,i,d.stop) end
            else remove(d,i) end
        end
        for key,id in pairs(d.bots) do
            local p=position(d,key,d.stop)
            Net.move_bot(id,p.x,p.y,p.z)
        end
        if focus then
            local target=role=="Car" and d.cars>1 and d.cars or role
            local p=position(d,target,d.stop)
            -- Leave the subject above and to the left of the corner menu.
            assert(camera:move_to(p.x+1.625,p.y-.125,p.z))
        end
    end
    local function rows()
        local role=roles[roleIndex]
        local v=d.adjust[role]
        return {
            field("part","Part",role,"Passenger"),
            field("x","X Offset",v.x),field("y","Y Offset",v.y),field("z","Z Offset",v.z),
            field("step","Step",steps[stepIndex]),field("cars","Cars",d.cars),
            field("spacing","Spacing",d.spacing),field("seat","Seat",d.seat),
            {id="reset",text="Reset Preview"},{id="print",text="Print Values"},
            {id="close",text="Close"}
        }
    end
    local function edit(key,delta,st)
        if not token.valid() then token.close() return end
        token.idle=0
        local step=steps[stepIndex]
        local v=d.adjust[roles[roleIndex]]
        if key=="close" then token.close() return
        elseif key=="print" then output(t,d) return
        elseif key=="reset" then d=draft(t)
        elseif key=="part" then roleIndex=(roleIndex-1+delta)%#roles+1
        elseif key=="step" then stepIndex=(stepIndex-1+delta)%#steps+1
        elseif key=="cars" then
            d.cars=math.max(1,math.min(8,d.cars+delta))
            d.seat=math.min(d.seat,d.cars)
        elseif key=="spacing" then d.spacing=math.max(1/64,math.min(8,d.spacing+step*delta))
        elseif key=="seat" then d.seat=(d.seat-1+delta)%d.cars+1
        else v[key]=v[key]+delta*step end
        if key~="step" then
            draw(key=="part" or key=="seat" or key=="reset" or key=="cars")
        end
        Menu.set_rows(pid,rows(),true)
    end
    local function dispatch(row,delta,st)
        if Menu.get_state(pid)~=st or closed then return true end
        if delta and not row.adjust then return true end
        local ok,err=pcall(edit,row.id,delta or 1,st)
        if not ok then token.close() error(err) end
        return true
    end
    draw(true)
    local st=assert(Menu.open(pid,{
        type="option_menu",title="Train Preview",rows=rows(),parent_session=session,
        anchor="bottom_right",visible_rows=3,counter=false,text_scale=1.5,
        auto_cancel=false,close_on_select=false,input_policy="settings",
        vertical_navigation_priority=true,replace_changed_glyphs=true,
        on_horizontal=function(row,_,delta,state) return dispatch(row,delta,state) end,
        on_confirm=function(row,_,state) return dispatch(row,nil,state) end,
        on_cancel=function() token.close() return true end,
        on_close=token.close
    }))
    st.view:defer(function()
        -- A parent close also disposes its child. Avoid closing it recursively.
        if not session.closing then token.close() end
    end)
end
return M
