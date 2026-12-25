local T={names={"Auto","Nearest","Farthest","Lowest HP","Lowest HP Percent","Highest HP","Least Movement"}}
function T.rank(mode,origin,target,hp,maximum)
    if mode=="Lowest HP" then return hp end
    if mode=="Highest HP" then return -hp end
    if mode=="Lowest HP Percent" then return hp/math.max(1,maximum or hp) end
    if mode=="Nearest" or mode=="Farthest" then
        local d=math.abs(origin.x-math.floor(target.x))+math.abs(origin.y-math.floor(target.y))
        return mode=="Nearest" and d or -d
    end
    return 0
end
return T
