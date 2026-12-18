-- Temporary activity diagnostics using the shared server logger.
-- No player secrets, independent file I/O, or event handlers.
local M={ENABLED=true}
local marker={}
local environment=tostring(_G)
local token=tostring(marker)
local sequence=0
local root
local channels={}
local warned=false
function M.log(channel,event,...)
    if not M.ENABLED then return end
    local ok=pcall(function(...)
        if not root then
            root=require('scripts/logger/logger').register('_ACTIVITY',{
                console=false,minLevel='debug',details='compact',logIfChanged=false
            })
        end
        if not channels[channel] then
            channels[channel]=root:register_subsystem(channel)
        end
        sequence=sequence+1
        local data={environment=environment,trace=token,sequence=sequence}
        for i=1,select('#',...) do
            data['arg'..i]=tostring(select(i,...)):gsub('[\r\n]',' ')
        end
        channels[channel]:debug_data(event,data)
        channels[channel]:forceFlush()
    end,...)
    if not ok and not warned then
        warned=true
        pcall(print,'[activity-trace] Shared logger unavailable; gameplay continues.')
    end
end
return M
