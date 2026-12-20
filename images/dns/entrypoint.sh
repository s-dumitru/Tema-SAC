#!/bin/sh
set -e
mkdir -p /var/log/named
chown bind:bind /var/log/named
touch /var/log/named/query.log /var/log/named/security.log
chown bind:bind /var/log/named/*.log

# Trimite logurile DNS la serverul central de loguri (UDP 514).
tail -F /var/log/named/query.log    | logger -d -n "${LOG_SERVER:-10.20.20.30}" -P 514 -t named_query &
tail -F /var/log/named/security.log | logger -d -n "${LOG_SERVER:-10.20.20.30}" -P 514 -t named_security &

exec named -f -u bind -c /etc/bind/named.conf
