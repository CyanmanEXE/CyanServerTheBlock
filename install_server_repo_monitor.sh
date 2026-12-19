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
CHECK_INTERVAL=180
# Require five minutes from in-game acknowledgment before stopping the server.
NOTICE_SECONDS=300
NOTICE_ACK_TIMEOUT=30
# stash: save ordinary tracked modifications; skip: never stash automatically.
LOCAL_CHANGES="stash"
# Git pathspecs, one per line, relative to the Git checkout root. Both local
# modifications and incoming commits touching these paths block automatic
# deployment. Prefix a pathspec with local: to protect local edits only
# (a clean, version-controlled configuration can still receive upstream changes).
# Add any other server-specific configuration here. Keep live data
# untracked/ignored (e.g. memory/, scripts/_DEBUGGING/, logs/, *.log, .env).
PROTECTED_PATHS=':(glob)**/memory/**
:(glob)**/_DEBUGGING/**
:(glob)**/logs/**
:(glob)**/*.log
:(glob)**/.env
local::(glob)**/ezlibs-config.lua
:(glob)**/.env.local'
# Do not automatically add dirty files to .gitignore or untrack data.
# Maximum seconds to wait for Git fetch (server stays running during fetch).
FETCH_TIMEOUT=120
# ---------------------------------------------------------------

die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

[ "$#" -eq 0 ] || die "Usage: sudo sh $0"
[ "$(id -u)" -eq 0 ] || die "Run with sudo: sudo sh $0"
[ -d /run/systemd/system ] || die "systemd must be running as the system service manager."
for cmd in systemctl git runuser timeout install mktemp xargs date; do
    command -v "$cmd" >/dev/null 2>&1 || die "Missing required command: $cmd"
done
case "$SERVICE_NAME" in
    ''|*[!a-zA-Z0-9_.-]*|.*|-*|*.service) die "Choose a valid SERVICE_NAME without .service." ;;
