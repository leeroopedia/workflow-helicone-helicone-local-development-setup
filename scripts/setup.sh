#!/usr/bin/env bash
#
# Helicone Local Development Setup - Main Orchestrator
#
# Runs the complete setup sequence: prerequisites check, environment
# configuration, infrastructure startup, database migrations, and
# application services launch.
#
# Usage:
#     ./scripts/setup.sh [OPTIONS]
#     ./scripts/setup.sh --skip-prereqs --profile infra
#     ./scripts/setup.sh --help

set -euo pipefail

# ---------------------------------------------------------------------------
# Constants
# ---------------------------------------------------------------------------
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
CONFIG_DIR="$PROJECT_ROOT/config"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Default configuration
HELICONE_REPO=""
PROFILE="infra"
SKIP_PREREQS=false
SKIP_MIGRATIONS=false
SKIP_SERVICES=false
SKIP_VERIFY=false

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------
log_info()  { echo -e "${BLUE}[INFO]${NC}  $*"; }
log_ok()    { echo -e "${GREEN}[OK]${NC}    $*"; }
log_warn()  { echo -e "${YELLOW}[WARN]${NC}  $*"; }
log_error() { echo -e "${RED}[ERROR]${NC} $*"; }

usage() {
    cat <<EOF
Helicone Local Development Setup

Usage: $(basename "$0") [OPTIONS]

Options:
    --repo PATH           Path to the cloned Helicone repository (required)
    --profile PROFILE     Docker Compose profile: infra, helicone, dev, all
                          (default: infra)
    --skip-prereqs        Skip prerequisite checks
    --skip-migrations     Skip database migrations
    --skip-services       Skip starting application services
    --skip-verify         Skip health verification
    -h, --help            Show this help message

Profiles:
    infra       Infrastructure only (PostgreSQL, ClickHouse, MinIO, Redis)
    helicone    Full stack (Infrastructure + Jawn + Web via Docker)
    dev         Development mode (Infrastructure + hot-reload containers)
    all         Everything (Helicone + Workers + Kafka)

Examples:
    # Full setup with bare-metal application services
    $(basename "$0") --repo ~/code/helicone --profile infra

    # Docker-only setup (no bare-metal services)
    $(basename "$0") --repo ~/code/helicone --profile helicone --skip-services

    # Skip prerequisites if already verified
    $(basename "$0") --repo ~/code/helicone --skip-prereqs
EOF
    exit 0
}

# ---------------------------------------------------------------------------
# Argument Parsing
# ---------------------------------------------------------------------------
while [[ $# -gt 0 ]]; do
    case "$1" in
        --repo)        HELICONE_REPO="$2"; shift 2 ;;
        --profile)     PROFILE="$2"; shift 2 ;;
        --skip-prereqs)    SKIP_PREREQS=true; shift ;;
        --skip-migrations) SKIP_MIGRATIONS=true; shift ;;
        --skip-services)   SKIP_SERVICES=true; shift ;;
        --skip-verify)     SKIP_VERIFY=true; shift ;;
        -h|--help)     usage ;;
        *)             log_error "Unknown option: $1"; usage ;;
    esac
done

if [[ -z "$HELICONE_REPO" ]]; then
    log_error "--repo is required. Provide the path to the Helicone repository."
    echo ""
    usage
fi

if [[ ! -d "$HELICONE_REPO" ]]; then
    log_error "Repository path does not exist: $HELICONE_REPO"
    exit 1
fi

HELICONE_REPO="$(cd "$HELICONE_REPO" && pwd)"

# ---------------------------------------------------------------------------
# Step 1: Prerequisites
# ---------------------------------------------------------------------------
if [[ "$SKIP_PREREQS" == false ]]; then
    log_info "Step 1/6: Checking prerequisites..."
    bash "$SCRIPT_DIR/check_prerequisites.sh"
    log_ok "Prerequisites verified."
else
    log_warn "Skipping prerequisite checks."
fi

# ---------------------------------------------------------------------------
# Step 2: Environment Configuration
# ---------------------------------------------------------------------------
log_info "Step 2/6: Configuring environment..."
bash "$SCRIPT_DIR/configure_env.sh" --repo "$HELICONE_REPO"
log_ok "Environment configured."

# ---------------------------------------------------------------------------
# Step 3: Start Infrastructure
# ---------------------------------------------------------------------------
log_info "Step 3/6: Starting infrastructure services (profile: $PROFILE)..."
bash "$SCRIPT_DIR/start_infrastructure.sh" --repo "$HELICONE_REPO" --profile "$PROFILE"
log_ok "Infrastructure services started."

# ---------------------------------------------------------------------------
# Step 4: Database Migrations
# ---------------------------------------------------------------------------
if [[ "$SKIP_MIGRATIONS" == false ]]; then
    log_info "Step 4/6: Running database migrations..."
    bash "$SCRIPT_DIR/run_migrations.sh" --repo "$HELICONE_REPO"
    log_ok "Database migrations applied."
else
    log_warn "Skipping database migrations."
fi

# ---------------------------------------------------------------------------
# Step 5: Start Application Services
# ---------------------------------------------------------------------------
if [[ "$SKIP_SERVICES" == false ]]; then
    log_info "Step 5/6: Starting application services..."
    bash "$SCRIPT_DIR/start_services.sh" --repo "$HELICONE_REPO"
    log_ok "Application services started."
else
    log_warn "Skipping application services (using Docker profile: $PROFILE)."
fi

# ---------------------------------------------------------------------------
# Step 6: Verification
# ---------------------------------------------------------------------------
if [[ "$SKIP_VERIFY" == false ]]; then
    log_info "Step 6/6: Verifying setup..."
    bash "$SCRIPT_DIR/verify_health.sh"
    log_ok "All health checks passed."
else
    log_warn "Skipping health verification."
fi

# ---------------------------------------------------------------------------
# Summary
# ---------------------------------------------------------------------------
echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  Helicone Local Setup Complete!${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo "  Dashboard:   http://localhost:3000"
echo "  Jawn API:    http://localhost:8585"
echo "  ClickHouse:  http://localhost:18123"
echo "  MinIO:       http://localhost:9001"
echo "  MailHog:     http://localhost:8025"
echo ""
echo "  Test login:  test@helicone.ai / password"
echo "  Admin login: admin@helicone.ai / password"
echo ""
echo "  Switch to 'Organization for Test' in the org selector"
echo "  to see test requests in the dashboard."
echo ""
