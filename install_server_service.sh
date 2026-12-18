#!/bin/sh
# Install a persistent systemd service for a foreground Linux server executable.
# Edit the configuration below, then run: sudo sh install_server_service.sh
set -eu

MODE=${1:-install}
case "$MODE" in
    install|--print-unit) [ "$#" -le 1 ] || { echo "Usage: $0 [--print-unit]" >&2; exit 2; } ;;
    *) echo "Usage: $0 [--print-unit]" >&2; exit 2 ;;
esac

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)

# ------------------------ CONFIGURATION ------------------------
SERVICE_NAME="net-battle-server"
EXECUTABLE="$SCRIPT_DIR/net_battle_server"
WORKING_DIRECTORY="$SCRIPT_DIR"

# Defaults to the account that originally invoked sudo, or the current account.
RUN_AS="${SUDO_USER:-$(id -un)}"
RESTART_DELAY=5

# Arguments passed to the executable. Use 'set --' for no arguments.
set -- -p 1928
# ---------------------------------------------------------------

die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

# Reject malformed unit values and paths before creating a system service.
check_line() {
    case "$1" in
        *'
'*|*"$(printf '\r')"*) die "Configuration values must not contain newlines or carriage returns." ;;
    esac
}

case "$SERVICE_NAME" in
    ''|*[!a-zA-Z0-9_.-]*|.*|-*) die "Choose a valid SERVICE_NAME (without .service)." ;;
    *.service) die "Omit the .service extension from SERVICE_NAME." ;;
esac
case "$EXECUTABLE" in /*) ;; *) die "EXECUTABLE must be an absolute path." ;; esac
case "$WORKING_DIRECTORY" in /*) ;; *) die "WORKING_DIRECTORY must be an absolute path." ;; esac
case "$EXECUTABLE" in *'$'*) die "EXECUTABLE cannot contain a dollar sign." ;; esac
case "$WORKING_DIRECTORY" in *' '|*"$(printf '\t')") die "WORKING_DIRECTORY cannot end in whitespace." ;; esac
case "$RUN_AS" in ''|*[!a-zA-Z0-9_.-]*|-*) die "Choose a valid Linux RUN_AS username." ;; esac
case "$RESTART_DELAY" in ''|*[!0-9]*) die "RESTART_DELAY must be a whole number of seconds." ;; esac
[ "$RESTART_DELAY" -ge 1 ] || die "RESTART_DELAY must be at least 1 second."

check_line "$EXECUTABLE"
check_line "$WORKING_DIRECTORY"
[ -f "$EXECUTABLE" ] && [ -x "$EXECUTABLE" ] || die "Executable not found or not executable: $EXECUTABLE"
[ -d "$WORKING_DIRECTORY" ] || die "Working directory not found: $WORKING_DIRECTORY"
id "$RUN_AS" >/dev/null 2>&1 || die "User does not exist: $RUN_AS"

# systemd uses its own command-line parsing, not shell parsing.
# Escape backslashes, double quotes and specifiers; escape dollar signs
# in arguments so they are not expanded as environment variables.
quote_exec() {
    check_line "$1"
    printf '"%s"' "$(printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' -e 's/%/%%/g')"
}
quote_arg() {
    check_line "$1"
    quote_exec "$(printf '%s' "$1" | sed 's/\$/$$/g')"
}

EXEC_LINE=$(quote_exec "$EXECUTABLE")
for arg do
    EXEC_LINE="$EXEC_LINE $(quote_arg "$arg")"
done
UNIT_WORKDIR=$(printf '%s' "$WORKING_DIRECTORY" | sed 's/%/%%/g')

UNIT="$SERVICE_NAME.service"
UNIT_PATH="/etc/systemd/system/$UNIT"

print_unit() {
    cat <<EOF
# Managed by install_server_service.sh
[Unit]
Description=Persistent Linux server ($SERVICE_NAME)
Wants=network-online.target
After=network-online.target
StartLimitIntervalSec=0

[Service]
Type=simple
User=$RUN_AS
WorkingDirectory=$UNIT_WORKDIR
ExecStart=$EXEC_LINE
Restart=always
RestartSec=${RESTART_DELAY}s
KillSignal=SIGTERM
TimeoutStopSec=30s
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
EOF
}

if [ "$MODE" = "--print-unit" ]; then
    print_unit
    exit 0
fi

[ "$(id -u)" -eq 0 ] || die "Run with sudo: sudo sh $0"
command -v systemctl >/dev/null 2>&1 || die "This installer requires systemd."
[ -d /run/systemd/system ] || die "systemd is not running as the system service manager."

if [ "$RUN_AS" = root ]; then
    printf 'WARNING: The server will run as root. For better isolation, set RUN_AS to a dedicated unprivileged account.\n' >&2
fi

# Protect unrelated existing services from accidental replacement.
if [ -e "$UNIT_PATH" ] || [ -L "$UNIT_PATH" ]; then
    [ ! -L "$UNIT_PATH" ] && grep -Fxq '# Managed by install_server_service.sh' "$UNIT_PATH" ||
        die "An unrelated service already exists at $UNIT_PATH. Choose another SERVICE_NAME."
fi

TEMP_DIR=$(mktemp -d)
trap 'rm -rf -- "$TEMP_DIR"' EXIT
trap 'exit 1' HUP INT TERM
print_unit > "$TEMP_DIR/$UNIT"

if command -v systemd-analyze >/dev/null 2>&1; then
    systemd-analyze verify "$TEMP_DIR/$UNIT" || die "systemd rejected the generated service."
fi

install -m 0644 "$TEMP_DIR/$UNIT" "$UNIT_PATH"
systemctl daemon-reload
systemctl enable "$UNIT"
systemctl restart "$UNIT"

printf '\nService installed and started: %s\n' "$UNIT"
printf 'Automatic restart delay: %s seconds\n' "$RESTART_DELAY"
printf 'Status:  sudo systemctl status %s\n' "$UNIT"
printf 'Logs:    sudo journalctl -u %s -f\n' "$UNIT"
printf 'Stop:    sudo systemctl stop %s\n' "$UNIT"
printf 'Disable: sudo systemctl disable --now %s\n' "$UNIT"
