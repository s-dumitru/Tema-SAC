#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

if [[ ! -f .env ]]; then
    echo "ERROR: .env is missing. Copy .env.example to .env and set strong passwords." >&2
    exit 1
fi

if [[ ! -f configs/web/config.php ]]; then
    echo "ERROR: configs/web/config.php is missing. Copy configs/web/config.php.example and match APP_DB_PASSWORD." >&2
    exit 1
fi

# Ensure www-data (gid 33) inside the web container can read config.php when bind-mounted.
chmod 644 configs/web/config.php
mkdir -p logs-data

# Load and export secrets + lab posture toggles.
set -a
# shellcheck disable=SC1091
source .env
export WEB_IMAGE="${WEB_IMAGE:-sac/web:latest}"
export WEAK_WEB="${WEAK_WEB:-suid-find}"
export DB_WEAK="${DB_WEAK:-off}"
set +a

: "${POSTGRES_PASSWORD:?POSTGRES_PASSWORD must be set in .env}"
: "${APP_DB_PASSWORD:?APP_DB_PASSWORD must be set in .env}"
: "${CARD_ENC_KEY:?CARD_ENC_KEY must be set in .env}"

# Ensure host bridges exist before ContainerLab attaches veth pairs.
ensure_bridge() {
    local br="$1"
    if ! ip link show "$br" >/dev/null 2>&1; then
        ip link add "$br" type bridge
    fi
    ip link set "$br" up
}

ensure_bridge br-wan
ensure_bridge br-dmz
ensure_bridge br-lan

if ! ip -4 addr show dev br-wan | grep -q '203\.0\.113\.254/24'; then
    ip addr add 203.0.113.254/24 dev br-wan
fi

# Allow traffic across lab bridges even when Docker enables br_netfilter.
if iptables -L DOCKER-USER >/dev/null 2>&1; then
    for br in br-wan br-dmz br-lan; do
        iptables -C DOCKER-USER -i "$br" -j ACCEPT 2>/dev/null || iptables -I DOCKER-USER 1 -i "$br" -j ACCEPT
        iptables -C DOCKER-USER -o "$br" -j ACCEPT 2>/dev/null || iptables -I DOCKER-USER 1 -o "$br" -j ACCEPT
    done
fi

echo "Building container images (WEAK_WEB=$WEAK_WEB, DB_WEAK=$DB_WEAK)..."
docker build --build-arg "WEAK_WEB=${WEAK_WEB}" -t sac/web:latest images/web
docker build -t sac/dns:latest  images/dns
docker build -t sac/db:latest   images/db
docker build -t sac/logs:latest images/logs
docker build -t sac/fw:latest   images/fw

echo "Deploying ContainerLab topology (WEB_IMAGE=$WEB_IMAGE)..."
containerlab deploy -t topology.clab.yml --reconfigure

echo "Done. Run 'sudo ./scripts/verify.sh' to validate connectivity, isolation, and logging."
