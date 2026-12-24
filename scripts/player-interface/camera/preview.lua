-- Coordinate preview on an existing player-controlled camera lease. No
-- native follow or additional tick listener. The caller supplies positions.
local Preview={}
Preview.__index=Preview
function Preview.new(camera,scope,options)
    options=options or {}
    return setmetatable({camera=camera,scope=scope,slide=options.slide or .06,
        warp_distance=options.warp_distance or 2},Preview)
end
function Preview:update(p,snap)
    if self.closed or not self.camera:ownsView(self.scope) or not p then return false end
    self.last_position={x=p.x,y=p.y,z=p.z}
    if snap then self.snap_pending=true end
    local last=self.camera:getPendingPosition() or self.camera:getPosition()
    local dx,dy=p.x-last.x,p.y-last.y
    local distance=dx*dx+dy*dy
    if p.z~=last.z or distance>self.warp_distance^2 then
        self.snap_pending=true
    end
    -- Never stack slides or resubmit an outdated target. If a selection
    -- changes mid-slide, its newest position is snapped on the next
    -- available frame (the old segment lasts at most self.slide).
    if self.camera:hasPendingMove() then return true end
    if self.snap_pending then
        local ok,err=self.camera:moveTo(p.x,p.y,p.z,0)
        assert(ok,err or "target preview unavailable")
        self.snap_pending=nil
    elseif distance>0.000001 then
        local ok,err=self.camera:slideTo(p.x,p.y,p.z,self.slide)
        assert(ok,err or "target preview unavailable")
    end
    return true
end
function Preview:freeze(p)
    if self.closed then return end
    p=p or self.last_position or self.camera:getPendingPosition() or self.camera:getPosition()
    self.closed=true
    return {x=p.x,y=p.y,z=p.z}
end
return Preview
