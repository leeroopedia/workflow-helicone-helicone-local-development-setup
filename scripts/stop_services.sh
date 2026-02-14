#!/usr/bin/env bash
#
# Stop Helicone application services started by start_services.sh.
#
# Usage:
#     ./scripts/stop_services.sh --log-dir /path/to/helicone/.helicone-logs

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info()  { echo -e "${BLUE}[INFO]${NC}  $*"; }
log_ok()    { echo -e "${GREEN}[OK]${NC}    $*"; }

LOG_DIR=""

while [[ $# -gt 0 ]]; do
    case "$1" in
        --log-dir) LOG_DIR="$2"; shift 2 ;;
        *)         shift ;;
    esac
done

if [[ -z "$LOG_DIR" ]]; then
    echo "Usage: $0 --log-dir /path/to/.helicone-logs"
    exit 1
fi

stop_service() {
    local name="$1"
    local pidfile="$LOG_DIR/${name}.pid"

    if [[ -f "$pidfile" ]]; then
        local pid
        pid=$(cat "$pidfile")
        if kill -0 "$pid" 2>/dev/null; then
            kill "$pid"
            log_ok "Stopped $name (PID: $pid)"
        else
            log_info "$name (PID: $pid) is not running."
        fi
        rm -f "$pidfile"
    else
        log_info "No PID file found for $name."
    fi
}

stop_service "jawn"
stop_service "web"

log_ok "All application services stopped."
