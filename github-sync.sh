#!/bin/sh
# GitHub Folder Sync v3.3 — POSIX shell compatible (sh or bash).
# Place this file in the server root. Only scripts/_DEBUGGING/ is synced.

REPO_URL="https://github.com/ninjaman255/ONB-Server-Logs-Repo"
BRANCH="main"
REPO_SUBDIR="TheBlock"

# Resolve relative to the script, not cron's or the caller's working directory.
SERVER_ROOT=$(CDPATH= cd -P -- "$(dirname -- "$0")" && pwd -P) || exit 1
SCRIPT_PATH="$SERVER_ROOT/$(basename -- "$0")"
SOURCE_DIR="$SERVER_ROOT/scripts/_DEBUGGING"
SYNC_ID=$(printf '%s' "$SCRIPT_PATH" | cksum | awk '{print $1}')
CRON_TAG="github-sync:$SYNC_ID"
LOG_DIR="${XDG_STATE_HOME:-${HOME:-$SERVER_ROOT}/.local/state}/github-sync"
LOG_FILE="$LOG_DIR/$SYNC_ID.log"
WORK_DIR=''
SCHEDULE_FILE=''

fail() {
    printf 'ERROR: %s\n' "$*" >&2
    return 1
}

cleanup() {
    if [ -n "$WORK_DIR" ]; then
        rm -rf -- "$WORK_DIR" || printf 'WARNING: Could not remove %s\n' "$WORK_DIR" >&2
        WORK_DIR=''
    fi
    if [ -n "$SCHEDULE_FILE" ]; then
        rm -f -- "$SCHEDULE_FILE"
        SCHEDULE_FILE=''
    fi
}
trap 'cleanup' 0
trap 'exit 130' INT
trap 'exit 143' TERM
trap 'exit 129' HUP

