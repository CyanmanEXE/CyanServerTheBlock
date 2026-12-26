local Align = require("scripts/indy-trains/alignment")
local M = {}
local colors = {orange=true, blue=true, gray=true, cyan=true, red=true, green=true}
local function text(v)
    return tostring(v or ""):match("^%s*(.-)%s*$")
end
local function optional(v)
    if text(v) ~= "" and text(v):lower() ~= "auto" then return v end
end
local function number(v, key)
    local n = tonumber(v)
    assert(n and math.abs(n) < math.huge, "invalid "..key.." ("..text(v)..")")
    return n
end
local function elevation(v,key)
    if optional(v) and tonumber(v) ~= -1 then
        local n = number(v,key)
        assert(n >= 0, "negative "..key)
        return n
    end
end
local function ref(objects, value, key, kind)
    if not optional(value) or tonumber(value)==0 then return end
    local obj = assert(objects[text(value)], "missing "..key.." object #"..text(value))
    assert(text(obj.type)=="" or obj.type==kind, "expected "..kind.." for "..key)
    return obj
end
local function point(obj, key, z)
    return {x=number(obj.x,key.." X"), y=number(obj.y,key.." Y"), z=number(z or obj.z,key.." Z")}
end
local function track_point(objects, p, key, z, fallback)
    local obj = ref(objects,p[key.." Point"],key,"Train "..key)
    if not obj then
        local x,y = text(p[key]):match("^([^,]+),([^,]+)$")
        if x then return point({x=x,y=y},key,z or fallback) end
        obj = assert(ref(objects,p[key],key,"Train "..key),"missing "..key)
    end
    return point(obj,key,z)
end

local function floor_exists(area,pos)
    if not Net.get_tile then return true end
    local ok,tile = pcall(Net.get_tile,area,math.floor(pos.x),math.floor(pos.y),math.floor(pos.z))
    return ok and tile and tonumber(tile.gid) and tonumber(tile.gid)>0
end

