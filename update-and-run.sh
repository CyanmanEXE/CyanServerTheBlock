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
# Keep the same working directory, environment and arguments on every launch.
SERVER_ARGS=(-p 1928 "$@")
RESTART_DELAY="${ONB_RESTART_DELAY:-5}"
if [[ ! "$RESTART_DELAY" =~ ^[1-9][0-9]{0,3}$ ]]; then
    echo 'ONB_RESTART_DELAY must be a positive integer (seconds, 1-9999).' >&2
    exit 1
fi
GDB_SCRIPT=$(mktemp)
PID_FILE=$(mktemp)
trap 'rm -f -- "$GDB_SCRIPT" "$PID_FILE"' EXIT
export ONB_SERVER_PID_FILE="$PID_FILE"
export ONB_CRASH_DIR="$LOG_DIR"
export RUST_BACKTRACE="${RUST_BACKTRACE:-full}"

# Use separate process groups so a manual stop reaches both GDB and its server.
# The server is non-interactive; stdout/stderr still go to the console.
set -m
active_pid=''
stop_requested=0
request_stop() {
    stop_requested=1
    if [[ -n "$active_pid" ]]; then
        # GDB may put its inferior into a separate process group. Signal it
        # directly as well, using the PID recorded when the inferior starts.
        local inferior_pid=''
        if read -r inferior_pid < "$PID_FILE" && [[ "$inferior_pid" =~ ^[1-9][0-9]*$ ]]; then
            kill -TERM "$inferior_pid" 2>/dev/null || true
        fi
        kill -TERM -- "-$active_pid" 2>/dev/null || kill -TERM "$active_pid" 2>/dev/null || true
    fi
}
trap request_stop INT TERM HUP

cat > "$GDB_SCRIPT" <<'GDB'
set pagination off
set confirm off
set disable-randomization off
handle SIGPIPE nostop noprint pass
handle SIGTERM nostop noprint pass
handle SIGINT nostop noprint pass
python
import gdb, os, datetime, tempfile, signal
# Private supervisor exit codes: 0 = clean/manual stop, 10 = restart,
# 20 = debugger failure. Never pass the inferior exit code through directly.
fatal = {'SIGSEGV', 'SIGABRT', 'SIGBUS', 'SIGILL', 'SIGFPE', 'SIGSYS', 'SIGTRAP'}
last_signal = None
exit_code = None
saw_exit = False
reported = False
last_pid = None

def stopped(event):
    global last_signal
    last_signal = getattr(event, 'stop_signal', None)

def remember_pid(event):
    global last_pid
    pid = gdb.selected_inferior().pid
    if pid:
        last_pid = pid
        try:
            with open(os.environ['ONB_SERVER_PID_FILE'], 'w') as out:
                out.write(str(pid)+'\n')
        except OSError as exc:
            gdb.write('Could not record server PID: '+str(exc)+'\n', gdb.STDERR)

def exited(event):
    global exit_code, saw_exit
    saw_exit = True
    exit_code = getattr(event, 'exit_code', None)
    try:
        with open(os.environ['ONB_SERVER_PID_FILE'], 'w'):
            pass
    except OSError:
        pass

def write_report(reason, pid, live=False):
    try:
        stamp = datetime.datetime.now().strftime('%Y-%m-%d_%H-%M-%S')
        fd, path = tempfile.mkstemp(prefix='net_battle_server_'+stamp+'_'+str(pid or 'unknown')+'_', suffix='.log', dir=os.environ['ONB_CRASH_DIR'])
        with os.fdopen(fd, 'w') as out:
            out.write('{}\nPID: {}\nTime: {}\n'.format(reason, pid, datetime.datetime.now().astimezone().isoformat()))
            if live:
                for command in ('info program', 'info threads', 'thread apply all bt full', 'info registers', 'info sharedlibrary', 'info proc mappings'):
                    out.write('\n=== '+command+' ===\n')
                    try:
                        out.write(gdb.execute(command, to_string=True))
                    except Exception as exc:
                        out.write(str(exc)+'\n')
            else:
                out.write('Process already exited; live stack trace unavailable. Check server console output for details.\n')
        gdb.write('\nCrash report: '+path+'\n')
        return True
    except Exception as exc:
        gdb.write('Could not write crash report: '+str(exc)+'\n', gdb.STDERR)
        return False

gdb.events.stop.connect(stopped)
gdb.events.exited.connect(exited)
gdb.events.new_thread.connect(remember_pid)
status = 20
try:
    for sig in fatal:
        gdb.execute('handle ' + sig + ' stop print pass')
    gdb.execute('run')
    while gdb.selected_inferior().pid:
        last_pid = gdb.selected_inferior().pid
        if last_signal in fatal:
            sig = last_signal
            reported = write_report('Crash signal: '+sig, last_pid, live=True) or reported
            # Deliver the original signal rather than swallowing it.
            last_signal = None
            gdb.execute('signal '+sig)
        else:
            last_signal = None
            gdb.execute('continue')
    if not saw_exit:
        gdb.write('Debugger did not observe a server exit; refusing to restart blindly.\n', gdb.STDERR)
    elif exit_code is not None:
        if exit_code == 0:
            status = 0
        else:
            if not reported:
                write_report('Server exited with code '+str(exit_code), last_pid)
            status = 10
    else:
        try:
            exit_signal = int(gdb.parse_and_eval('$_exitsignal'))
        except (gdb.error, ValueError, TypeError):
            exit_signal = None
        if exit_signal in (signal.SIGINT, signal.SIGTERM, signal.SIGHUP):
            status = 0
        else:
            if not reported:
                write_report('Server terminated by signal '+str(exit_signal or 'unknown'), last_pid)
            status = 10
except Exception as exc:
    gdb.write('Debugger error: '+str(exc)+'\n', gdb.STDERR)
    status = 20
gdb.execute('quit '+str(status))
end
GDB

echo "Crash reports: $LOG_DIR"
echo "Automatic crash recovery enabled (restart delay: ${RESTART_DELAY}s)."
echo 'Press Ctrl+C to stop the supervisor and server.'
launch=0
while (( ! stop_requested )); do
    launch=$((launch + 1))
    printf '[%s] Starting server under GDB (launch #%s): %s\n' "$(date '+%F %T')" "$launch" "$SERVER"
    : > "$PID_FILE"
    gdb -nx -q -batch -x "$GDB_SCRIPT" --args "$SERVER" "${SERVER_ARGS[@]}" </dev/null &
    active_pid=$!
    # Handle a stop arriving in the small window before active_pid was assigned.
    if (( stop_requested )); then request_stop; fi
    if wait "$active_pid"; then result=0; else result=$?; fi
    if (( stop_requested )); then
        # wait may have been interrupted by the signal trap; reap the child.
        wait "$active_pid" 2>/dev/null || true
        active_pid=''
        break
    fi
    active_pid=''
    : > "$PID_FILE"
    case "$result" in
        0)
            echo 'Server stopped normally or received a shutdown signal. No restart.'
            exit 0
            ;;
        10)
            printf '[%s] Server crashed or exited unsuccessfully. Restarting in %ss...\n' "$(date '+%F %T')" "$RESTART_DELAY"
            ;;
        *)
            echo "Debugger failed or was terminated (status $result). Automatic restart stopped to avoid duplicate servers." >&2
            exit 1
            ;;
    esac
    if (( stop_requested )); then break; fi
    sleep "$RESTART_DELAY" &
    active_pid=$!
    if (( stop_requested )); then request_stop; fi
    wait "$active_pid" 2>/dev/null || true
    active_pid=''
done
echo 'Shutdown requested. Automatic restart disabled.'
exit 0