validate_destination() {
    case "$REPO_SUBDIR" in
        ''|.) return 0 ;;
        /*|*/|*//*|*[!a-zA-Z0-9._/-]*)
            fail 'REPO_SUBDIR must be a safe relative path.'; return 1 ;;
    esac
    case "/$REPO_SUBDIR/" in
        */../*|*/./*|*/.[gG][iI][tT]/*)
            fail 'REPO_SUBDIR cannot contain ., .. or .git segments.'; return 1 ;;
    esac
    return 0
}

check_setup() {
    validate_destination || return 1
    if [ ! -d "$SOURCE_DIR" ] || [ -L "$SERVER_ROOT/scripts" ] || [ -L "$SOURCE_DIR" ]; then
        fail "Expected a real directory: $SOURCE_DIR (no symlinks)."
        return 1
    fi
    for dependency in git rsync mktemp; do
        if ! command -v "$dependency" >/dev/null 2>&1; then
            fail "Missing dependency: $dependency. On Debian/Ubuntu: sudo apt install git rsync"
            return 1
        fi
    done
    return 0
}

# Report the failing operation and its original exit code.
step_failed() {
    printf 'ERROR: %s failed (exit status %s). See command output above.\n' "$1" "$2" >&2
    return "$2"
}

sync_worker() {
    check_setup || return 1
    WORK_DIR=$(mktemp -d) || { fail 'Could not create temporary directory'; return 1; }
    repo_dir="$WORK_DIR/repo"
    destination="$repo_dir"
    stage_path='.'
    if [ -n "$REPO_SUBDIR" ] && [ "$REPO_SUBDIR" != '.' ]; then
        destination="$repo_dir/$REPO_SUBDIR"
        stage_path="$REPO_SUBDIR"
    fi
    # Unattended sync must not hang on a terminal credential prompt.
    GIT_TERMINAL_PROMPT=0
    export GIT_TERMINAL_PROMPT
    printf 'Source: %s\nRepository: %s (%s)\nDestination: %s\n' "$SOURCE_DIR" "$REPO_URL" "$BRANCH" "${REPO_SUBDIR:-/}"
    printf '%s...\n' 'Cloning repository'
    git clone --single-branch --branch "$BRANCH" "$REPO_URL" "$repo_dir" || { step_failed 'Cloning repository' "$?"; return $?; }
    check_dir="$destination"
    while [ "$check_dir" != "$repo_dir" ]; do
        if [ -L "$check_dir" ]; then
            fail "Repository destination contains a symlink: $check_dir"
            return 1
        fi
        check_dir=$(dirname -- "$check_dir") || return 1
    done
    printf '%s...\n' 'Creating destination'
    mkdir -p -- "$destination" || { step_failed 'Creating destination' "$?"; return $?; }
    # Additive only. Never follow/copy links, special files, or nested Git metadata.
    printf '%s...\n' 'Copying debugging files'
    rsync -a --no-links --no-devices --no-specials --exclude='.git' --exclude='.env' "$SOURCE_DIR/" "$destination/" || { step_failed 'Copying debugging files' "$?"; return $?; }
    printf '%s...\n' 'Staging debugging files'
    git -C "$repo_dir" add -A -f -- "$stage_path" || { step_failed 'Staging debugging files' "$?"; return $?; }
    git -C "$repo_dir" diff --cached --quiet
    diff_status=$?
    case "$diff_status" in
        0) printf 'No changes to upload.\n'; return 0 ;;
        1) ;;
        *) fail "Could not check staged changes (exit status $diff_status)."; return "$diff_status" ;;
    esac
    printf '%s...\n' 'Setting commit name'
    git -C "$repo_dir" config --local user.name 'Server Sync Bot' || { step_failed 'Setting commit name' "$?"; return $?; }
    printf '%s...\n' 'Setting commit email'
    git -C "$repo_dir" config --local user.email 'server-sync@users.noreply.github.com' || { step_failed 'Setting commit email' "$?"; return $?; }
    printf '%s...\n' 'Committing logs'
    git -C "$repo_dir" commit -m "Automatic sync $(date '+%Y-%m-%d %H:%M:%S')" || { step_failed 'Committing logs' "$?"; return $?; }
    attempt=1
    while [ "$attempt" -le 3 ]; do
        printf 'Pushing changes (attempt %s/3)...\n' "$attempt"
        git -C "$repo_dir" push origin "$BRANCH"
        push_status=$?
        if [ "$push_status" -eq 0 ]; then
            printf 'SUCCESS: Changes pushed to %s.\n' "${REPO_SUBDIR:-repository root}"
            return 0
        fi
        if [ "$attempt" -eq 3 ]; then
            fail "Push failed after 3 attempts (exit status $push_status). Check GitHub credentials, permissions and network output above. GitHub requires authenticated write access."
            return "$push_status"
        fi
        printf '%s...\n' 'Fetching latest branch'
        git -C "$repo_dir" fetch origin "$BRANCH" || { step_failed 'Fetching latest branch' "$?"; return $?; }
        printf 'Rebasing concurrent changes...\n'
        if git -C "$repo_dir" rebase "origin/$BRANCH"; then
            :
        else
            rebase_status=$?
            step_failed 'Rebasing concurrent changes' "$rebase_status"
            git -C "$repo_dir" rebase --abort >/dev/null 2>&1 || :
            fail 'Concurrent changes conflict; resolve manually.'
            return 1
        fi
        attempt=$((attempt + 1))
    done
    return 1
}

sync_now() {
    sync_worker
    sync_status=$?
    cleanup
    return "$sync_status"
}

require_cron() {
    command -v crontab >/dev/null 2>&1 || { fail 'crontab unavailable. Install/enable cron to use scheduling.'; return 1; }
}

# Single-quote paths for cron's shell; cron interprets percent separately.
quote_for_shell() {
    printf "'"
    printf '%s' "$1" | sed "s/'/'\\\\''/g"
    printf "'"
}

change_schedule() {
    new_expression=${1:-}
    require_cron || return 1
    SCHEDULE_FILE=$(mktemp) || return 1
    # Only remove the entry for this script. Preserve unrelated jobs.
    crontab -l 2>/dev/null | grep -Fv " # $CRON_TAG" > "$SCHEDULE_FILE" || :
    if [ -n "$new_expression" ]; then
        mkdir -p -- "$LOG_DIR" || { cleanup; return 1; }
        cron_cmd="/bin/sh $(quote_for_shell "$SCRIPT_PATH") --sync >> $(quote_for_shell "$LOG_FILE") 2>&1"
        cron_cmd=$(printf '%s' "$cron_cmd" | sed 's/%/\\%/g')
        printf '%s %s # %s\n' "$new_expression" "$cron_cmd" "$CRON_TAG" >> "$SCHEDULE_FILE" || { cleanup; return 1; }
    fi
    if crontab "$SCHEDULE_FILE"; then
        cleanup
        if [ -n "$new_expression" ]; then
            printf 'Automatic sync enabled: %s\nLog: %s\n' "$new_expression" "$LOG_FILE"
        else
            printf 'Automatic sync disabled for this script.\n'
        fi
        return 0
    fi
    cleanup
    fail 'Could not update crontab.'
}

install_schedule() {
    printf '\nChoose how often to sync:\n  1) Every 15 minutes\n  2) Every 30 minutes\n  3) Every hour\n  4) Daily at 2:00 AM\n  5) Cancel\nChoice [1-5]: '
    IFS= read -r selection || return 0
    case "$selection" in
        1) expression='*/15 * * * *' ;;
        2) expression='*/30 * * * *' ;;
        3) expression='0 * * * *' ;;
        4) expression='0 2 * * *' ;;
        5) return 0 ;;
        *) fail 'Invalid choice.'; return 1 ;;
    esac
    change_schedule "$expression"
}

show_status() {
    require_cron || return 1
    entry=$(crontab -l 2>/dev/null | grep -F " # $CRON_TAG" || :)
    if [ -n "$entry" ]; then
        printf 'Scheduled job: %s\nLog: %s\n' "$entry" "$LOG_FILE"
    else
        printf 'No automatic sync is configured for this script.\n'
    fi
}

case "${1:-}" in
    --sync) sync_now; exit $? ;;
    --check) check_setup && printf 'Setup OK. Source: %s\n' "$SOURCE_DIR"; exit $? ;;
    --debug) set -x; sync_now; exit $? ;;
    --install-schedule) install_schedule; exit $? ;;
    --remove-schedule) change_schedule ''; exit $? ;;
    --status) show_status; exit $? ;;
    '') ;;
    *) printf 'Usage: %s [--sync|--check|--debug|--install-schedule|--remove-schedule|--status]\n' "$0"; exit 2 ;;
esac

while :; do
    printf '\n===== GitHub Sync v3.3 (Linux/macOS) =====\nSource: %s\nDestination: %s\n' "$SOURCE_DIR" "${REPO_SUBDIR:-repository root}"
    printf '1) Sync now\n2) Enable/change automatic sync\n3) Disable automatic sync\n4) View schedule status\n5) Exit\nChoice [1-5]: '
    IFS= read -r choice || exit 0
    case "$choice" in
        1) sync_now || printf 'Sync failed; see the error above.\n' ;;
        2) install_schedule ;;
        3) change_schedule '' ;;
        4) show_status ;;
        5) exit 0 ;;
        *) printf 'Invalid choice.\n' ;;
    esac
done
