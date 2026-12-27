-- Best-effort per-connection hints. No polling for client acknowledgements,
-- The join screen is bounded. Battle-time checks remain mandatory.
local Packages=require("scripts/ezlibs-scripts/ezencounters/registry")
local Enums=require("scripts/libs/enums")
local root="/server/assets/ezlibs-assets/ezencounters/"
local M={}
local ok_log,logger=pcall(function() return require("scripts/logger/logger").register_subsystem("ENCOUNTERS","PRELOAD") end)
local function trace(...)
    print("[EZDBG][SERVER]",...)
    if ok_log then pcall(logger.info,logger,...) end
end

function M.new(areas,config)
    local jobs,allowed,ordered={},{},{}
    local timeout=math.max(1,tonumber(config.join_timeout) or 20)
    local settle=math.max(0,tonumber(config.settle) or 1)
    local function release(job,reason)
        local session=job.screen
        if session then
            local ok,err=pcall(session.close,session,reason)
            if not ok then trace("JOIN_RELEASE_ERROR",tostring(err)) end
        end
    end
    -- The installed opaque 4x4 white tile is multiplied by black. Physical pixels.
    local tile="/server/assets/net-games/displayer/empty_white.png"
    local function send(fn,...)
        if type(fn)~="function" then return false end
        local ok,result=pcall(fn,...)
        return ok and result~=false
    end
    local function remove_overlay(pid,job)
        if job.gone then job.layers=nil; return end
        for _,layer in ipairs(job.layers or {}) do
            if layer.drawn and send(Net.player_erase_sprite,pid,layer.draw) then layer.drawn=false end
            if layer.allocated and send(Net.player_dealloc_sprite,pid,layer.alloc) then layer.allocated=false end
            if layer.drawn or layer.allocated then
                job.cleanup=true
            end
        end
        if not job.cleanup then job.layers=nil end
    end
    local function show(pid,job,phase)
        if not Net.player_erase_sprite or not Net.player_dealloc_sprite then return false end
        if not job.provided then
            job.provided=send(Net.provide_asset_for_player,pid,tile)
            if not job.provided then return false end
        end
        local layer={alloc="ezjoin_tile_"..phase,draw="ezjoin_cover_"..phase}
        job.layers=job.layers or {}
        job.layers[#job.layers+1]=layer
        layer.allocated=send(Net.player_alloc_sprite,pid,layer.alloc,{texture_path=tile})
        if not layer.allocated then return false end
        -- Overscan by four pixels on each edge of the 480x320 viewport.
        layer.drawn=send(Net.player_draw_sprite,pid,layer.alloc,{
            id=layer.draw,x=-4,y=-4,z=255,sx=122,sy=82,ox=0,oy=0,ro=0,
            color_mode=0,r=0,g=0,b=0,a=255,opacity=255})
        return layer.drawn
    end
    local function blackout(pid,job)
        if not config.blackout or #job.queue==0 then return end
        -- A fresh allocation also covers clients which reset sprites at join.
        local drawn=show(pid,job,"join")
        if not drawn and not job.early then trace("JOIN_SPRITE_FAILED",pid);return end
        local control=require("scripts/player-interface/main")
        local session,why=control.begin(pid,{owner="ezencounters.join",profile="cinematic",
            focus=true,exclusive_screen=true,hud="hidden"})
        if not session then trace("JOIN_SCREEN_SKIPPED",pid,why);return end
        job.screen=session
        job.started=job.age
        session:on_close(function()
            if job.screen~=session then return end
            job.screen=nil
            remove_overlay(pid,job)
            trace("JOIN_SCREEN_END",pid,session.close_reason or "closed",
                string.format("%.2fs",job.age-job.started),"client_ready=unknown")
        end)
        trace("JOIN_SCREEN_BEGIN",pid,"sprite",drawn)
        -- Independent watchdog in case a plugin interrupts the normal tick chain.
        if Async and Async.sleep then
            Async.sleep(timeout).and_then(function()
                if jobs[pid]==job and job.screen==session then release(job,"watchdog") end
            end)
        end
    end
    local function add(path)
        if type(path)~="string" or path:sub(1,#root)~=root or allowed[path] then return end
        local name=path:sub(#root+1)
        if not name:match("^ezencounters[^/]*%.zip$") then return end
        local record=Packages.inspect(path)
        if not record or record.error or not record.verified then return end
        if not (record.parsers.standard or record.parsers.liberation or record.parsers.endless_runner) then return end
        allowed[path]=name
        ordered[#ordered+1]=path
    end
    if config.enabled then
        for _,name in ipairs(config.priority) do add(root..name) end
        local first=#ordered
        local rest={}
        for _,paths in pairs(areas) do
            for path in pairs(paths) do
                if not allowed[path] then rest[path]=true end
            end
        end
        local sorted={}
        for path in pairs(rest) do sorted[#sorted+1]=path end
        table.sort(sorted)
        for _,path in ipairs(sorted) do add(path) end
        if not config.include_other_maps then
            for i=#ordered,first+1,-1 do ordered[i]=nil end
        end
    end
    local dependencies,depSet={},{}
    local battles=require("scripts/ezlibs-scripts/ezbattle_results")
    local primary=root.."ezencounters.zip"
    local spacing=math.max(0.05,tonumber(config.spacing) or 2)
    if allowed[primary] and config.dependencies=="controlled" then
        local registry=require("scripts/ezlibs-scripts/ezencounters/scale_registry")
        if registry.preload_sources and registry.mob_id then
            -- The two installed Yura archives declare the same outer package.
            -- Match the uninstrumented variant seen in the successful client traces.
            local preferred="EXEPoN-014-Yura.zip"
            local sources,missing,extra=registry.preload_sources(preferred)
            local start=math.max(1,math.floor(tonumber(config.first_index) or 1))
            local limit=config.limit=="all" and math.huge or math.max(0,math.floor(tonumber(config.limit) or 0))
            local seen,index={},0
            local function include(name)
                if not name or seen[name] or not name:match("^[%w_.%-]+%.zip$") then return end
                seen[name]=true
                local id,conflict=registry.mob_id(name)
                if conflict and name==preferred and id=="com.OFC.mob.EXEPoN-014-Yura" then
                    trace("DEP_DUPLICATE_SELECTED",name,id)
                    conflict=false
                end
                if not id or conflict then
                    trace("DEP_SKIP",name,id or "unresolved",conflict and "duplicate" or "unknown")
                    return
                end
                index=index+1
                trace("DEP_INDEX",index,name,id)
                if index>=start and index<start+limit then
                    dependencies[#dependencies+1]=root..name
                    depSet[root..name]={id=id,index=index}
                end
            end
            for _,alias in ipairs(config.first or {}) do include(sources[alias]) end
            local aliases={}
            for alias in pairs(sources) do aliases[#aliases+1]=alias end
            table.sort(aliases)
            for _,alias in ipairs(aliases) do include(sources[alias]) end
            trace("DEP_PROVIDER_COUNT",index)
            if config.include_standalone then
                for _,name in ipairs(extra or {}) do include(name) end
            end
            trace("DEP_PLAN","eligible="..index,"start="..start,"selected="..#dependencies,
                "unresolved_or_duplicate="..table.concat(missing,","))
        end
    end
    local api={}
    local function prioritize(pid,job)
        local ok,area=pcall(Net.get_player_area,pid)
        local local_paths=ok and areas[area] or nil
        local queue,seen={},{}
        local function push(path)
            if (allowed[path] or depSet[path]) and not seen[path] and not job.sent[path] and not job.exhausted[path] then
                seen[path]=true
                queue[#queue+1]=path
            end
        end
        for _,name in ipairs(config.priority) do push(root..name) end
        for path in pairs(local_paths or {}) do push(path) end
        for _,path in ipairs(ordered) do
            if not config.area_only[allowed[path]] then push(path) end
        end
        if not job.stopped then for _,path in ipairs(dependencies) do push(path) end end
        job.queue=queue
    end
    local function request(pid,job,path,phase)
        -- A previous connection cannot establish package readiness for this one.
        if job.sent[path] then return true end
        local dep=depSet[path]
        if dep then trace("DEP_BEGIN",pid,dep.index,path,dep.id,"seconds="..string.format("%.2f",job.age)) end
        local started=os.clock()
        local hint={Enums.AssetType.DATA}
        if depSet[path] or config.preload_mode=="encounter" then hint[2]=Enums.PackageType.ENCOUNTER end
        local hint_name=hint[2] and "DATA,ENCOUNTER" or "DATA"
        local success,result=pcall(Net.provide_asset_for_player,pid,path,
            hint)
        if not depSet[path] then trace("PERF_ASSET_REQUEST",pid,path,phase,"cpu_ms="..math.floor((os.clock()-started)*1000),"accepted="..tostring(success and result~=false)) end
        if success and result~=false then
            job.sent[path]=true
            if dep then trace("DEP_ACCEPTED",pid,dep.index,path,"client_ready=unknown") end
            if not depSet[path] then trace("PRELOAD_REQUESTED",pid,path,phase,"hint="..hint_name.."; not client acknowledgment") end
            return true
        end
        trace("PRELOAD_FAILED",pid,path,phase,tostring(result))
        return false
    end
    local function create(pid)
        local job={sent={},attempts={},exhausted={},delay=0,joined=false,age=0,wall_start=os.time()}
        jobs[pid]=job
        return job
    end
    function api.request(pid)
        if not config.enabled or not Net.provide_asset_for_player or jobs[pid] then return end
        local job=create(pid)
        if config.blackout and config.early_sprite and allowed[primary] then
            job.early=show(pid,job,"request")
            if not job.early then job.provided=nil end
            trace("JOIN_SPRITE_REQUEST",pid,"accepted="..tostring(job.early))
        end
    end
    function api.join(pid)
        if not config.enabled or not Net.provide_asset_for_player then return end
        local job=jobs[pid] or create(pid)
        if job.joined then return end
        job.joined=true
        prioritize(pid,job)
        trace("PLAYER_JOIN",pid,"queued="..#job.queue,"wall_seconds_since_request="..(os.time()-job.wall_start))
        -- Let all join handlers submit UI assets before starting the encounter queue.
        job.waiting=true
        local ok,err=pcall(blackout,pid,job)
        if not ok then release(job,"setup failure"); trace("JOIN_SCREEN_ERROR",pid,tostring(err)) end
        if not job.screen then remove_overlay(pid,job) end
        job.wait=0
        job.delay=0
    end
    function api.transfer(pid)
        local job=jobs[pid]
        if job then
            prioritize(pid,job)
            if not job.screen then job.delay=math.max(spacing,config.interval) end
        end
    end
    function api.leave(pid)
        local job=jobs[pid]
        if job then job.gone=true; release(job,"disconnect") end
        if job then trace("PERF_SESSION_END",pid,"wall_seconds="..(os.time()-job.wall_start)) end
        jobs[pid]=nil
    end
    function api.tick(dt)
        for pid,job in pairs(jobs) do
            job.age=job.age+dt
            if job.cleanup and (job.retries or 0)<3 then
                job.cleanup=nil
                job.retries=(job.retries or 0)+1
                remove_overlay(pid,job)
                if job.cleanup and job.retries==3 then trace("JOIN_SPRITE_CLEANUP_FAILED",pid) end
            end
            if job.screen and job.age-job.started>=timeout then release(job,"timeout") end
            if not job.joined then
                if job.age>=timeout and job.layers and not job.cleanup then remove_overlay(pid,job) end
                if job.age>60 then jobs[pid]=nil end
            else
                local ok,live=pcall(Net.is_player,pid)
                local checked,busy=pcall(Net.is_player_battling,pid)
                local ticket=battles.ticket and battles.ticket(pid)
                if ticket and ticket.package==primary and not job.stopped then
                    -- Launch already owns this package. Do not race it or warm it after exit.
                    job.stopped=true
                    job.sent[primary]=true
                    prioritize(pid,job)
                    trace("DEP_STOP",pid,"battle launch","accepted="..(job.accepted or 0))
                end
                if ok and not live then api.leave(pid)
                elseif ticket or (checked and busy) then release(job,"battle"); job.delay=math.max(job.delay,spacing)
                elseif ok and checked and not busy and #job.queue>0 then
                    if job.waiting then
                        job.wait=job.wait+dt
                        local ui=package and package.loaded and package.loaded["scripts/net-game-tourney/tournament-ui"]
                        local ready=type(ui)=="table" and ui.prewarm_finished and ui.prewarm_finished(pid)
                        if ready or job.wait>=(config.board_timeout or 4) then
                            job.waiting=false
                            if not ready then job.stopped=true; prioritize(pid,job); trace("DEP_STOP",pid,"board timeout") end
                            job.delay=0
                            trace("BOARD_GATE",pid,ready and "prewarm_finished" or "timeout")
                        end
                    end
                    if not job.waiting then job.delay=job.delay-dt end
                    if not job.waiting and job.delay<=0.000001 and #job.queue>0 then
                        local path=table.remove(job.queue,1)
                        local dep=depSet[path]
                        if request(pid,job,path,dep and "dependency" or "after_board") then
                            if dep then
                                job.accepted=(job.accepted or 0)+1
                                if job.accepted%10==0 then trace("DEP_PROGRESS",pid,job.accepted,#dependencies) end
                            end
                        elseif dep then
                            job.stopped=true
                            prioritize(pid,job)
                            trace("DEP_STOP",pid,"rejected",dep.index,path)
                        else
                            job.attempts[path]=(job.attempts[path] or 0)+1
                            if job.attempts[path]<3 then
                                table.insert(job.queue,1,path)
                            else
                                job.exhausted[path]=true
                                if path==primary then job.stopped=true; prioritize(pid,job) end
                                trace("PRELOAD_EXHAUSTED",pid,path)
                            end
                        end
                        job.delay=depSet[job.queue[1]] and spacing or config.interval
                        if dep and not job.stopped and #job.queue==0 then
                            trace("DEP_QUEUE_DONE",pid,"accepted="..(job.accepted or 0),"planned="..#dependencies,"client_ready=unknown")
                        end
                    end
                end
                if job.screen then
                    if job.stopped then release(job,"preload interrupted")
                    elseif #job.queue==0 then
                        job.end_at=job.end_at or job.age+settle
                        if job.age>=job.end_at then release(job,"queue drained") end
                    else job.end_at=nil end
                end
            end
        end
    end
    return api
end
return M
