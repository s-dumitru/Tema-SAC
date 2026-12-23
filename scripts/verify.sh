#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

PASS=0
FAIL=0

ok() {
    echo "  [PASS] $1"
    PASS=$((PASS + 1))
}

bad() {
    echo "  [FAIL] $1"
    FAIL=$((FAIL + 1))
}

echo "Waiting for firewall (nftables + Suricata) to finish starting..."
for _ in $(seq 1 60); do
    if docker exec clab-sac-lab-fw nft list table inet filter >/dev/null 2>&1 \
       && docker exec clab-sac-lab-fw grep -qi "engine started" /var/log/suricata/suricata.log 2>/dev/null; then
        break
    fi
    sleep 1
done

echo "=== 1. Positive Connectivity Tests (Host/WAN -> fw -> DMZ -> DB) ==="
if command -v dig >/dev/null 2>&1; then
    expected_dns_ip="${PUBLIC_IP:-35.228.177.66}"
    dns_out="$(dig +time=2 +tries=1 +short @203.0.113.1 www.sac.lab || true)"
    if [[ "$dns_out" == "$expected_dns_ip" ]]; then
        ok "DNS resolves www.sac.lab -> ${expected_dns_ip}"
    else
        bad "DNS lookup failed (expected '${expected_dns_ip}', got: '${dns_out}')"
    fi
else
    echo "  [SKIP] 'dig' not installed on host"
fi

body="$(curl -fsS --max-time 4 http://203.0.113.1/ || true)"
if echo "$body" | grep -q "iPhone\|Samsung\|Magazin telefoane"; then
    ok "HTTP GET http://203.0.113.1/ returns products from PostgreSQL"
else
    bad "HTTP GET http://203.0.113.1/ did not return expected catalog page"
fi

# Generate a failed login + scanner UA so we can verify web-error.log and fw-suricata.log.
curl -fsS --max-time 4 -A "nikto/test-verify" -d "username=verify_probe&password=wrong" http://203.0.113.1/login.php >/dev/null 2>&1 || true
ok "Sent test failed login and scanner User-Agent probe to trigger telemetry"

echo
echo "=== 2. Negative Isolation Tests (should all be blocked) ==="
check_blocked_host_tcp() {
    local target="$1"
    local port="$2"
    local label="$3"
    if timeout 2 bash -c "echo >/dev/tcp/${target}/${port}" >/dev/null 2>&1; then
        bad "$label (unexpectedly reachable)"
    else
        ok "$label (blocked)"
    fi
}

check_blocked_host_tcp 203.0.113.1 22   "WAN -> fw:22"
check_blocked_host_tcp 203.0.113.1 5432 "WAN -> fw:5432 (DB not exposed)"

check_blocked_container_tcp() {
    local container="$1"
    local target="$2"
    local port="$3"
    local label="$4"
    if ! docker exec "$container" sh -c "command -v bash >/dev/null 2>&1"; then
        echo "  [SKIP] $label (bash not found in $container)"
        return
    fi
    if docker exec "$container" bash -c "timeout 2 bash -c 'echo >/dev/tcp/${target}/${port}'" >/dev/null 2>&1; then
        bad "$label (unexpectedly reachable)"
    else
        ok "$label (blocked)"
    fi
}

check_blocked_container_tcp clab-sac-lab-web 203.0.113.254 80   "web -> WAN egress (anti reverse shell)"
check_blocked_container_tcp clab-sac-lab-web 10.20.20.30   22   "web -> logs:22"
check_blocked_container_tcp clab-sac-lab-web 10.20.20.20   22   "web -> db:22"
check_blocked_container_tcp clab-sac-lab-dns 10.20.20.20   5432 "dns -> db:5432"

echo
echo "=== 3. Central Log Telemetry Tests (logs-data/) ==="
LOG_FILES=(web-access.log web-error.log dns-query.log db-postgres.log fw-nft.log fw-suricata.log)
for _ in $(seq 1 15); do
    all_ready=1
    for f in "${LOG_FILES[@]}"; do
        if [[ ! -s "logs-data/${f}" ]]; then
            all_ready=0
            break
        fi
    done
    [[ "$all_ready" -eq 1 ]] && break
    sleep 1
done

for f in "${LOG_FILES[@]}"; do
    if [[ -s "logs-data/${f}" ]]; then
        ok "logs-data/${f} exists and is non-empty ($(wc -l < "logs-data/${f}") lines)"
    else
        bad "logs-data/${f} is missing or empty"
    fi
done

echo
echo "=== Summary: ${PASS} passed, ${FAIL} failed ==="
[[ "$FAIL" -eq 0 ]]
