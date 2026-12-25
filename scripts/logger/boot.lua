local printer = require('scripts/diagnostics/printer')
local cfg = require('scripts/diagnostics/config')
local enabled = cfg.debugging_on ~= false
if cfg.fresh_logs_on_boot ~= true then return {enabled=enabled} end

-- Independent Lua states can initialize the logger in the same server process.
-- Claim this boot with an empty directory (no tracked files). The next process
-- removes the old marker with the old logs. Wait for the first state to finish
-- before allowing a second one to write. No log names are evaluated by a shell.
local function run(command)
    local success, reason, code = os.execute(command)
    if success ~= true and success ~= 0 then
        error(tostring(reason or 'cleanup failed') .. ' ' .. tostring(code or success), 0)
    end
end

local function linux_cleanup()
    local f = assert(io.open('/proc/self/stat','r'))
    local stat = f:read('*a')
    f:close()
    local pid, fields = stat:match('^(%d+) %(.+%) (.+)$')
    -- Field 22 is process start time in clock ticks since system boot.
    local start = fields and fields:match('^' .. ('%S+%s+'):rep(19) .. '(%d+)')
    assert(pid and start, 'cannot identify server process')
    local boot = assert(io.open('/proc/sys/kernel/random/boot_id','r'))
    local id = boot:read('*l')
    boot:close()
    assert(id and id:match('^[%x%-]+$'), 'cannot identify system boot')
    local marker = '.onb-' .. id .. '-' .. pid .. '-' .. start
    run('marker=' .. marker .. '\n' .. [=[
set -eu
[ ! -L scripts ] && [ ! -L scripts/_DEBUGGING ] || exit 2
mkdir -p scripts/_DEBUGGING
cd scripts/_DEBUGGING
if mkdir "$marker" 2>/dev/null; then
    find . -xdev -mindepth 1 ! -path "./$marker" -delete
    mkdir "$marker/ready"
else
    [ ! -L "$marker" ] || exit 3
    tries=0
    until [ -d "$marker/ready" ]; do
        [ "$tries" -lt 50 ] || exit 4
        tries=$((tries+1))
        sleep 0.1
    done
fi
]=])
end

-- os.execute uses cmd.exe on Windows. Resolve its parent server process.
-- Use literal paths and unlink junctions/symlinks without visiting targets.
local function windows_cleanup()
    local ps = [=[
$ErrorActionPreference='Stop'
function IsLink($item) { return (($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) }
function ClearEntry($item) {
    if ($item.PSIsContainer) {
        if (!(IsLink $item)) {
            Get-ChildItem -LiteralPath $item.FullName -Force | ForEach-Object { ClearEntry $_ }
        }
        [IO.Directory]::Delete($item.FullName)
    } else {
        [IO.File]::Delete($item.FullName)
    }
}
$me=Get-CimInstance Win32_Process -Filter ('ProcessId='+$PID)
$server=Get-Process -Id $me.ParentProcessId
if ($server.ProcessName -eq 'cmd') {
    $shell=Get-CimInstance Win32_Process -Filter ('ProcessId='+$server.Id)
    $server=Get-Process -Id $shell.ParentProcessId
}
$tag='.onb-'+$server.Id+'-'+$server.StartTime.ToUniversalTime().Ticks
if (IsLink (Get-Item -LiteralPath 'scripts' -Force)) { throw 'Linked scripts directory' }
$root=[IO.Path]::GetFullPath('scripts\_DEBUGGING')
[void][IO.Directory]::CreateDirectory($root)
if (IsLink (Get-Item -LiteralPath $root -Force)) { throw 'Linked log directory' }
$marker=Join-Path $root $tag
$ready=Join-Path $marker 'ready'
try {
    $claim=New-Item -Path $marker -ItemType Directory -ErrorAction Stop
} catch {
    if (!(Test-Path -LiteralPath $marker -PathType Container)) { throw }
    for ($i=0; $i -lt 50; $i++) {
        if (Test-Path -LiteralPath $ready -PathType Container) { exit 0 }
        Start-Sleep -Milliseconds 100
    }
    throw 'Logger startup incomplete'
}
$claim.Attributes=$claim.Attributes -bor [IO.FileAttributes]::Hidden
Get-ChildItem -LiteralPath $root -Force | Where-Object { $_.Name -ne $tag } | ForEach-Object { ClearEntry $_ }
[void][IO.Directory]::CreateDirectory($ready)
]=]
    -- cmd.exe needs a single command line. The script contains no user-provided strings.
    ps = ps:gsub('\n%s*', '; '):gsub('{; ', '{ '):gsub('; }', ' }')
    run('powershell.exe -NoProfile -NonInteractive -Command "' .. ps .. '"')
end

local windows = package.config:sub(1,1) == '\\'
local cleared, err = pcall(windows and windows_cleanup or linux_cleanup)
if not cleared then
    printer.logger_output('warn', '[logger] Fresh log cleanup incomplete for scripts/_DEBUGGING. ' .. tostring(err))
end
return {enabled=enabled}
