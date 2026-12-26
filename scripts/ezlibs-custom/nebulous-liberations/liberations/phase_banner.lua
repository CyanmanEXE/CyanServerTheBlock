-- A single shared delay for the whole mission, including the human boss.
local Control=require("scripts/player-interface/main")
local Banner={liberation="Liberator Phase",darkloid="Darkloid Phase",seconds=1.25}
local SCALE=3
local serial=0
local SOUND=require("scripts/ezlibs-custom/nebulous-liberations/liberations/constants").PhaseSound
local function shake(pid)
    local camera=Control.get_camera_controller(pid)
    if camera then camera:shakePlayerCamera(1,0.12)
    else Net.shake_player_camera(pid,1,0.12) end
end

local function draw(entry,text)
    local font=require("scripts/displayer/font-system")
    entry.font=font
    local width,glyphs=0,{}
    for i=1,#text do
        local ch=text:sub(i,i)
        if ch~=" " then
            glyphs[#glyphs+1]={x=width,ch=ch}
        end
        width=width+font:getVirtualAdvance("BATTLE",ch,SCALE)
    end
    local _,height=font:getGlyphDimensions("BATTLE","A")
    local x,y=120-width/2,80-height*SCALE/4
    for i,g in ipairs(glyphs) do
        local id=entry.owner.."_"..i
        entry.ids[i]=id
        assert(font:drawGlyph(entry.pid,"BATTLE",g.ch,x+g.x,y,
            {instance_id=id,scale=SCALE,z=250})==id,"phase glyph unavailable")
    end
end

function Banner.detach(m,pid)
    local entries=m.phase_banner
    local entry=entries and entries[pid]
    if not entry then return end
    entries[pid]=nil
    for _,id in ipairs(entry.ids) do
        pcall(entry.font.eraseGlyph,entry.font,pid,id)
    end
    if entry.captured then pcall(Control.release_capture,pid,entry.owner) end
end

function Banner.clear(m)
    for pid in pairs(m.phase_banner or {}) do Banner.detach(m,pid) end
    m.phase_banner=nil
end

function Banner.wait(m,text)
    if m.disposed or m.needs_disposal or m.versus_result or #m.players==0 then return false end
    serial=serial+1
    local entries={}
    m.phase_banner=entries
    for _,p in ipairs(m:get_players()) do
        local pid=p.id
        if not entries[pid] and not p.disconnected and Net.is_player(pid) and Net.get_player_area(pid)==m.area_id then
            local entry={pid=pid,ids={},owner="liberation:phase_"..serial}
            entries[pid]=entry
            local ok,err=pcall(function()
                entry.captured=Control.acquire_capture(pid,entry.owner)
                draw(entry,text)
            end)
            if ok then
                -- Independent one-shots. Neither cue changes camera ownership or
                -- prevents text cleanup if the other is unavailable.
                pcall(Net.play_sound_for_player,pid,SOUND)
                pcall(shake,pid)
            else
                print("[Liberation] Phase text unavailable",pid,tostring(err))
                Banner.detach(m,pid)
            end
        end
    end
    if next(entries) then Async.await(Async.sleep(Banner.seconds)) end
    if m.phase_banner~=entries then return false end
    Banner.clear(m)
    return not (m.disposed or m.needs_disposal or m.versus_result) and #m.players>0
end
return Banner
