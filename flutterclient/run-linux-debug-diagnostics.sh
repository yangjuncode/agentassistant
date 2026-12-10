#!/bin/bash
# Launch the Linux Debug bundle and collect crash diagnostics.
#
# Each run gets its own directory under
#   ~/.local/state/agentassistant/diagnostics/<UTC timestamp>-<launcher pid>/
# containing:
#   system-info.txt    - uname, time, session/display vars, core ulimit + core_pattern
#   app.log            - merged stdout/stderr of the application
#   app.pid            - pid of the application process
#   exit-status.txt    - exit code, terminating signal, core file findings
#   coredumpctl-info.txt - `coredumpctl info` output (only when available)
#
# The app is not wrapped in a crash handler: signals such as SIGSEGV are left
# untouched so the kernel can still produce a core dump.
#
# Optional arguments are passed through to the application unchanged.

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
BUNDLE_DIR="$SCRIPT_DIR/build/linux/x64/debug/bundle"
EXECUTABLE="$BUNDLE_DIR/agentassistant-flutter"
STATE_DIR="$HOME/.local/state/agentassistant/diagnostics"

if [ ! -x "$EXECUTABLE" ]; then
    echo "Error: debug executable not found or not executable:"
    echo "    $EXECUTABLE"
    echo "Build it first with:"
    echo "    $SCRIPT_DIR/build-linux-debug-diagnostics.sh"
    exit 1
fi

if ! mkdir -p "$STATE_DIR"; then
    echo "Error: cannot create diagnostics directory: $STATE_DIR"
    exit 1
fi

RUN_DIR="$STATE_DIR/$(date -u +%Y%m%dT%H%M%SZ)-$$"
if ! mkdir -p "$RUN_DIR"; then
    echo "Error: cannot create run directory: $RUN_DIR"
    exit 1
fi

APP_LOG="$RUN_DIR/app.log"
PID_FILE="$RUN_DIR/app.pid"
STATUS_FILE="$RUN_DIR/exit-status.txt"

# --- system diagnostics (only explicitly non-credential variables) -----------
{
    echo "== uname =="
    uname -a
    echo
    echo "== time =="
    date -u "+%Y-%m-%dT%H:%M:%SZ (UTC)"
    date "+%Y-%m-%d %H:%M:%S %z (local)"
    echo
    echo "== session / display =="
    for VAR in DISPLAY WAYLAND_DISPLAY XDG_SESSION_TYPE XDG_CURRENT_DESKTOP KDE_SESSION_VERSION; do
        echo "$VAR=${!VAR-<unset>}"
    done
    echo
    echo "== core dumps =="
    echo "core ulimit (soft/hard): $(ulimit -Sc)/$(ulimit -Hc)"
    if [ -r /proc/sys/kernel/core_pattern ]; then
        echo "core_pattern: $(cat /proc/sys/kernel/core_pattern)"
    else
        echo "core_pattern: <not readable>"
    fi
    echo
    echo "== application =="
    echo "executable: $EXECUTABLE"
    echo "working directory: $RUN_DIR"
    echo "arguments: $*"
} > "$RUN_DIR/system-info.txt" 2>&1

echo "Diagnostics directory: $RUN_DIR"
echo "Launching: $EXECUTABLE $*"
echo "--------------------------------------------------------"

# Record the application pid by having the subshell write its own pid and then
# exec into the application, so the pid stays valid for coredumpctl. Output is
# merged and shown live while also being captured in app.log. cwd is the run
# directory so that a plain `core` file lands next to the other diagnostics.
( ulimit -c unlimited 2>/dev/null
  echo "$BASHPID" > "$PID_FILE"
  cd "$RUN_DIR" || exit 1
  exec "$EXECUTABLE" "$@"
) 2>&1 | tee -a "$APP_LOG"
APP_STATUS=${PIPESTATUS[0]}

APP_PID=$(cat "$PID_FILE" 2>/dev/null)

# --- result bookkeeping ------------------------------------------------------
{
    echo "exit_code: $APP_STATUS"
    if [ "$APP_STATUS" -gt 128 ]; then
        SIGNAL_NUM=$((APP_STATUS - 128))
        SIGNAL_NAME=$(kill -l "$SIGNAL_NUM" 2>/dev/null)
        echo "terminated_by_signal: ${SIGNAL_NUM} (${SIGNAL_NAME:-unknown})"
    else
        echo "terminated_by_signal: no"
    fi
    echo "app_pid: ${APP_PID:-unknown}"
    echo "log: $APP_LOG"

    CORE_FILES=$(find "$RUN_DIR" -maxdepth 1 -type f -name 'core*' 2>/dev/null)
    if [ -n "$CORE_FILES" ]; then
        echo "core_file:"
        echo "$CORE_FILES" | sed 's/^/    /'
    else
        echo "core_file: none in $RUN_DIR"
        if [ -r /proc/sys/kernel/core_pattern ]; then
            CORE_PATTERN=$(cat /proc/sys/kernel/core_pattern)
            case "$CORE_PATTERN" in
                \|*)
                    echo "core_note: core_pattern pipes dumps to a handler; check coredumpctl-info.txt or 'coredumpctl info ${APP_PID:-<pid>}'"
                    ;;
                *)
                    echo "core_note: core_pattern is '$CORE_PATTERN'; a dump may also exist in the crashing process working directory or /var/lib/systemd/coredump"
                    ;;
            esac
        fi
    fi
} > "$STATUS_FILE" 2>&1

# --- coredumpctl (best effort, never fatal) ----------------------------------
if [ "$APP_STATUS" -ne 0 ] && command -v coredumpctl > /dev/null 2>&1; then
    COREDUMPCTL_OUT=$(coredumpctl info ${APP_PID:+"$APP_PID"} 2>&1)
    COREDUMPCTL_STATUS=$?
    if [ -n "$COREDUMPCTL_OUT" ]; then
        {
            echo "coredumpctl exit status: $COREDUMPCTL_STATUS"
            echo
            echo "$COREDUMPCTL_OUT"
        } > "$RUN_DIR/coredumpctl-info.txt"
        echo "coredumpctl output saved to $RUN_DIR/coredumpctl-info.txt"
    fi
fi

echo "--------------------------------------------------------"
echo "Exit status: $APP_STATUS"
cat "$STATUS_FILE"
echo "--------------------------------------------------------"
echo "Full log: $APP_LOG"

exit "$APP_STATUS"
