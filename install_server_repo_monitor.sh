#!/bin/sh
# Install a systemd timer that safely updates a running server's Git checkout.
# Place in the cloned repository (or set REPO_DIR), then run with sudo.
set -eu
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export PATH
SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)

# ------------------------ CONFIGURATION ------------------------
# The existing server service created by install_server_service.sh.
SERVICE_NAME="net-battle-server"
# Any directory inside the cloned Git repository; root is detected automatically.
REPO_DIR="$SCRIPT_DIR"
# User who owns the checkout and has access to the remote repository.
GIT_USER="${SUDO_USER:-$(id -un)}"
# Wait this many seconds between completed update checks.
CHECK_INTERVAL=300
# Maximum seconds to wait for Git fetch (server stays running during fetch).
FETCH_TIMEOUT=120
# ---------------------------------------------------------------

die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

[ "$#" -eq 0 ] || die "Usage: sudo sh $0"
[ "$(id -u)" -eq 0 ] || die "Run with sudo: sudo sh $0"
[ -d /run/systemd/system ] || die "systemd must be running as the system service manager."
for cmd in systemctl git runuser timeout install mktemp; do
    command -v "$cmd" >/dev/null 2>&1 || die "Missing required command: $cmd"
done
case "$SERVICE_NAME" in
    ''|*[!a-zA-Z0-9_.-]*|.*|-*|*.service) die "Choose a valid SERVICE_NAME without .service." ;;
