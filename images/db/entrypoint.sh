#!/bin/sh
set -e

LOG_SERVER="${LOG_SERVER:-10.20.20.30}"
LOG_FILE="/var/log/postgresql/postgresql.log"

mkdir -p /var/log/postgresql
touch "$LOG_FILE"
chown -R postgres:postgres /var/log/postgresql

# Wait for ContainerLab network configuration before opening the syslog UDP socket.
(
    while ! ip route get "$LOG_SERVER" >/dev/null 2>&1; do
        sleep 1
    done
    while true; do
        tail -n 0 -F "$LOG_FILE" 2>/dev/null \
            | logger -d -n "$LOG_SERVER" -P 514 -t postgres_db 2>/dev/null || true
        sleep 2
    done
) &

exec docker-entrypoint.sh "$@"