function M.parse(area,obj,objects,conductor,warn)
    local p = obj.custom_properties or {}
    local kind = obj.type=="Train Config" and text(optional(p["Train Type"]) or "Passenger"):lower()
        or obj.type:lower()
    local cargo = kind=="cargo" or kind=="cargo train"
    assert(cargo or kind=="passenger" or kind=="passenger train","unknown Train Type")
    local t = {area=area,name=text(optional(p["Train ID"]) or obj.name),cargo=cargo,properties=p,adjust={}}
    assert(t.name~="","missing train name")
    local z = elevation(p["Track Z"],"Track Z") or elevation(p["Train Z"],"Train Z")
    t.start = track_point(objects,p,"Start",z,obj.z)
    t.finish = track_point(objects,p,"End",z,obj.z)
    local dx,dy = t.finish.x-t.start.x,t.finish.y-t.start.y
    local eps = .0001
    assert((math.abs(dx)<eps) ~= (math.abs(dy)<eps),"expected a straight, nonzero track")
    local axis = math.abs(dx)<eps and "y" or "x"
    local other = axis=="x" and "y" or "x"
    t.dir = axis=="x" and (dx>0 and "DR" or "UL") or (dy>0 and "DL" or "UR")
    t.profile = Align.profiles[t.dir]
    if optional(p.Direction) then
        local d = text(p.Direction):upper()
        assert(d==t.dir or d==t.profile.direction:upper(),"track requires "..t.profile.direction)
    end
    t.color = text(optional(p.Color) or "orange"):lower()
    if not colors[t.color] then warn("unknown color "..t.color..", using orange") t.color="orange" end
    local speed = number(optional(p.Speed) or 1,"Speed")
    assert(speed>0,"Speed must be positive")
    local rate = .25/speed
    t.duration = math.abs(t.finish[axis]-t.start[axis])*rate
    local profile = ref(objects,optional(p["Alignment Profile"]) or p.Profile,"Profile","Train Profile")
    local shared = profile and profile.custom_properties or {}
    for _,role in ipairs({"Driver","Engine","Car","Pedestal","Lightpath","Passenger","Exit"}) do
        local delta = {}
        for _,a in ipairs({"X","Y","Z"}) do
            local key = role.." "..a.." Offset"
            delta[a:lower()] = number(optional(p[key]) or optional(shared[key]) or 0,key)
        end
        t.adjust[role] = delta
    end
    t.cars=number(optional(p["Car Count"]) or 1,"Car Count")
    t.spacing=number(optional(p["Car Spacing"]) or 1,"Car Spacing")
    assert(t.cars%1==0 and t.cars>=1 and t.cars<=8,"Car Count must be an integer from 1 to 8")
    assert(t.spacing>0 and t.spacing<=8,"Car Spacing must be positive and at most 8 tiles")
    if cargo then return t end
    t.seat=number(optional(p["Passenger Car"]) or 1,"Passenger Car")
    assert(t.seat%1==0 and t.seat>=1 and t.seat<=t.cars,"Passenger Car must refer to an existing car")
    t.calibrate=text(p.Calibration):lower()=="true" or text(p.Calibration)=="1"
    t.stop = track_point(objects,p,"Stop",z,obj.z)
    assert(math.abs(t.stop[other]-t.start[other])<eps and
        (t.stop[axis]-t.start[axis])*(t.stop[axis]-t.finish[axis])<0,"Stop must be between Start and End")
    t.first = math.abs(t.stop[axis]-t.start[axis])*rate
    t.last = math.abs(t.finish[axis]-t.stop[axis])*rate
    local platform = ref(objects,p.Platform,"Platform","Train Platform")
    local boarding = ref(objects,p["Boarding Point"],"Boarding Point","Train Boarding Point")
    local exit = ref(objects,p["Exit Point"],"Exit Point","Train Exit Point")
    t.platform = elevation(p["Platform Z"],"Platform Z") or (platform or exit or boarding or conductor or t.stop).z
    if boarding then
        t.boarding = point(boarding,"Boarding Point")
        assert(floor_exists(area,t.boarding),"empty Boarding Point")
    end
    t.fixed_exit = exit~=nil
    t.exit = exit and point(exit,"Exit Point") or Align.position(t,"Exit",t.stop)
    if not floor_exists(area,t.exit) then
        -- A few legacy maps have a stale Platform Z. Only repair an inferred exit.
        assert(not exit and not platform and conductor and conductor.z~=t.platform,"empty exit tile")
        t.platform = conductor.z
        t.exit = Align.position(t,"Exit",t.stop)
        assert(floor_exists(area,t.exit),"empty exit tile on both platform and conductor layers")
        warn("empty exit, using conductor layer "..t.platform)
    end
    return t
end

function M.load(warn)
    local areas,stations,cargo = {},{},{}
    for _,area in ipairs(Net.list_areas()) do
        local objects,trains,staff,bytrain = {},{},{},{}
        areas[area] = {}
        for _,id in ipairs(Net.list_objects(area)) do
            local o = Net.get_object_by_id(area,tostring(id))
            if o then
                o.custom_properties=o.custom_properties or {}
                o.id=o.id or id
                objects[tostring(id)] = o
                if o.type=="Passenger Train" or o.type=="Cargo Train" or o.type=="Train Config" then
                    trains[tostring(id)] = o
                elseif o.type=="Conductor" then staff[#staff+1]=o end
            end
        end
        for _,o in ipairs(staff) do
            local key = text(o.custom_properties.Train)
            local target = trains[key]
            if target then key=text(optional(target.custom_properties["Train ID"]) or target.name) end
            bytrain[key] = bytrain[key] or o
            stations[#stations+1]={area=area,key=key,obj=o}
        end
        for id,obj in pairs(trains) do
            local key = text(optional(obj.custom_properties["Train ID"]) or obj.name)
            local function report(msg) warn(area.." #"..id.." "..key.." - "..msg) end
            local ok,t = pcall(M.parse,area,obj,objects,bytrain[key],report)
            if not ok then report(t)
            elseif areas[area][key] then report("duplicate Train ID, skipped")
            else
                areas[area][key]=t
                if t.cargo then cargo[#cargo+1]=t end
            end
            Net.remove_object(area,id)
        end
    end
    return areas,stations,cargo
end
return M
