#!/bin/sh
set -e

LOG_SERVER="${LOG_SERVER:-10.20.20.30}"

mkdir -p /var/log/named
chown bind:bind /var/log/named
touch /var/log/named/query.log /var/log/named/security.log
chown bind:bind /var/log/named/*.log

# Wait for ContainerLab network configuration before opening the syslog UDP socket.
forward_log() {
    file="$1"
    tag="$2"
    (
        while ! ip route get "$LOG_SERVER" >/dev/null 2>&1; do
            sleep 1
        done
        while true; do
            tail -n 0 -F "$file" 2>/dev/null \
                | logger -d -n "$LOG_SERVER" -P 514 -t "$tag" 2>/dev/null || true
            sleep 2
        done
    ) &
}

forward_log /var/log/named/query.log    named_query
forward_log /var/log/named/security.log named_security

exec named -f -u bind -c /etc/bind/named.conf