esac
case "$GIT_USER" in ''|*[!a-zA-Z0-9_.-]*|-*) die "Invalid GIT_USER." ;; esac
id "$GIT_USER" >/dev/null 2>&1 || die "Git user does not exist: $GIT_USER"
case "$REPO_DIR" in /*) ;; *) die "REPO_DIR must be an absolute path." ;; esac
case "$CHECK_INTERVAL" in ''|*[!0-9]*) die "CHECK_INTERVAL must be a positive whole number." ;; esac
case "$LOCAL_CHANGES" in stash|skip) ;; *) die "LOCAL_CHANGES must be stash or skip." ;; esac
case "$NOTICE_SECONDS" in ''|*[!0-9]*) die "NOTICE_SECONDS must be an integer." ;; esac
case "$NOTICE_ACK_TIMEOUT" in ''|*[!0-9]*) die "NOTICE_ACK_TIMEOUT must be an integer." ;; esac
[ "$NOTICE_SECONDS" -ge 300 ] && [ "$NOTICE_ACK_TIMEOUT" -ge 5 ] || die "Notice must be at least 300 seconds; ACK timeout at least 5."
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
# Discover the same service account that runs the actual Linux executable.
SERVER_USER=$(systemctl show -p User --value "$SERVER_UNIT")
SERVER_USER=${SERVER_USER:-root}
id "$SERVER_USER" >/dev/null 2>&1 || die "Cannot resolve server service user: $SERVER_USER"
# Lua defaults to /run/net-battle-server-repo-monitor/notice. A custom service
# name requires ONB_UPDATE_NOTICE_PATH=/run/<service>-repo-monitor/notice
# in that service's Environment (then daemon-reload and restart once).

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
    IFS= read -r LOCAL_CHANGES
    IFS= read -r NOTICE_SECONDS
    IFS= read -r NOTICE_ACK_TIMEOUT
    IFS= read -r SERVER_USER
    PROTECTED_PATHS=$(cat)
} < "$0.conf"
[ "$marker" = '# Managed by install_server_repo_monitor.sh' ] || fail "Invalid configuration."

git_run() {
    timeout "$FETCH_TIMEOUT" runuser -u "$GIT_USER" -- env \
        GIT_TERMINAL_PROMPT=0 GIT_ASKPASS=/bin/false GIT_SSH_COMMAND='ssh -o BatchMode=yes' \
        git -C "$REPO_DIR" -c submodule.recurse=false -c core.quotePath=true "$@"
}
# Do not time-limit checkout operations halfway through a file update.
git_update() {
    runuser -u "$GIT_USER" -- env GIT_TERMINAL_PROMPT=0 GIT_ASKPASS=/bin/false \
        GIT_SSH_COMMAND='ssh -o BatchMode=yes' git -C "$REPO_DIR" -c submodule.recurse=false -c core.quotePath=true "$@"
}

check_branch() {
    current=$(git_run symbolic-ref --quiet --short HEAD) || return 1
    tracking=$(git_run rev-parse --symbolic-full-name '@{upstream}') || return 1
    remote=$(git_run config --get "branch.$current.remote") || return 1
    [ "$current" = "$BRANCH" ] && [ "$tracking" = "$UPSTREAM" ] && [ "$remote" = "$REMOTE" ]
}
tracked_status() {
    git_run status --porcelain=v1 --untracked-files=no --ignore-submodules=none
}
clean_tracked() {
    changes=$(tracked_status) || return 2
    [ -z "$changes" ]
}
log_lines() {
    label=$1
    printf '%s\n' "$2" | while IFS= read -r line; do
        [ -z "$line" ] || log "$label $line"
    done
}
check_operation() {
    gitdir=$(git_run rev-parse --absolute-git-dir) || return 1
    for marker in MERGE_HEAD CHERRY_PICK_HEAD REVERT_HEAD REBASE_HEAD rebase-merge rebase-apply sequencer index.lock; do
        [ ! -e "$gitdir/$marker" ] || return 1
    done
    unmerged=$(git_run ls-files -u) || return 1
    [ -z "$unmerged" ]
}
check_protected() {
    while IFS= read -r path; do
        [ -n "$path" ] || continue
        case "$path" in \#*) continue ;; esac
        protect_remote=1
        case "$path" in local:*) protect_remote=0; path=${path#local:} ;; esac
        [ -n "$path" ] || return 1
        dirty=$(git_run status --porcelain=v1 --untracked-files=no --ignore-submodules=none -- "$path") || return 1
        incoming=
        if [ "$protect_remote" -eq 1 ]; then
            incoming=$(git_run diff --name-status --no-renames "$old" "$new" -- "$path") || return 1
        fi
        if [ -n "$dirty" ] || [ -n "$incoming" ]; then
            log "Protected runtime/config path would be changed; skipping deployment: $path"
            log_lines "Protected local:" "$dirty"
            log_lines "Protected incoming:" "$incoming"
            return 1
        fi
    done <<EOF
$PROTECTED_PATHS
EOF
}
# Git stash's tracked reset can overwrite an untracked file/dir that replaced
# a deleted tracked path. Refuse such structural conflicts before stashing.
check_stash_paths() {
    paths=$(mktemp "$RUNTIME/stash-paths.XXXXXX") || return 1
    if ! git_run diff --cached --name-only -z --diff-filter=D --no-renames HEAD -- > "$paths" ||
       ! git_run diff --name-only -z --diff-filter=D --no-renames -- >> "$paths"; then
        rm -f -- "$paths"; return 1
    fi
    if xargs -0 -r sh -c '
        cd -- "$1" || exit 1; shift
        for deleted do
            p=$deleted
            if [ -e "$p" ] || [ -L "$p" ]; then
                printf "[repo-monitor] Unsafe replacement at deleted tracked path: %s\n" "$p"
                exit 1
            fi
            while [ "${p%/*}" != "$p" ]; do
                p=${p%/*}
                if [ -L "$p" ] || { [ -e "$p" ] && [ ! -d "$p" ]; }; then
                    printf "[repo-monitor] Unsafe parent of deleted tracked path: %s\n" "$p"
                    exit 1
                fi
            done
        done
    ' sh "$REPO_DIR" < "$paths"; then
        rm -f -- "$paths"; return 0
    fi
    rm -f -- "$paths"; return 1
}
refresh_target() {
    check_branch || return 1
    check_operation || { log "Another Git operation is in progress."; return 1; }
    git_run fetch --quiet --prune -- "$REMOTE" || { log "Fetch failed."; return 1; }
    local_head=$(git_run rev-parse --verify 'HEAD^{commit}') || return 1
    [ "$local_head" = "$old" ] || { log "Local HEAD changed."; return 1; }
    new=$(git_run rev-parse --verify "${UPSTREAM}^{commit}") || return 1
    [ "$old" != "$new" ] || { log "No new commit to deploy."; return 1; }
    if ! git_run merge-base --is-ancestor "$old" "$new"; then
        log "Not a fast-forward update; leaving local commits and server untouched."; return 1
    fi
    check_protected || return 1
    changes=$(tracked_status) || return 1
    if [ "$LOCAL_CHANGES" = skip ] && [ -n "$changes" ]; then
        log "Tracked files modified; LOCAL_CHANGES=skip."; return 1
    fi
    return 0
}

# Managed, root-owned /run directory with a separate service-user ACK folder.
# The notice contains bounded plain text, not Lua or shell code.
RUNTIME="/run/${SERVER_UNIT%.service}-repo-monitor"
NOTICE="$RUNTIME/notice"
ACK_DIR="$RUNTIME/ack"
restart_pending=0
notice_active=0
stash_started=0
stash_id=
stash_logged=0
stash_before=
stash_label=
old=
new=
token=
deadline=0

write_notice() {
    state=$1
    temp=$(mktemp "$RUNTIME/notice.XXXXXX") || return 1
    if printf '%s\n' ONB_UPDATE_NOTICE_V1 "$token" "$state" "$deadline" > "$temp" &&
       chmod 0644 "$temp" && mv -f -- "$temp" "$NOTICE"; then return 0; fi
    rm -f -- "$temp"; return 1
}
ack_fresh() {
    ack=$(timeout 3 runuser -u "$SERVER_USER" -- head -c 256 "$ACK_DIR/ack" 2>/dev/null) || return 1
    # ACK token and UTC epoch timestamp. Never parse shell code.
    ack_token=${ack%% *}
    ack_time=${ack#* }
    [ "$ack_token" = "$token" ] || return 1
    case "$ack_time" in ''|*[!0-9]*) return 1 ;; esac
    [ "${#ack_time}" -le 12 ] || return 1
    now=$(date +%s)
    [ "$ack_time" -le "$now" ] && [ "$((now - ack_time))" -le 20 ]
}
discover_stash() {
    [ "$stash_started" -eq 1 ] || return 1
    id=$(git_run rev-parse --verify -q refs/stash) || return 1
    [ "$id" != "$stash_before" ] || return 1
    base=$(git_run rev-parse --verify "$id^1") || return 1
    subject=$(git_run log -1 --format=%s "$id") || return 1
    [ "$base" = "$old" ] || return 1
    case "$subject" in *"$stash_label") stash_id=$id ;; *) return 1 ;; esac
}
log_stash() {
    [ -n "$stash_id" ] || return 1
    [ "$stash_logged" -eq 0 ] || return 0
    log "Retained stash: $stash_id ($stash_label)"
    # Inspect both snapshots; a staged edit undone in the worktree still
    # exists in the stash index snapshot. Quote unusual paths safely.
    worktree=$(git_run diff --name-status --no-renames "$stash_id^1" "$stash_id" --) || { log "ERROR: Cannot inspect retained stash worktree."; return 1; }
    index=$(git_run diff --name-status --no-renames "$stash_id^1" "$stash_id^2" --) || { log "ERROR: Cannot inspect retained stash index."; return 1; }
    stash_logged=1
    log_lines "Stashed working-tree:" "$worktree"
    log_lines "Stashed index:" "$index"
    log "Restore manually with: git stash apply --index $stash_id"
}
cleanup() {
    result=$?
    trap - EXIT
    trap '' HUP INT TERM
    if [ "$stash_started" -eq 1 ] && [ -z "$stash_id" ]; then
        discover_stash || :
    fi
    if [ -n "$stash_id" ]; then log_stash || :; fi
    if [ "$restart_pending" -eq 1 ]; then
        # If deployment failed before changing HEAD and the checkout is still
        # clean, restore the old staged/unstaged state, retaining the backup.
        if [ -n "$stash_id" ] && check_branch && check_operation &&
           actual=$(git_run rev-parse --verify 'HEAD^{commit}') &&
           [ "$actual" = "$old" ] && clean_tracked; then
            log "Update did not advance HEAD. Attempting to restore local modifications."
            if git_update stash apply --index "$stash_id"; then
                log "Local modifications restored; stash retained."
            else
                log "ERROR: Stash restore failed; stash retained for manual recovery."
                result=1
            fi
        fi
        rm -f -- "$NOTICE" || :
        if systemctl start "$SERVER_UNIT"; then
            log "Server start requested after interrupted or unsuccessful update."
        else
            log "ERROR: Server could not be started. Check its systemd journal."
            result=1
        fi
    elif [ "$notice_active" -eq 1 ]; then
        # Keep cancellation observable for at least one Lua poll.
        deadline=$(date +%s)
        if write_notice cancelled; then sleep 6; fi
        rm -f -- "$NOTICE" || :
        log "Planned update cancelled; server left running."
    fi
    exit "$result"
}
trap cleanup EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

# Never stop an intentionally stopped server, even when a new commit exists.
systemctl is-active --quiet "$SERVER_UNIT" || exit 0
old=$(git_run rev-parse --verify 'HEAD^{commit}') || fail "Cannot read local commit."
refresh_target || exit 0
[ -d "$RUNTIME" ] && [ ! -L "$RUNTIME" ] || fail "Missing systemd RuntimeDirectory."
if [ -n "$changes" ]; then
    check_stash_paths || fail "Unsafe tracked/untracked path collision; leaving server running."
fi
# New notice per attempt; ACKs from earlier attempts are never accepted.
token="$(date +%s)-$$-$new"
install -d -o "$SERVER_USER" -m 0700 "$ACK_DIR" || fail "Cannot create service ACK directory."
deadline=$(($(date +%s) + NOTICE_SECONDS))
write_notice pending || fail "Cannot publish in-game update announcement."
notice_active=1
log "Update available: $old -> $new; waiting for ezannounce acknowledgment."
ack_end=$(($(date +%s) + NOTICE_ACK_TIMEOUT))
until ack_fresh; do
    systemctl is-active --quiet "$SERVER_UNIT" || exit 0
    [ "$(date +%s)" -lt "$ack_end" ] || fail "No ezannounce acknowledgment; update cancelled (install the Lua bridge and restart once)."
    sleep 1
done
# Give the full notice period after the live server has sent the announcement.
deadline=$(($(date +%s) + NOTICE_SECONDS))
write_notice pending || fail "Cannot update announcement deadline."
log "ezannounce acknowledged; waiting $NOTICE_SECONDS seconds before deployment."
# Use wall clock for the announced deadline and elapsed sleep for the minimum
# delay, even if NTP advances the system clock.
sleep "$NOTICE_SECONDS"
systemctl is-active --quiet "$SERVER_UNIT" || exit 0
# Fetch again before shutdown: skip if remote changed back, became divergent,
# or new protected modifications appeared during the countdown.
refresh_target || exit 0
if [ -n "$changes" ]; then
    check_stash_paths || fail "Unsafe tracked/untracked path collision; leaving server running."
fi
ack_fresh || fail "ezannounce heartbeat unavailable; not stopping the server."
systemctl is-active --quiet "$SERVER_UNIT" || exit 0

log "Deploying $old -> $new"
restart_pending=1
systemctl stop "$SERVER_UNIT" || fail "Failed to stop server."
check_branch || fail "Branch/upstream changed during shutdown."
check_operation || fail "Another Git operation began during shutdown."
actual=$(git_run rev-parse --verify 'HEAD^{commit}') || fail "Cannot verify local commit."
[ "$actual" = "$old" ] || fail "Local commit changed during shutdown."
check_protected || fail "Protected data changed during shutdown."
changes=$(tracked_status) || fail "Cannot read repository status after shutdown."
if [ -n "$changes" ]; then
    [ "$LOCAL_CHANGES" = stash ] || fail "Tracked files changed during shutdown."
    check_stash_paths || fail "Unsafe tracked/untracked path collision; refusing to stash."
    log_lines "Preparing to stash:" "$changes"
    stash_before=$(git_run rev-parse --verify -q refs/stash || :)
    stash_label="ONB repo-monitor $token"
    stash_started=1
    stash_status=0
    # No -u/-a: preserve untracked and ignored files. Only the stash commit
    # uses a fallback identity, so a headless droplet need not configure one.
    git_update -c user.name="ONB Repo Monitor" -c user.email="repo-monitor@localhost" stash push -m "$stash_label" -- || stash_status=$?
    discover_stash || fail "Could not verify a new stash; refusing deployment."
    log_stash || fail "Could not log retained stash."
    [ "$stash_status" -eq 0 ] || fail "Git stash failed."
    clean_tracked || fail "Tracked modifications remain after stashing."
fi
# Do not overwrite untracked or ignored runtime files.
git_update merge --ff-only --no-edit --no-overwrite-ignore -- "$new" ||
    fail "Fast-forward failed; no forced reset will be attempted."
deployed=$(git_run rev-parse --verify 'HEAD^{commit}') || fail "Cannot verify deployed commit."
[ "$deployed" = "$new" ] || fail "Deployed commit did not match the fetched update."
# Remove the warning BEFORE starting the new server (no stale restart warning).
rm -f -- "$NOTICE" || fail "Cannot remove completed announcement."
notice_active=0
log "Updated checkout to $deployed; starting server with existing service configuration."
systemctl start "$SERVER_UNIT" || fail "Failed to start updated server."
restart_pending=0
log "Update complete; start requested. The server service manages crash recovery."

MONITOR_SH

printf '%s\n' "$MARKER" "$SERVER_UNIT" "$REPO_DIR" "$GIT_USER" "$BRANCH" "$UPSTREAM" "$REMOTE" "$FETCH_TIMEOUT" "$LOCAL_CHANGES" "$NOTICE_SECONDS" "$NOTICE_ACK_TIMEOUT" "$SERVER_USER" "$PROTECTED_PATHS" > "$TEMP_DIR/$MONITOR.conf"

cat > "$TEMP_DIR/$MONITOR_UNIT" <<EOF
$MARKER
[Unit]
Description=Git update monitor for $SERVICE_NAME
Wants=network-online.target
After=network-online.target

[Service]
Type=oneshot
RuntimeDirectory=$MONITOR
RuntimeDirectoryMode=0755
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
printf 'Local changes: %s; in-game notice: %s seconds\n' "$LOCAL_CHANGES" "$NOTICE_SECONDS"
printf 'Install updated ezannounce scripts and restart the ONB service once before automatic updates.\n'
printf 'Check now:   sudo systemctl start %s\n' "$MONITOR_UNIT"
printf 'Timer:       sudo systemctl status %s\n' "$TIMER"
printf 'Logs:        sudo journalctl -u %s -f\n' "$MONITOR_UNIT"
printf 'Disable:     sudo systemctl disable --now %s\n' "$TIMER"
