-- Runs the existing comprehensive input-owner regression using synthetic
-- animation/font metrics when the server assets are not available.
-- Run from server root with Lua 5.2+ (no files or user data are changed by the fixture).
package.path='./?.lua;./?/init.lua;'..package.path
package.loaded['scripts/displayer/font-system']={
    getGlyphState=function(_,_,ch) return ch~=' ' and 'A' or nil end,
    getVirtualAdvance=function(_,_,ch,scale) return (ch==' ' and 3 or ch=='W' and 7 or 5)*(scale or 2)/2 end,
}
package.loaded['scripts/boom/main']={
    load=function(path)
        local out={states={}}
        local function add(state,w,h) out.states[state]={framelist={{w=w,h=h,originx=0,originy=0}}} end
        if path:find('scrollbar-track',1,true) then
            for _,state in ipairs({'TOP','EDGE_1','CENTER','EDGE_2','BOTTOM'}) do add(state,13,7) end
        else
            local size=path:find('mugshot-backdrop',1,true) and 4 or 7
            for _,state in ipairs({'CORNER_UL','EDGE_UC','CORNER_UR','EDGE_CL','CENTER','EDGE_RC','CORNER_LL','EDGE_LC','CORNER_LR'}) do add(state,size,size) end
        end
        return out
    end
}
dofile('scripts/net-games/menuAPI/tests/test_input_owner.lua')
