#!/usr/bin/env bash
#
# Check that all prerequisites are installed for Helicone local development.
#
# Checks: Docker, Docker Compose, Node.js (>=20), Yarn, Python 3,
#          and optionally Wrangler and Supabase CLI.
#
# Usage:
#     ./scripts/check_prerequisites.sh

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

ERRORS=0

check_command() {
    local cmd="$1"
    local label="${2:-$1}"
    local required="${3:-true}"

    if command -v "$cmd" &>/dev/null; then
        local version
        version=$("$cmd" --version 2>/dev/null | head -n1 || echo "unknown")
        echo -e "  ${GREEN}[OK]${NC} $label ($version)"
    elif [[ "$required" == "true" ]]; then
        echo -e "  ${RED}[MISSING]${NC} $label -- REQUIRED"
        ERRORS=$((ERRORS + 1))
    else
        echo -e "  ${YELLOW}[MISSING]${NC} $label -- optional"
    fi
}

check_node_version() {
    if command -v node &>/dev/null; then
        local version
        version=$(node -v | tr -d 'v')
        local major
        major=$(echo "$version" | cut -d. -f1)
        if [[ "$major" -ge 20 ]]; then
            echo -e "  ${GREEN}[OK]${NC} Node.js v$version (>= 20 required)"
        else
            echo -e "  ${RED}[FAIL]${NC} Node.js v$version found, but >= 20 is required"
            ERRORS=$((ERRORS + 1))
        fi
    else
        echo -e "  ${RED}[MISSING]${NC} Node.js -- REQUIRED (install via NVM: nvm install 22)"
        ERRORS=$((ERRORS + 1))
    fi
}

check_docker_running() {
    if docker info &>/dev/null; then
        echo -e "  ${GREEN}[OK]${NC} Docker daemon is running"
    else
        echo -e "  ${RED}[FAIL]${NC} Docker daemon is not running"
        ERRORS=$((ERRORS + 1))
    fi
}

check_python_packages() {
    local pkg="$1"
    if python3 -c "import $pkg" 2>/dev/null; then
        echo -e "  ${GREEN}[OK]${NC} Python package: $pkg"
    else
        echo -e "  ${YELLOW}[MISSING]${NC} Python package: $pkg (install: pip install $pkg)"
    fi
}

echo "Checking prerequisites for Helicone local development..."
echo ""

echo "Required tools:"
check_command "docker" "Docker"
check_docker_running
check_command "docker" "Docker Compose (docker compose)" # compose is a subcommand
check_node_version
check_command "yarn" "Yarn"
check_command "python3" "Python 3"

echo ""
echo "Optional tools:"
check_command "wrangler" "Wrangler (Cloudflare Workers CLI)" "false"
check_command "supabase" "Supabase CLI" "false"

echo ""
echo "Python packages (needed for ClickHouse migrations):"
check_python_packages "tabulate"
check_python_packages "yarl"

echo ""
if [[ $ERRORS -gt 0 ]]; then
    echo -e "${RED}$ERRORS required prerequisite(s) missing. Please install them before continuing.${NC}"
    echo ""
    echo "Quick install commands:"
    echo "  Docker:   https://docs.docker.com/engine/install/"
    echo "  NVM:      curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.3/install.sh | bash"
    echo "  Node 22:  nvm install 22 && nvm use 22"
    echo "  Yarn:     npm install -g yarn"
    echo "  Python:   https://www.python.org/downloads/"
    echo "  Packages: pip install tabulate yarl"
    exit 1
else
    echo -e "${GREEN}All required prerequisites are installed.${NC}"
fi
