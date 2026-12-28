local Board=require("scripts/net-game-tourney/board-menu")
local Settings=require("scripts/net-game-tourney/host-settings")
local NPC=require("scripts/net-game-tourney/tournament-npcs")
local V=require("scripts/net-game-tourney/npc-versions")
local Picker={}

function Picker.open(pid,parent,editable,current,apply)
    local edit={}
    local function update(id,rank,on)
        apply(V.edit(NPC.NPC_LIST,current().npc_versions,id,rank,on))
    end
    local function finish(st)
        if not edit.id then return false end
        for i,row in ipairs(st.rows) do
            if row.navi==edit.id then st.cursor=i;break end
        end
        edit={}
        return true
    end
    return Board.select(pid,function()
        local config,count=current()
        return Settings.npc_rows(config,count,edit)
    end,editable,function(row,st)
        if not editable() then return false end
        if row.id=="rank_done" then return finish(st)
        elseif row.navi then
            if edit.id then update(row.navi,row.rank,row.on)
            else edit={id=row.navi,index=1} end
        elseif row.id=="npc_all" then update(nil,nil,true)
        elseif row.id=="npc_none" then update(nil,nil,false)
        elseif row.id=="npc_default" then apply(nil)
        elseif row.id=="ranks" then
            Board.select(pid,function()
                return Settings.version_rows(current())
            end,editable,function(choice)
                if choice.on==nil or not editable() then return false end
                update(nil,choice.rank,choice.on)
                return true
            end,{parent=st})
        else return false end
        return true
    end,{parent=parent,on_cancel=finish,on_horizontal=function(row,delta)
        if edit.id and edit.id==row.navi then
            edit.index=(edit.index-1+delta)%#V.available(edit.id)+1
        end
    end})
end
return Picker
