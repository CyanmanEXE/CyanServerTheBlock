@echo off
setlocal EnableExtensions DisableDelayedExpansion
cd /d "%~dp0" || exit /b 1
set "SERVER=%~dp0net_battle_server.exe"
set "LOGDIR=%~dp0scripts\_DEBUGGING\_CRASH"
set "TOOLS=%LOCALAPPDATA%\ONB-CrashMonitor\ProcDump"
if not exist "%SERVER%" (
    echo Server not found: "%SERVER%"
    exit /b 1
)
if not exist "%LOGDIR%" mkdir "%LOGDIR%"
if not exist "%LOGDIR%" exit /b 1
if not defined RUST_BACKTRACE set "RUST_BACKTRACE=full"
set "PDNAME=procdump.exe"
if /i "%PROCESSOR_ARCHITECTURE%"=="AMD64" set "PDNAME=procdump64.exe"
if /i "%PROCESSOR_ARCHITEW6432%"=="AMD64" set "PDNAME=procdump64.exe"
if /i "%PROCESSOR_ARCHITECTURE%"=="ARM64" set "PDNAME=procdump64a.exe"
if /i "%PROCESSOR_ARCHITEW6432%"=="ARM64" set "PDNAME=procdump64a.exe"
set "PD="
for /f "delims=" %%P in ('where %PDNAME% 2^>nul') do if not defined PD set "PD=%%P"
if not defined PD set "PD=%TOOLS%\%PDNAME%"
if not exist "%PD%" call :install
if errorlevel 1 exit /b 1
if not exist "%PD%" exit /b 1
rem Unique session directory prevents processing old crash dumps.
:session
set "SESSION=%LOGDIR%\net_battle_server_%RANDOM%_%RANDOM%_%RANDOM%"
if exist "%SESSION%" goto session
mkdir "%SESSION%" || exit /b 1
echo Starting server under ProcDump. Crash reports: "%SESSION%"
rem -e captures unhandled exceptions; -ma captures full process memory.
rem -accepteula accepts the Microsoft Sysinternals license on first run.
"%PD%" -accepteula -e -ma -x "%SESSION%" "%SERVER%" %*
set "RESULT=%ERRORLEVEL%"
if not exist "%SESSION%\*.dmp" (
    rd "%SESSION%" 2>nul
    echo No crash dump captured. ProcDump exit code: %RESULT%
    exit /b %RESULT%
)
call :findcdb
if not defined CDB (
    echo Crash dump saved. Install Debugging Tools for Windows from the Windows SDK for text stack traces.
    echo https://learn.microsoft.com/windows-hardware/drivers/debugger/
    exit /b %RESULT%
)
for %%D in ("%SESSION%\*.dmp") do (
    echo Analyzing "%%~nxD"...
    "%CDB%" -z "%%~fD" -y "%~dp0.;srv*%LOCALAPPDATA%\ONB-CrashMonitor\symbols*https://msdl.microsoft.com/download/symbols" -c ".reload; !analyze -v; .ecxr; kv; ~* kv; r; lm; q" > "%%~dpnD.stack.log" 2>&1
    if errorlevel 1 echo CDB analysis failed; raw dump retained.
)
echo Crash diagnostics saved in "%SESSION%"
exit /b %RESULT%

:install
echo Downloading Microsoft Sysinternals ProcDump...
where curl.exe >nul 2>&1 || (echo curl.exe is required. & exit /b 1)
where tar.exe >nul 2>&1 || (echo tar.exe is required. & exit /b 1)
if not exist "%TOOLS%" mkdir "%TOOLS%" || exit /b 1
set "ZIP=%TOOLS%\ProcDump_%RANDOM%_%RANDOM%.zip"
curl.exe --fail --location --retry 2 --output "%ZIP%" "https://download.sysinternals.com/files/Procdump.zip"
if errorlevel 1 (del "%ZIP%" 2>nul & exit /b 1)
tar.exe -xf "%ZIP%" -C "%TOOLS%"
set "EXTRACT=%ERRORLEVEL%"
del "%ZIP%" 2>nul
if not "%EXTRACT%"=="0" exit /b 1
if not exist "%PD%" exit /b 1
exit /b 0

:findcdb
set "CDB="
for /f "delims=" %%P in ('where cdb.exe 2^>nul') do if not defined CDB set "CDB=%%P"
if defined CDB exit /b 0
for %%A in (x64 arm64 x86) do if not defined CDB if exist "%ProgramFiles(x86)%\Windows Kits\10\Debuggers\%%A\cdb.exe" set "CDB=%ProgramFiles(x86)%\Windows Kits\10\Debuggers\%%A\cdb.exe"
exit /b 0
