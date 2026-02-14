#!/usr/bin/env bash
#
# Start Helicone application services (Jawn backend, Web frontend)
# in background processes with logging.
#
# Usage:
#     ./scripts/start_services.sh --repo /path/to/helicone
#     ./scripts/start_services.sh --repo /path/to/helicone --web-port 3000

set -euo pipefail

BLUE='\033[0;34m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

log_info()  { echo -e "${BLUE}[INFO]${NC}  $*"; }
log_ok()    { echo -e "${GREEN}[OK]${NC}    $*"; }
log_warn()  { echo -e "${YELLOW}[WARN]${NC}  $*"; }

HELICONE_REPO=""
WEB_PORT=3000
JAWN_PORT=8585
LOG_DIR=""

while [[ $# -gt 0 ]]; do
    case "$1" in
        --repo)      HELICONE_REPO="$2"; shift 2 ;;
        --web-port)  WEB_PORT="$2"; shift 2 ;;
        --jawn-port) JAWN_PORT="$2"; shift 2 ;;
        --log-dir)   LOG_DIR="$2"; shift 2 ;;
        *)           shift ;;
    esac
done

if [[ -z "$HELICONE_REPO" ]]; then
    echo "Usage: $0 --repo /path/to/helicone [--web-port 3000] [--jawn-port 8585]"
    exit 1
fi

if [[ -z "$LOG_DIR" ]]; then
    LOG_DIR="$HELICONE_REPO/.helicone-logs"
fi
mkdir -p "$LOG_DIR"

# ---------------------------------------------------------------------------
# Install dependencies
# ---------------------------------------------------------------------------
log_info "Installing Jawn dependencies..."
cd "$HELICONE_REPO/valhalla/jawn"
yarn install --frozen-lockfile 2>/dev/null || yarn install

log_info "Installing Web dependencies..."
cd "$HELICONE_REPO/web"
yarn install --frozen-lockfile 2>/dev/null || yarn install

# ---------------------------------------------------------------------------
# Start Jawn (Backend API)
# ---------------------------------------------------------------------------
log_info "Starting Jawn backend on port $JAWN_PORT..."
cd "$HELICONE_REPO/valhalla/jawn"
PORT="$JAWN_PORT" nohup yarn dev > "$LOG_DIR/jawn.log" 2>&1 &
JAWN_PID=$!
echo "$JAWN_PID" > "$LOG_DIR/jawn.pid"
log_ok "Jawn started (PID: $JAWN_PID, log: $LOG_DIR/jawn.log)"

# ---------------------------------------------------------------------------
# Start Web (Frontend)
# ---------------------------------------------------------------------------
log_info "Starting Web frontend on port $WEB_PORT..."
cd "$HELICONE_REPO/web"
nohup yarn dev:local -p "$WEB_PORT" > "$LOG_DIR/web.log" 2>&1 &
WEB_PID=$!
echo "$WEB_PID" > "$LOG_DIR/web.pid"
log_ok "Web started (PID: $WEB_PID, log: $LOG_DIR/web.log)"

# ---------------------------------------------------------------------------
# Summary
# ---------------------------------------------------------------------------
echo ""
log_info "Application services started in background."
log_info "Logs directory: $LOG_DIR"
echo ""
echo "  Jawn API:  http://localhost:$JAWN_PORT  (PID: $JAWN_PID)"
echo "  Web UI:    http://localhost:$WEB_PORT   (PID: $WEB_PID)"
echo ""
echo "  View logs:  tail -f $LOG_DIR/jawn.log"
echo "              tail -f $LOG_DIR/web.log"
echo ""
echo "  Stop services:  ./scripts/stop_services.sh --log-dir $LOG_DIR"