esac
case "$GIT_USER" in ''|*[!a-zA-Z0-9_.-]*|-*) die "Invalid GIT_USER." ;; esac
id "$GIT_USER" >/dev/null 2>&1 || die "Git user does not exist: $GIT_USER"
case "$REPO_DIR" in /*) ;; *) die "REPO_DIR must be an absolute path." ;; esac
case "$CHECK_INTERVAL" in ''|*[!0-9]*) die "CHECK_INTERVAL must be a positive whole number." ;; esac
case "$FETCH_TIMEOUT" in ''|*[!0-9]*) die "FETCH_TIMEOUT must be a positive whole number." ;; esac
[ "$CHECK_INTERVAL" -ge 1 ] && [ "$FETCH_TIMEOUT" -ge 1 ] || die "Intervals must be greater than zero."

SERVER_UNIT="$SERVICE_NAME.service"
MONITOR="$SERVICE_NAME-repo-monitor"
MONITOR_UNIT="$MONITOR.service"
TIMER="$MONITOR.timer"
HELPER="/usr/local/sbin/$MONITOR"
CONFIG="$HELPER.conf"
UNIT_PATH="/etc/systemd/system/$MONITOR_UNIT"
TIMER_PATH="/etc/systemd/system/$TIMER"
MARKER='# Managed by install_server_repo_monitor.sh'

[ "$(systemctl show -p LoadState --value "$SERVER_UNIT")" = loaded ] ||
    die "Install $SERVER_UNIT first using the server service installer."

# Run Git as the checkout owner, never with sudo merely to bypass ownership checks.
git_run() {
    runuser -u "$GIT_USER" -- env GIT_TERMINAL_PROMPT=0 GIT_ASKPASS=/bin/false \
        GIT_SSH_COMMAND='ssh -o BatchMode=yes' git -C "$REPO_DIR" "$@"
}

REPO_DIR=$(git_run rev-parse --show-toplevel) || die "REPO_DIR is not an accessible Git checkout."
BRANCH=$(git_run symbolic-ref --quiet --short HEAD) || die "The checkout must be on a named branch."
UPSTREAM=$(git_run rev-parse --symbolic-full-name '@{upstream}') || die "The branch has no upstream. Set one before installation."
REMOTE=$(git_run config --get "branch.$BRANCH.remote") || die "No remote configured for branch $BRANCH."
case "$REMOTE" in ''|.) die "The branch must track a remote repository." ;; esac
case "$UPSTREAM" in refs/remotes/*) ;; *) die "The upstream must be a remote-tracking branch." ;; esac
for value in "$REPO_DIR" "$BRANCH" "$UPSTREAM" "$REMOTE"; do
    case "$value" in *'
'*|*"$(printf '\r')"*) die "Configuration must not contain newlines." ;; esac
done

if [ "$GIT_USER" = root ]; then
    printf 'WARNING: Git will run as root. Prefer a dedicated checkout owner and only auto-deploy trusted repositories.\n' >&2
fi

# Do not overwrite an unrelated service or executable.
protect() {
    if [ -e "$1" ] || [ -L "$1" ]; then
        [ ! -L "$1" ] && grep -Fxq "$MARKER" "$1" ||
            die "Refusing to overwrite unrelated file: $1"
    fi
}
for path in "$HELPER" "$CONFIG" "$UNIT_PATH" "$TIMER_PATH"; do protect "$path"; done

TEMP_DIR=$(mktemp -d)
trap 'rm -rf -- "$TEMP_DIR"' EXIT
trap 'exit 1' HUP INT TERM

# The updater/config live outside Git's checkout, so Git changes cannot
# overwrite the root-owned service management logic.
cat > "$TEMP_DIR/$MONITOR" <<'MONITOR_SH'
#!/bin/sh
# Managed by install_server_repo_monitor.sh
set -eu
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export PATH
log() { printf '[repo-monitor] %s\n' "$*"; }
fail() { log "ERROR: $*"; exit 1; }
# Config is a data file, not sourced as shell code.
{
    IFS= read -r marker
    IFS= read -r SERVER_UNIT
    IFS= read -r REPO_DIR
    IFS= read -r GIT_USER
    IFS= read -r BRANCH
    IFS= read -r UPSTREAM
    IFS= read -r REMOTE
    IFS= read -r FETCH_TIMEOUT
} < "$0.conf"
[ "$marker" = '# Managed by install_server_repo_monitor.sh' ] || fail "Invalid configuration."

git_run() {
    timeout "$FETCH_TIMEOUT" runuser -u "$GIT_USER" -- env \
        GIT_TERMINAL_PROMPT=0 GIT_ASKPASS=/bin/false GIT_SSH_COMMAND='ssh -o BatchMode=yes' \
        git -C "$REPO_DIR" -c submodule.recurse=false "$@"
}
# Do not time-limit checkout operations halfway through a file update.
git_update() {
    runuser -u "$GIT_USER" -- env GIT_TERMINAL_PROMPT=0 GIT_ASKPASS=/bin/false \
        GIT_SSH_COMMAND='ssh -o BatchMode=yes' git -C "$REPO_DIR" -c submodule.recurse=false "$@"
}

check_branch() {
    current=$(git_run symbolic-ref --quiet --short HEAD) || return 1
    tracking=$(git_run rev-parse --symbolic-full-name '@{upstream}') || return 1
    remote=$(git_run config --get "branch.$current.remote") || return 1
    [ "$current" = "$BRANCH" ] && [ "$tracking" = "$UPSTREAM" ] && [ "$remote" = "$REMOTE" ]
}
clean_tracked() {
    changes=$(git_run status --porcelain --untracked-files=no) || return 2
    [ -z "$changes" ]
}

# Leave intentionally stopped servers alone.
systemctl is-active --quiet "$SERVER_UNIT" || exit 0
check_branch || fail "Branch/upstream changed. Reinstall the monitor to track the new branch."

# Network access happens while the existing server is still running.
git_run fetch --quiet --prune -- "$REMOTE" || fail "Fetch failed; server left running."
old=$(git_run rev-parse --verify 'HEAD^{commit}') || fail "Cannot read local commit."
new=$(git_run rev-parse --verify "${UPSTREAM}^{commit}") || fail "Cannot read fetched upstream commit."
[ "$old" != "$new" ] || exit 0

# Never reset, overwrite tracked edits, or merge divergent histories automatically.
if ! git_run merge-base --is-ancestor "$old" "$new"; then
    log "Not a fast-forward update; leaving local commits and server untouched."
    exit 0
fi
if ! clean_tracked; then
    log "Tracked files are modified or status failed; skipping update."
    exit 0
fi
systemctl is-active --quiet "$SERVER_UNIT" || exit 0

restart_pending=0
cleanup() {
    result=$?
    trap - EXIT
    if [ "$restart_pending" -eq 1 ]; then
        if systemctl start "$SERVER_UNIT"; then
            log "Server start requested after interrupted or unsuccessful update."
        else
            log "ERROR: Server could not be started. Check its systemd journal."
            result=1
        fi
    fi
    exit "$result"
}
trap cleanup EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

log "Update available: $old -> $new"
restart_pending=1
systemctl stop "$SERVER_UNIT" || fail "Failed to stop server."
# A server can write files during shutdown; inspect the tree once more.
check_branch || fail "Branch/upstream changed during shutdown."
actual=$(git_run rev-parse --verify 'HEAD^{commit}') || fail "Cannot verify local commit."
[ "$actual" = "$old" ] || fail "Local commit changed during shutdown."
clean_tracked || fail "Tracked files changed during shutdown."

# Equivalent to the integration step of git pull --ff-only, but uses the
# commit already fetched, so downtime doesn't include another remote fetch.
# --no-overwrite-ignore also protects conflicting ignored runtime files.
git_update merge --ff-only --no-edit --no-overwrite-ignore -- "$new" ||
    fail "Fast-forward failed; no forced reset will be attempted."
deployed=$(git_run rev-parse --verify 'HEAD^{commit}') || fail "Cannot verify deployed commit."
[ "$deployed" = "$new" ] || fail "Deployed commit did not match the fetched update."

log "Updated checkout to $deployed; starting server with existing service configuration."
systemctl start "$SERVER_UNIT" || fail "Failed to start updated server."
restart_pending=0
log "Update complete; start requested. The server service manages crash recovery."
MONITOR_SH

printf '%s\n' "$MARKER" "$SERVER_UNIT" "$REPO_DIR" "$GIT_USER" "$BRANCH" "$UPSTREAM" "$REMOTE" "$FETCH_TIMEOUT" > "$TEMP_DIR/$MONITOR.conf"

cat > "$TEMP_DIR/$MONITOR_UNIT" <<EOF
$MARKER
[Unit]
Description=Git update monitor for $SERVICE_NAME
Wants=network-online.target
After=network-online.target

[Service]
Type=oneshot
ExecStart=$HELPER
TimeoutStartSec=infinity
StandardOutput=journal
StandardError=journal
EOF

cat > "$TEMP_DIR/$TIMER" <<EOF
$MARKER
[Unit]
Description=Periodically check for Git updates to $SERVICE_NAME

[Timer]
OnBootSec=${CHECK_INTERVAL}s
OnUnitInactiveSec=${CHECK_INTERVAL}s
AccuracySec=1s
Unit=$MONITOR_UNIT

[Install]
WantedBy=timers.target
EOF

sh -n "$TEMP_DIR/$MONITOR"
if command -v systemd-analyze >/dev/null 2>&1; then
    # ExecStart points to its final path, which may not exist until installation.
    # Verify the generated unit using the temporary executable first.
    chmod 0700 "$TEMP_DIR/$MONITOR"
    mkdir "$TEMP_DIR/verify"
    sed "s|^ExecStart=.*|ExecStart=$TEMP_DIR/$MONITOR|" "$TEMP_DIR/$MONITOR_UNIT" > "$TEMP_DIR/verify/$MONITOR_UNIT"
    cp "$TEMP_DIR/$TIMER" "$TEMP_DIR/verify/$TIMER"
    systemd-analyze verify "$TEMP_DIR/verify/$MONITOR_UNIT" "$TEMP_DIR/verify/$TIMER" || die "Invalid systemd service/timer."
fi

# When updating an existing monitor, do not kill an in-progress deployment.
timer_was_active=0
if systemctl is-active --quiet "$TIMER"; then
    timer_was_active=1
    systemctl stop "$TIMER"
fi
state=$(systemctl show -p ActiveState --value "$MONITOR_UNIT" 2>/dev/null || :)
case "$state" in active|activating|deactivating|reloading)
    if [ "$timer_was_active" -eq 1 ]; then systemctl start "$TIMER"; fi
    die "An update check is in progress; wait and rerun the installer."
    ;;
esac

install -d -m 0755 /usr/local/sbin
install -o root -g root -m 0700 "$TEMP_DIR/$MONITOR" "$HELPER"
install -o root -g root -m 0600 "$TEMP_DIR/$MONITOR.conf" "$CONFIG"
install -o root -g root -m 0644 "$TEMP_DIR/$MONITOR_UNIT" "$UNIT_PATH"
install -o root -g root -m 0644 "$TEMP_DIR/$TIMER" "$TIMER_PATH"
systemctl daemon-reload
systemctl enable "$TIMER"
systemctl start "$TIMER"

printf '\nGit update monitor installed.\n'
printf 'Repository: %s\nBranch: %s\nUpstream: %s\nGit user: %s\nInterval: %s seconds\n' "$REPO_DIR" "$BRANCH" "$UPSTREAM" "$GIT_USER" "$CHECK_INTERVAL"
printf 'Check now:   sudo systemctl start %s\n' "$MONITOR_UNIT"
printf 'Timer:       sudo systemctl status %s\n' "$TIMER"
printf 'Logs:        sudo journalctl -u %s -f\n' "$MONITOR_UNIT"
printf 'Disable:     sudo systemctl disable --now %s\n' "$TIMER"
