-- Numeric labels on 64x32 isometric maps. The game supplies glyph assets,
-- anchor positions, authorized viewers and the meaning of each number.
local Games=require("scripts/net-games/main")
local Scope=require("scripts/net-games/visual_scope")
local Numbers={}
Numbers.__index=Numbers

local function finite(v)
    return type(v)=="number" and v==v and math.abs(v)<math.huge
end
local function snapshot(p)
    if type(p)~="table" then return end
    local x,y,z=tonumber(p.x),tonumber(p.y),tonumber(p.z)
    if finite(x) and finite(y) and finite(z) then return {x=x,y=y,z=z} end
end
local function digits(value,assets)
    value=tonumber(value)
    if not finite(value) or value<0 then return end
    local text=tostring(math.floor(value))
    local out={}
    for i=1,#text do
        local asset=assets[text:sub(i,i)]
        if not asset then return end
        out[i]=asset
    end
    return out
end

function Numbers.new(area,opts)
    opts=opts or {}
    local width=opts.cell_width or 8
    assert(finite(width) and width>0 and width%1==0,"invalid digit width")
    return setmetatable({area=area,width=width,offset=opts.offset or 6,lift=opts.lift or 3,
        viewers=opts.viewers or {},suppressed={},private={},temporary={}},Numbers)
end

-- Snap the entire row once. Every cell shares a baseline, including odd
-- lengths and fractional actor positions. Lift is compensated in projection.
function Numbers:position(p,index,count,offset,lift)
    lift=lift or self.lift
    local center=math.floor((p.x-p.y)*16+.5)*2
    local left=center-count*self.width/2+(index-1)*self.width
    local top=math.floor((p.x+p.y)*16+.5)-(offset or self.offset)+lift*16
    return (top+left/2)/32,(top-left/2)/32,p.z+lift
end

local function erase(viewer,names)
    for _,name in ipairs(names) do
        local ok,result=pcall(Games.remove_map_element,name,viewer)
        -- Creation can fail after the bot exists but before map registration.
        if not ok or result==false then
            local id=tostring(viewer).."-map-"..name
            local checked,exists=pcall(Net.is_bot,id)
            if checked and exists then pcall(Net.remove_bot,id,false) end
        end
    end
end

function Numbers:clear_private(viewer,key)
    local labels=self.private[viewer]
    if not labels or not labels[key] then return end
    local names=labels[key]
    labels[key]=nil
    if not next(labels) then self.private[viewer]=nil end
    erase(viewer,names)
end

function Numbers:draw_private(viewer,key,value,p,assets)
    self:clear_private(viewer,key)
    if self.closed or self.suppressed[viewer] or not self.viewers[viewer] then return false end
    local origin=snapshot(p)
    local cells=digits(value,assets)
    if not origin or not cells then return false end
    local names={}
    for i,asset in ipairs(cells) do
        local name=key.."_"..i
        local x,y,z=self:position(origin,i,#cells)
        names[i]=name
        local ok,result=pcall(Games.add_map_element,name,viewer,asset.texture,asset.animation,
            asset.state,x,y,z,true)
        if not ok or result==false then
            erase(viewer,names)
            return false,result
        end
        -- Cover participants missing from the online-player cache.
        local id=tostring(viewer).."-map-"..name
        for other in pairs(self.viewers) do
            if other~=viewer then pcall(Net.exclude_actor_for_player,other,id) end
        end
    end
    self.private[viewer]=self.private[viewer] or {}
    self.private[viewer][key]=names
    return true
end

function Numbers:move(key,p)
    local origin=snapshot(p)
    if self.closed or not origin then return end
    for viewer,labels in pairs(self.private) do
        local names=labels[key]
        if names then
            for i,name in ipairs(names) do
                local x,y,z=self:position(origin,i,#names)
                pcall(Games.move_map_element,name,viewer,x,y,z)
            end
        end
    end
end

function Numbers:clear(key)
    local entry=self.temporary[key]
    if entry then entry.scope:dispose("removed") end
end

-- Area-visible, including the subject. Replace only the same label key.
function Numbers:flash(key,value,p,assets,seconds,offset,lift)
    local origin=snapshot(p)
    local cells=digits(value,assets)
    if self.closed or not origin or not cells or not finite(seconds) or seconds<=0 then return false end
    self:clear(key)
    local scope=Scope.new()
    local entry={scope=scope,bots={},hp=math.floor(tonumber(value)),position=origin}
    self.temporary[key]=entry
    scope:defer(function()
        if self.temporary[key]==entry then self.temporary[key]=nil end
        for _,id in ipairs(entry.bots) do pcall(Net.remove_bot,id,false) end
    end)
    local ok,err=pcall(function()
        for i,asset in ipairs(cells) do
            local x,y,z=self:position(origin,i,#cells,offset,lift)
            local id=assert(Net.create_bot({area_id=self.area,texture_path=asset.texture,
                animation_path=asset.animation,animation=asset.state,warp_in=false,
                solid=false,x=x,y=y,z=z}),"digit creation failed")
            entry.bots[i]=id
            for viewer in pairs(self.suppressed) do pcall(Net.exclude_actor_for_player,viewer,id) end
            assert(Net.animate_bot(id,asset.state,true)~=false,"digit animation failed")
        end
        Async.sleep(seconds).and_then(scope:guard(function() scope:dispose("expired") end))
    end)
    if not ok then scope:dispose("draw_failed");return false,err end
    return true
end

function Numbers:forget(viewer)
    local labels=self.private[viewer]
    self.private[viewer]=nil
    self.suppressed[viewer]=nil
    for _,names in pairs(labels or {}) do erase(viewer,names) end
end

-- Nested hides release independently. Rebuild from fresh game data only
-- after the final release and only for the exact registration that hid it.
function Numbers:suppress(viewer,redraw)
    if self.closed or not self.viewers[viewer] then return function() end end
    local token=self.suppressed[viewer]
    if not token then
        self:forget(viewer)
        token={count=0}
        self.suppressed[viewer]=token
        for _,entry in pairs(self.temporary) do
            for _,id in ipairs(entry.bots) do pcall(Net.exclude_actor_for_player,viewer,id) end
        end
    end
    token.count=token.count+1
    local released=false
    return function(restore)
        if released or self.closed or self.suppressed[viewer]~=token then return end
        released=true
        if restore==false then token.departed=true end
        token.count=token.count-1
        if token.count>0 or token.departed or not self.viewers[viewer] then return end
        if not Net.is_player(viewer) or Net.get_player_area(viewer)~=self.area then return end
        self.suppressed[viewer]=nil
        for _,entry in pairs(self.temporary) do
            for _,id in ipairs(entry.bots) do pcall(Net.include_actor_for_player,viewer,id) end
        end
        if redraw then redraw(viewer) end
    end
end

function Numbers:dispose()
    if self.closed then return end
    self.closed=true
    for key in pairs(self.temporary) do self:clear(key) end
    for viewer in pairs(self.private) do self:forget(viewer) end
    self.suppressed={}
end
return Numbers
