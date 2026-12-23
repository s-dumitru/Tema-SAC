#!/usr/bin/env bash
set -euo pipefail

# Forward incoming TCP/UDP traffic on the GCP VM's external NIC to ContainerLab fw (203.0.113.1),
# preserving the attacker's real source IP for firewall/IDS/web logs.
# Exclude the Blue Team SSH management port (default 22).
#
# Usage:
#   sudo ./scripts/gcp-wan-forward.sh [--remove]
# Optional env vars:
#   EXT_IF=ens4       (auto-detected from default route if unset)
#   SSH_PORT=22       (management SSH port kept on the GCP host)
#   FW_WAN_IP=203.0.113.1
#   WAN_BRIDGE=br-wan

FW_WAN_IP="${FW_WAN_IP:-203.0.113.1}"
WAN_BRIDGE="${WAN_BRIDGE:-br-wan}"
SSH_PORT="${SSH_PORT:-22}"
EXT_IF="${EXT_IF:-$(ip route show default | awk '/default/ {print $5; exit}')}"

if [[ -z "$EXT_IF" ]]; then
    echo "ERROR: Could not auto-detect external interface. Set EXT_IF explicitly." >&2
    exit 1
fi

MODE="add"
if [[ "${1:-}" == "--remove" ]]; then
    MODE="remove"
elif [[ $# -gt 0 ]]; then
    echo "Usage: $0 [--remove]" >&2
    exit 1
fi

rule_op() {
    local table="$1"
    shift
    if [[ "$MODE" == "add" ]]; then
        if ! iptables -t "$table" -C "$@" 2>/dev/null; then
            iptables -t "$table" -A "$@"
        fi
    else
        while iptables -t "$table" -C "$@" 2>/dev/null; do
            iptables -t "$table" -D "$@"
        done
    fi
}

if [[ "$MODE" == "add" ]]; then
    sysctl -w net.ipv4.ip_forward=1 >/dev/null
    echo "Applying WAN DNAT forwarding: $EXT_IF -> $FW_WAN_IP (excluding host TCP/$SSH_PORT)..."
else
    echo "Removing WAN DNAT forwarding rules for $EXT_IF -> $FW_WAN_IP..."
fi

# DNAT all incoming TCP (except SSH) and all UDP to the firewall container WAN IP.
rule_op nat PREROUTING -i "$EXT_IF" -p tcp ! --dport "$SSH_PORT" -j DNAT --to-destination "$FW_WAN_IP"
rule_op nat PREROUTING -i "$EXT_IF" -p udp -j DNAT --to-destination "$FW_WAN_IP"

# Permit forwarded traffic between external NIC and br-wan (no MASQUERADE so source IPs stay intact).
if [[ "$MODE" == "add" ]]; then
    iptables -C FORWARD -i "$EXT_IF" -o "$WAN_BRIDGE" -d "$FW_WAN_IP" -j ACCEPT 2>/dev/null \
        || iptables -I FORWARD 1 -i "$EXT_IF" -o "$WAN_BRIDGE" -d "$FW_WAN_IP" -j ACCEPT
    iptables -C FORWARD -i "$WAN_BRIDGE" -o "$EXT_IF" -s "$FW_WAN_IP" -j ACCEPT 2>/dev/null \
        || iptables -I FORWARD 1 -i "$WAN_BRIDGE" -o "$EXT_IF" -s "$FW_WAN_IP" -j ACCEPT
else
    while iptables -C FORWARD -i "$EXT_IF" -o "$WAN_BRIDGE" -d "$FW_WAN_IP" -j ACCEPT 2>/dev/null; do
        iptables -D FORWARD -i "$EXT_IF" -o "$WAN_BRIDGE" -d "$FW_WAN_IP" -j ACCEPT
    done
    while iptables -C FORWARD -i "$WAN_BRIDGE" -o "$EXT_IF" -s "$FW_WAN_IP" -j ACCEPT 2>/dev/null; do
        iptables -D FORWARD -i "$WAN_BRIDGE" -o "$EXT_IF" -s "$FW_WAN_IP" -j ACCEPT
    done
fi

echo "Done ($MODE)."
