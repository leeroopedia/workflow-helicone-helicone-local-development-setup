#!/usr/bin/env bash
#
# Start a Helicone Worker proxy using Wrangler for local development.
#
# Usage:
#     ./scripts/start_worker.sh --repo /path/to/helicone --type GATEWAY_API
#     ./scripts/start_worker.sh --repo /path/to/helicone --type OPENAI_PROXY

set -euo pipefail

BLUE='\033[0;34m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

log_info()  { echo -e "${BLUE}[INFO]${NC}  $*"; }
log_ok()    { echo -e "${GREEN}[OK]${NC}    $*"; }
log_error() { echo -e "${RED}[ERROR]${NC} $*"; }

HELICONE_REPO=""
WORKER_TYPE=""

while [[ $# -gt 0 ]]; do
    case "$1" in
        --repo) HELICONE_REPO="$2"; shift 2 ;;
        --type) WORKER_TYPE="$2"; shift 2 ;;
        *)      shift ;;
    esac
done

if [[ -z "$HELICONE_REPO" || -z "$WORKER_TYPE" ]]; then
    echo "Usage: $0 --repo /path/to/helicone --type WORKER_TYPE"
    echo ""
    echo "Worker Types and Ports:"
    echo "  OPENAI_PROXY     -> port 8787"
    echo "  HELICONE_API     -> port 8788"
    echo "  GATEWAY_API      -> port 8789"
    echo "  ANTHROPIC_PROXY  -> port 8790"
    echo "  GENERATE_API     -> port 8791"
    exit 1
fi

# Map worker type to port
case "$WORKER_TYPE" in
    OPENAI_PROXY)    PORT=8787 ;;
    HELICONE_API)    PORT=8788 ;;
    GATEWAY_API)     PORT=8789 ;;
    ANTHROPIC_PROXY) PORT=8790 ;;
    GENERATE_API)    PORT=8791 ;;
    *)
        log_error "Unknown worker type: $WORKER_TYPE"
        echo "Valid types: OPENAI_PROXY, HELICONE_API, GATEWAY_API, ANTHROPIC_PROXY, GENERATE_API"
        exit 1
        ;;
esac

WORKER_DIR="$HELICONE_REPO/worker"

if [[ ! -d "$WORKER_DIR" ]]; then
    log_error "Worker directory not found: $WORKER_DIR"
    exit 1
fi

cd "$WORKER_DIR"

if ! command -v wrangler &>/dev/null && ! command -v npx &>/dev/null; then
    log_error "Neither wrangler nor npx found. Install wrangler: npm install -g wrangler"
    exit 1
fi

log_info "Installing worker dependencies..."
yarn install --frozen-lockfile 2>/dev/null || yarn install

log_info "Starting $WORKER_TYPE worker on port $PORT..."
npx wrangler dev --var "WORKER_TYPE:$WORKER_TYPE" --port "$PORT"
