local debugging_on = require('scripts/logger/boot').enabled
-- Temporary server-side trace; no movement or input changes.
local key = '__onb_camera_trace_v19'
local M = rawget(_G,key) or {enabled=false, installed=false, tick=0, players={}, wrappers={}}
_G[key]=M
-- Optional trace only: allocate a process-independent temporary name when available.
local function runtime_id()
    local ok, name = pcall(function() return os.tmpname() end)
    if ok and type(name)=="string" then
        pcall(os.remove,name)
        return name:gsub("[^%w_.%-]","_")
    end
    return "local-only-"..tostring(M):gsub("%s+","_")
end
local unpack_values=table.unpack or unpack
local function pack(...) return {n=select('#',...),...} end
local function safe(v) return tostring(v):gsub('[\r\n\t]',' ') end
local function emit(s)
    if not debugging_on or not M.enabled then return end
    M.runtime_id=M.runtime_id or runtime_id()
    local ok,err=pcall(function()
        local f,e=io.open('scripts/_DEBUGGING/_CAMERA_TRACE.log','a')
        if not f then error(e) end
        f:write(os.date('%Y-%m-%d %H:%M:%S'),' runtime=',M.runtime_id,' ',s,'\n'); f:close()
    end)
    if not ok and not M.warned then M.warned=true; print('[CAMTRACE] '..tostring(err)) end
end
local function player(pid)
    if not M.players[pid] then M.players[pid]={calls={},inputs=0,duplicates=0,tiles=0} end
    return M.players[pid]
end
local function area(pid)
    local ok,a=pcall(Net.get_player_area,pid); return ok and safe(a) or '?'
end
local function flush(pid,p)
    if p.inputs==0 and p.tiles==0 and next(p.calls)==nil then return end
    emit('summary player='..safe(pid)..' area='..area(pid)..' tick='..M.tick..' input_events='..p.inputs..' same_tick_input='..p.duplicates..' tile_events='..p.tiles)
    for source,c in pairs(p.calls) do
        emit('calls player='..safe(pid)..' '..source..' count='..c.n..' same_tick='..c.duplicates..' max_gap_ticks='..c.gap..' cpu_ms='..string.format('%.3f',c.cpu*1000)..' last_args='..c.args)
    end
    p.calls={}; p.inputs=0; p.duplicates=0; p.tiles=0
end
function M.mark_authority()
    if not M.authority then M.authority=true; emit("overworld_authority enabled") end
end
function M.install()
    if not debugging_on or not M.enabled then return false end
    if M.installed then return true end
    M.installed=true
    for _,name in ipairs({'move_player_camera','slide_player_camera','track_with_player_camera','unlock_player_camera','fade_player_camera','shake_player_camera','lock_player_input','unlock_player_input'}) do
        local original=Net[name]
        if type(original)=='function' then
            local wrapper=function(...)
                if not debugging_on or not M.enabled then return original(...) end
                local args=pack(...); local offset=args[1]==Net and 1 or 0; local pid=args[1+offset]
                local start=os.clock()
                local info={}
                if debug and debug.getinfo then
                    pcall(function()
                    for level=2,24 do
                        local frame=debug.getinfo(level,'Sl')
                        if not frame then break end
                        if frame.what~='C' and frame.currentline and frame.currentline>0 then info=frame; break end
                    end
                    end)
                end
                local result=pack(original(...))
                if pid~=nil then pcall(function()
                    local p=player(pid); local source=name..' source='..safe(info.source or info.short_src or 'unavailable')..':'..tostring(info.currentline or 0)
                    local c=p.calls[source] or {n=0,duplicates=0,gap=0,cpu=0}; p.calls[source]=c
                    if c.last then c.gap=math.max(c.gap,M.tick-c.last); if c.last==M.tick then c.duplicates=c.duplicates+1 end end
                    c.last=M.tick; c.n=c.n+1; c.cpu=c.cpu+os.clock()-start
                    local a={}; for i=2+offset,math.min(args.n,6+offset) do a[#a+1]=safe(args[i]) end; c.args=table.concat(a,',')
                end) end
                return unpack_values(result,1,result.n)
            end
            local ok=pcall(function() Net[name]=wrapper end)
            if ok and Net[name]==wrapper then M.wrappers[name]=wrapper; emit('installed '..name) else emit('unavailable wrapper '..name) end
        else emit('missing API '..name) end
    end
    Net:on('virtual_input',function(e) if M.enabled and e.player_id then local p=player(e.player_id); p.inputs=p.inputs+1; if p.last_input==M.tick then p.duplicates=p.duplicates+1 end; p.last_input=M.tick end end)
    Net:on('tile_interaction',function(e) if M.enabled and e.player_id then local p=player(e.player_id); p.tiles=p.tiles+1 end end)
    local elapsed=0
    Net:on('tick',function(e) M.tick=M.tick+1; if not debugging_on or not M.enabled then return end; elapsed=elapsed+(tonumber(e.delta_time) or 0); if elapsed>=2 then elapsed=0; for pid,p in pairs(M.players) do flush(pid,p) end; for name,w in pairs(M.wrappers) do if Net[name]~=w then emit('wrapper replaced '..name) end end end end)
    Net:on('player_disconnect',function(e) local p=M.players[e.player_id]; if p then flush(e.player_id,p); M.players[e.player_id]=nil end end)
    emit('v1.9 initialized'); if M.authority then emit('overworld_authority enabled') end; return true
end
return M
