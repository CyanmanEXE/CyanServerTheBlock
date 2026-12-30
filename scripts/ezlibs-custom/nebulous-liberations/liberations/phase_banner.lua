local Control=require("scripts/player-interface/main")
local C=require("scripts/ezlibs-custom/nebulous-liberations/liberations/constants")
local Banner={liberation="Player Phase",darkloid="Darkloid Phase",seconds=1.8}
local PHASE_FONT="BATTLE_NO_BG"
local serial=0

function Banner.detach(m,pid)
    local entries=m.phase_banner
    local e=entries and entries[pid]
    if not e then return end
    entries[pid]=nil
    for _,g in ipairs(e.glyphs) do
        pcall(e.font.eraseGlyph,e.font,pid,g.id)
    end
    pcall(Net.player_erase_sprite,pid,e.strip)
    pcall(Net.player_dealloc_sprite,pid,e.strip)
    if e.captured then pcall(Control.release_capture,pid,e.owner) end
end

function Banner.clear(m)
    for pid in pairs(m.phase_banner or {}) do Banner.detach(m,pid) end
    m.phase_banner=nil
end

-- Displayer works in 240x160 units. Native sprites use 480x320.
local function band(e,h)
    Net.player_draw_sprite(e.pid,e.strip,{id=e.strip,x=0,y=144-h,z=249,
        sx=120,sy=h/2,r=255,g=255,b=255,a=255,opacity=255})
end

local function title(e,text,offset)
    local font=require("scripts/displayer/font-system")
    e.font=font
    local width=0
    local scale=3
    for i=1,#text do
        local ch=text:sub(i,i)
        if ch~=" " then
            table.insert(e.glyphs,{id=e.owner.."_"..i,x=width,ch=ch})
        end
        width=width+font:getVirtualAdvance(PHASE_FONT,ch,scale)
    end
    local _,height=font:getGlyphDimensions(PHASE_FONT,"A")
    local y=72-height*scale/4
    for _,g in ipairs(e.glyphs) do
        g.x=g.x+120-width/2
        assert(font:drawGlyph(e.pid,PHASE_FONT,g.ch,g.x+offset,y,
            {instance_id=g.id,scale=scale,z=250})==g.id)
    end
    pcall(Net.play_sound_for_player,e.pid,C.PhaseSound)
end

local function slide(e,offset)
    for _,g in ipairs(e.glyphs) do
        e.font:updateGlyph(e.pid,g.id,{x=g.x+offset})
    end
end

local function live(m)
    return not (m.disposed or m.needs_disposal or m.versus_result) and #m.players>0
end

function Banner.wait(m,text,number)
    if not live(m) or m.phase_banner then return false end
    if text==Banner.liberation then
        text=string.format("%s %02d",text,number or m.phase or 1)
    end
    serial=serial+1
    local entries={}
    m.phase_banner=entries
    for _,p in ipairs(m:get_players()) do
        local pid=p.id
        if not p.disconnected and Net.is_player(pid) and Net.get_player_area(pid)==m.area_id then
            entries[pid]={pid=pid,glyphs={},owner="liberation:phase_"..serial,strip="phase_strip_"..serial}
        end
    end
    local function frame(seconds,draw,...)
        if m.phase_banner~=entries or not live(m) then return end
        for pid,e in pairs(entries) do
            if not Net.is_player(pid) or Net.get_player_area(pid)~=m.area_id then
                Banner.detach(m,pid)
            else
                local ok,err=pcall(draw,e,...)
                if not ok then
                    print("[Liberation] Phase display unavailable",pid,err)
                    Banner.detach(m,pid)
                end
            end
        end
        if next(entries) then Async.await(Async.sleep(seconds)) end
    end

    -- One timeline per room. No sprite updates during the centered hold.
    frame(.05,function(e)
        e.captured=Control.acquire_capture(e.pid,e.owner)
        Net.player_alloc_sprite(e.pid,e.strip,{texture_path=C.PhaseStrip})
        band(e,6)
    end)
    for _,h in ipairs({12,18,24,30,32}) do frame(.05,band,h) end
    frame(.05,title,text,190)
    frame(.05,slide,100)
    frame(.05,slide,35)
    frame(.95,slide,0)
    for _,dx in ipairs({-65,-155,-240}) do frame(.05,slide,dx) end
    for _,h in ipairs({26,20,14,8,2}) do frame(.05,band,h) end
    if m.phase_banner~=entries then return false end
    Banner.clear(m)
    return live(m)
end
return Banner
