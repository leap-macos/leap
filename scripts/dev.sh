#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

RELEASE_ID="io.github.blink-macos.blink"
DEV_ID="$RELEASE_ID.dev"
DEV_APP="build/Blink Dev.app"

is_running() {
    [ -n "$(lsappinfo find "bundleid=$1")" ]
}

quit_app() {
    is_running "$1" || return 0
    osascript -e "quit app id \"$1\"" >/dev/null 2>&1 || true
    for _ in $(seq 50); do
        is_running "$1" || return 0
        sleep 0.1
    done
    echo "warning: $1 did not quit" >&2
}

./scripts/build-app.sh --dev | grep '^signed with'

RELEASE_PATH=""
if is_running "$RELEASE_ID"; then
    RELEASE_PATH=$(lsappinfo info -only bundlepath "$(lsappinfo find "bundleid=$RELEASE_ID")" \
        | sed -n 's/.*="\(.*\)"$/\1/p')
    echo "quitting installed Blink"
    quit_app "$RELEASE_ID"
fi
quit_app "$DEV_ID"

LOG_PID=""
cleanup() {
    trap - EXIT INT TERM
    set +e
    echo
    quit_app "$DEV_ID"
    if [ -n "$LOG_PID" ]; then
        kill "$LOG_PID" 2>/dev/null
    fi
    if [ -n "$RELEASE_PATH" ]; then
        echo "reopening $RELEASE_PATH"
        open "$RELEASE_PATH"
    fi
}
trap cleanup EXIT
trap 'exit 130' INT TERM

log stream --style compact --level info --predicate "subsystem == \"$DEV_ID\"" &
LOG_PID=$!

open "$DEV_APP"
echo "Blink Dev is running. Press Ctrl+C to stop it and return to the installed Blink."
wait "$LOG_PID"
