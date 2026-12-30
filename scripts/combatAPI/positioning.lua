-- Movement intent is separate from the strike geometry and native AI handler.
local P={}
P.defaults={shademan_ambush="Ambush",roll_heart_whip="Adjacent",bladia_strike="Target",
    shockwave_line="Align",simple_charge="Approach"}
function P.configure(p,ai,override)
    local mode=p.positioning
    if not mode or mode=="" or mode=="Auto" then
        mode=P.defaults[ai] or "Profile"
        if override and override~="Auto" then mode="Profile" end
    end
    p.positioning=mode
    p.special=mode=="Ambush" or mode=="Adjacent"
    p.aim_target=p.special or mode=="Target"
    p.go_back=p.recovery_mode=="Return" or (p.special and p.recovery_mode~="Stay")
    if p.aim_target then
        p.detection=p.detection or (p.special and 10 or 2)
        if not p.targeting or p.targeting=="Auto" then p.targeting="Nearest" end
    elseif mode~="Profile" then
        p.movement.mode=mode:lower()
    end
end
function P.in_range(e,p,t)
    return not p.detection or math.max(math.abs(math.floor(t.x)-e.x),math.abs(math.floor(t.y)-e.y))<=p.detection
end
-- The first two directions match ShadeMan's available downward attack poses.
function P.direction_allowed(p,d,D)
    if not p.allowed_attack_directions then return true end
    for _,name in ipairs(p.allowed_attack_directions) do
        if D[name]==d then return true end
    end
    return false
end
function P.destinations(e,p,t,clear,D)
    local x,y=math.floor(t.x),math.floor(t.y)
    local offsets={{0,-1,D.DOWN_LEFT},{-1,0,D.DOWN_RIGHT},{0,1,D.UP_RIGHT},{1,0,D.UP_LEFT}}
    if not p.special then
        local dx,dy=x-e.x,y-e.y
        local d=math.abs(dx)>math.abs(dy) and (dx>0 and D.DOWN_RIGHT or D.UP_LEFT)
            or (dy>0 and D.DOWN_LEFT or D.UP_RIGHT)
        if not P.direction_allowed(p,d,D) then return {} end
        return {{x=e.x,y=e.y,direction=d,anchor={x=x,y=y,z=e.z}}}
    end
    local options={}
    for i,o in ipairs(offsets) do
        local a,b=x+o[1],y+o[2]
        if P.direction_allowed(p,o[3],D) and (i<=2 or p.positioning=="Adjacent") and clear(e.instance,e,a,b,e.z,true) then
            options[#options+1]={x=a,y=b,direction=o[3]}
        end
    end
    return options
end
return P
