#!/usr/bin/env bash
set -euo pipefail
umask 077
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
SERVER="$ROOT/net_battle_server"
LOG_DIR="$ROOT/scripts/_DEBUGGING/_CRASH"
cd "$ROOT"
if [[ ! -f "$SERVER" ]]; then
    echo "Server not found: $SERVER" >&2; exit 1
fi
if [[ ! -x "$SERVER" ]]; then chmod +x "$SERVER"; fi
mkdir -p "$LOG_DIR"
if ! command -v gdb >/dev/null 2>&1; then
    echo 'Installing GDB...'
    elevate=()
    if (( EUID != 0 )); then
        command -v sudo >/dev/null || { echo 'Install gdb as root first.' >&2; exit 1; }
        elevate=(sudo)
    fi
    if command -v apt-get >/dev/null; then
        "${elevate[@]}" apt-get update
        "${elevate[@]}" apt-get install -y gdb
    elif command -v dnf >/dev/null; then
        "${elevate[@]}" dnf install -y gdb
    elif command -v yum >/dev/null; then
        "${elevate[@]}" yum install -y gdb
    elif command -v pacman >/dev/null; then
        "${elevate[@]}" pacman -S --needed --noconfirm gdb
    elif command -v zypper >/dev/null; then
        "${elevate[@]}" zypper --non-interactive install gdb
    elif command -v apk >/dev/null; then
        "${elevate[@]}" apk add gdb
    else
        echo 'Unsupported package manager; install gdb manually.' >&2; exit 1
    fi
fi
# GDB Python lets us distinguish a crash from normal exit and log only crashes.
if ! gdb -nx -q -batch -ex 'python import gdb' >/dev/null 2>&1; then
    echo 'A GDB build with Python support is required.' >&2; exit 1
fi
GDB_SCRIPT=$(mktemp)
trap 'rm -f -- "$GDB_SCRIPT"' EXIT
export ONB_CRASH_DIR="$LOG_DIR"
export RUST_BACKTRACE="${RUST_BACKTRACE:-full}"
cat > "$GDB_SCRIPT" <<'GDB'
set pagination off
set confirm off
set disable-randomization off
handle SIGPIPE nostop noprint pass
handle SIGTERM nostop noprint pass
handle SIGINT nostop noprint pass
python
import gdb, os, datetime, tempfile
fatal = {'SIGSEGV', 'SIGABRT', 'SIGBUS', 'SIGILL', 'SIGFPE', 'SIGSYS', 'SIGTRAP'}
last_signal = None
exit_code = None

def stopped(event):
    global last_signal
    last_signal = getattr(event, 'stop_signal', None)

def exited(event):
    global exit_code
    exit_code = getattr(event, 'exit_code', None)

gdb.events.stop.connect(stopped)
gdb.events.exited.connect(exited)
for sig in fatal:
    gdb.execute('handle ' + sig + ' stop print pass')
try:
    gdb.execute('run')
    while gdb.selected_inferior().pid:
        if last_signal in fatal:
            sig = last_signal
            pid = gdb.selected_inferior().pid
            stamp = datetime.datetime.now().strftime('%Y-%m-%d_%H-%M-%S')
            fd, path = tempfile.mkstemp(prefix='net_battle_server_'+stamp+'_'+str(pid)+'_', suffix='.log', dir=os.environ['ONB_CRASH_DIR'])
            with os.fdopen(fd, 'w') as out:
                out.write('Crash signal: {}\nPID: {}\nTime: {}\n'.format(sig, pid, datetime.datetime.now().astimezone().isoformat()))
                for command in ('info program', 'info threads', 'thread apply all bt full', 'info registers', 'info sharedlibrary', 'info proc mappings'):
                    out.write('\n=== '+command+' ===\n')
                    try:
                        out.write(gdb.execute(command, to_string=True))
                    except Exception as exc:
                        out.write(str(exc)+'\n')
            gdb.write('\nCrash report: '+path+'\n')
            # Deliver the original signal rather than swallowing it.
            last_signal = None
            gdb.execute('signal '+sig)
        else:
            last_signal = None
            gdb.execute('continue')
except gdb.error as exc:
    gdb.write('Debugger error: '+str(exc)+'\n', gdb.STDERR)
    gdb.execute('quit 1')
if exit_code is not None:
    gdb.execute('quit '+str(exit_code))
else:
    gdb.execute('quit 1')
end
GDB
echo "Starting server under GDB: $SERVER"
echo "Crash reports: $LOG_DIR"
gdb -nx -q -batch -x "$GDB_SCRIPT" --args "$SERVER" -p 1928 "$@"
