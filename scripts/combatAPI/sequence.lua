-- Version 1. Only JSON data and registered effect names enter the runtime.
local JSON=require("scripts/libs/json")
local S={}
local function integer(x,a,b) return type(x)=="number" and x%1==0 and x>=a and x<=b end
local function member(x,keys)
    for k in keys:gmatch("%S+") do if k==x then return true end end
end
local function validate(q,effects)
    assert(type(q)=="table" and q.v==1)
    assert(member(q.kind,"cast spawn command move heal"))
    assert(member(q.move,"stay approach align ambush adjacent"))
    assert(member(q.target,"nearest farthest weakest most"))
    assert(member(q.condition,"always low crowd alone"))
    assert(integer(q.range,1,32) and integer(q.steps,0,3) and integer(q.cooldown,0,12))
    assert(integer(q.minimum,1,9) and integer(q.hp,1,100) and type(q.back)=="boolean")
    assert(member(q.slot,"A B C") and member(q.skin,"cloud sentry prog"))
    assert(member(q.control,"auto manual") and integer(q.turns,1,12))
    assert(member(q.place,"self target front") and member(q.drift,"stay follow hunt"))
    assert(integer(q.reach,1,32) and integer(q.heal,1,100))
    assert(type(q.phases)=="table" and #q.phases>=1 and #q.phases<=8)
    local total,time=0,0
    for _,s in ipairs(q.phases) do
        assert(member(s.origin,"actor target last") and member(s.travel,"burst path bend fall"))
        assert(effects[s.effect] or s.effect=="snowball")
        assert(integer(s.damage,0,9999) and integer(s.ms,100,3000) and integer(s.warning,0,3000))
        assert(type(s.repeatHit)=="boolean" and type(s.cells)=="table" and #s.cells>0 and #s.cells<=16)
        local n=s.travel=="bend" and 8 or #s.cells
        total=total+n
        time=time+s.warning+((s.travel=="path" or s.travel=="bend") and n*math.max(340,s.ms) or s.ms)
        for _,c in ipairs(s.cells) do assert(integer(c[1],-8,8) and integer(c[2],-8,8)) end
    end
    assert(total<=48 and time<=20000)
    return q
end
function S.decode(raw,effects)
    if type(raw)~="string" or #raw>12000 then return end
    local ok,q=pcall(function() return validate(JSON.decode(raw),effects) end)
    if ok then return q end
end
-- Local coordinates are right, forward. For a north-facing piece forward is -Y.
function S.project(o,dx,dy,c)
    return {x=o.x+dx*c[2]-dy*c[1],y=o.y+dy*c[2]+dx*c[1],z=o.z}
end
function S.expand(q,o,t,dx,dy,solid)
    local last=o
    local phases,union,seen={},{},{}
    for _,s in ipairs(q.phases) do
        local anchor=s.origin=="target" and t or s.origin=="last" and last or o
        local path=s.travel=="path" or s.travel=="bend"
        local points={}
        if s.travel=="bend" then
            local x,y=o.x,o.y
            for i=1,8 do
                if x==t.x and y==t.y then break end
                if dx~=0 and x~=t.x then x=x+(x<t.x and 1 or -1)
                elseif y~=t.y then y=y+(y<t.y and 1 or -1)
                else x=x+(x<t.x and 1 or -1) end
                points[#points+1]={x=x,y=y,z=o.z}
            end
        else
            for _,c in ipairs(s.cells) do points[#points+1]=S.project(anchor,dx,dy,c) end
        end
        local cells={}
        for _,p in ipairs(points) do
            if solid(p) then
                cells[#cells+1]=p;last=p
                local k=p.x..","..p.y
                if not seen[k] then union[#union+1]=p;seen[k]=true end
            elseif path then break end
        end
        if #cells==0 and path then break end
        if #cells>0 then phases[#phases+1]={spec=s,cells=cells,path=path} end
        if path and #cells<#points then break end
    end
    return phases,union
end
return S
