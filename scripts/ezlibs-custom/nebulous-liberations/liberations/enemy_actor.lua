-- World actor operations for ordinary enemy bots and the real player boss.
local A={}
local suffix={["Up Left"]="UL",["Up Right"]="UR",["Down Left"]="DL",["Down Right"]="DR",Up="U",Down="D",Left="L",Right="R"}
function A.live(e)
    if not e or not e.id then return false end
    if e.player_id then
        return Net.is_player(e.player_id) and Net.get_player_area(e.player_id)==e.instance.area_id
    end
    return Net.is_bot(e.id)
end
function A.direction(e)
    if e.player_id then return e.direction or "Down" end
    return Net.get_bot_direction(e.id)
end
function A.face(e,d)
    if not d then return end
    e.direction=d
    if e.player_id then
        if Net.set_player_direction then pcall(Net.set_player_direction,e.id,d)
        elseif suffix[d] then pcall(Net.animate_player,e.id,"IDLE_"..suffix[d],true) end
    else Net.set_bot_direction(e.id,d) end
end
function A.animate(e,state,loop)
    -- The human keeps their own Navi's animation/texture and battle package.
    -- Enemy-specific ATTACK/HOLD states may not exist on that avatar.
    if e.player_id then
        if state:sub(1,5)=="IDLE_" then A.face(e,A.direction(e)) end
        return
    end
    Net.animate_bot(e.id,state,loop)
end
-- Native snap fallback. Never interpolate a player-backed boss between tiles.
local function snap_player_keyframes(e,x,y,z)
    if not A.live(e) then return false end
    local frames={{duration=0,properties={
        {property="X",value=x+.5,ease="Linear"},
        {property="Y",value=y+.5,ease="Linear"},
        {property="Z",value=z,ease="Linear"},
    }}}
    if type(Net.animate_player_properties)~="function" then return false end
    local ok,result=pcall(Net.animate_player_properties,e.id,frames)
    if not ok or result==false then return false end
    Async.await(Async.sleep(.042))
    if not A.live(e) or e.instance.versus_result then return false end
    e.x,e.y,e.z=x,y,z
    local p=e.instance.commander_player
    if p then p.x,p.y,p.z=x+.5,y+.5,z end
    return true
end
function A.warp_player(e,x,y,z,d)
    if not A.live(e) then return false end
    A.face(e,d)
    local moved=false
    for _,name in ipairs({"move_player","set_player_position"}) do
        if type(Net[name])=="function" then
            local ok,result=pcall(Net[name],e.id,x+.5,y+.5,z)
            if ok and result~=false then moved=true;break end
        end
    end
    if not moved then
        -- Native keyframe fallback, with zero duration rather than a slide.
        return snap_player_keyframes(e,x,y,z)
    end
    if not A.live(e) or e.instance.versus_result then return false end
    e.x,e.y,e.z=x,y,z
    local p=e.instance.commander_player
    if p then p.x,p.y,p.z=x+.5,y+.5,z end
    return true
end
return A
