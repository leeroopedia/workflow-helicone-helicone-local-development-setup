#!/usr/bin/env bash
#
# Start Helicone infrastructure services via Docker Compose.
#
# Wraps the helicone-compose.sh helper or falls back to plain
# docker compose with profile flags.
#
# Usage:
#     ./scripts/start_infrastructure.sh --repo /path/to/helicone [--profile infra]

set -euo pipefail

BLUE='\033[0;34m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

log_info()  { echo -e "${BLUE}[INFO]${NC}  $*"; }
log_ok()    { echo -e "${GREEN}[OK]${NC}    $*"; }
log_warn()  { echo -e "${YELLOW}[WARN]${NC}  $*"; }
log_error() { echo -e "${RED}[ERROR]${NC} $*"; }

HELICONE_REPO=""
PROFILE="infra"

while [[ $# -gt 0 ]]; do
    case "$1" in
        --repo)    HELICONE_REPO="$2"; shift 2 ;;
        --profile) PROFILE="$2"; shift 2 ;;
        *)         shift ;;
    esac
done

if [[ -z "$HELICONE_REPO" ]]; then
    echo "Usage: $0 --repo /path/to/helicone [--profile infra|helicone|dev|all]"
    exit 1
fi

DOCKER_DIR="$HELICONE_REPO/docker"
COMPOSE_HELPER="$DOCKER_DIR/helicone-compose.sh"

if [[ ! -f "$DOCKER_DIR/docker-compose.yml" ]]; then
    log_error "docker-compose.yml not found in $DOCKER_DIR"
    exit 1
fi

# Use the helicone-compose.sh helper if available
if [[ -x "$COMPOSE_HELPER" ]]; then
    log_info "Using helicone-compose.sh helper (profile: $PROFILE)..."
    cd "$DOCKER_DIR"
    bash "$COMPOSE_HELPER" "$PROFILE" up
else
    log_info "Starting docker compose (profile: $PROFILE)..."
    cd "$DOCKER_DIR"

    case "$PROFILE" in
        infra)
            docker compose up -d
            ;;
        helicone)
            docker compose --profile include-helicone up -d
            ;;
        dev)
            docker compose --profile dev up -d
            ;;
        workers)
            docker compose --profile workers up -d
            ;;
        all)
            docker compose --profile include-helicone --profile workers --profile kafka up -d
            ;;
        *)
            log_error "Unknown profile: $PROFILE"
            exit 1
            ;;
    esac
fi

log_ok "Docker services started."

# Wait for health checks
log_info "Waiting for services to become healthy..."
TIMEOUT=120
ELAPSED=0
INTERVAL=5

while [[ $ELAPSED -lt $TIMEOUT ]]; do
    HEALTHY=true

    # Check ClickHouse
    if ! curl -sf http://localhost:18123/ping >/dev/null 2>&1; then
        HEALTHY=false
    fi

    # Check MinIO
    if ! curl -sf http://localhost:9000/minio/health/live >/dev/null 2>&1; then
        HEALTHY=false
    fi

    if [[ "$HEALTHY" == true ]]; then
        log_ok "All infrastructure services are healthy."
        exit 0
    fi

    sleep "$INTERVAL"
    ELAPSED=$((ELAPSED + INTERVAL))
    echo -n "."
done

echo ""
log_warn "Some services may not be healthy yet after ${TIMEOUT}s. Check with: docker ps"
