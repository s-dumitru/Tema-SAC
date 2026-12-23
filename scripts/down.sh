#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

if [[ -f topology.clab.yml ]]; then
    containerlab destroy -t topology.clab.yml --cleanup || true
fi

if iptables -L DOCKER-USER >/dev/null 2>&1; then
    for br in br-wan br-dmz br-lan; do
        while iptables -C DOCKER-USER -i "$br" -j ACCEPT 2>/dev/null; do
            iptables -D DOCKER-USER -i "$br" -j ACCEPT
        done
        while iptables -C DOCKER-USER -o "$br" -j ACCEPT 2>/dev/null; do
            iptables -D DOCKER-USER -o "$br" -j ACCEPT
        done
    done
fi

for br in br-wan br-dmz br-lan; do
    if ip link show "$br" >/dev/null 2>&1; then
        ip link set "$br" down || true
        ip link delete "$br" type bridge || true
    fi
done

echo "Lab torn down and bridges cleaned up."
