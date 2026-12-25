-- Positive Y in a mask is forward. Selection handles facing and terrain.
local S={names={"Auto","line","arc","cone","cross","diamond","single","square","ring","x","surround"}}
local masks={}
function S.register(name,rows,x,y)
    assert(type(name)=="string" and #rows>0 and not masks[name])
    for _,n in ipairs(S.names) do assert(name~=n) end
    for _,r in ipairs(rows) do
        assert(#r%2==1,"shape rows require odd widths")
        for _,v in ipairs(r) do assert(v==1 or v==0) end
    end
    masks[name]={rows,x or 0,y or 0}
    S.names[#S.names+1]=name
end
function S.make(stage)
    local ox,oy=tonumber(stage.offset_x) or 0,tonumber(stage.offset_y) or 0
    if stage.shape then return stage.shape,ox,oy end
    local k=stage.shape_type or "line"
    local m=masks[k]
    if m then return m[1],m[2]+ox,m[3]+oy end
    local n=math.max(1,math.min(8,math.floor(tonumber(stage.range) or 1)))
    local r=math.max(1,math.min(3,math.floor(tonumber(stage.radius) or 1)))
    if k=="single" then return {{1}},ox,oy end
    if k=="arc" then return {{1,1,1}},ox,oy end
    local rows={}
    if k=="line" or k=="ray" or k=="cone" then
        for i=1,n do
            local row={}
            for j=1,(k=="cone" and i*2-1 or 1) do row[j]=1 end
            rows[i]=row
        end
    else
        for y=-r,r do
            local row={}
            for x=-r,r do
                local a,b=math.abs(x),math.abs(y)
                local hit=k=="square" or k=="cross" and (x==0 or y==0)
                    or k=="diamond" and a+b<=r or k=="ring" and math.max(a,b)==r
                    or k=="x" and a==b or k=="surround" and a+b>0
                row[#row+1]=hit and 1 or 0
            end
            rows[#rows+1]=row
        end
        if k=="surround" then oy=oy-r-1 end
    end
    return rows,ox,oy
end
return S
