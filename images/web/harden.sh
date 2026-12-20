#!/bin/sh
set -eu
# codul aplicatiei: proprietar root, www-data doar citeste
chown -R root:root /var/www/app
find /var/www/app -type d -exec chmod 755 {} +
find /var/www/app -type f -exec chmod 644 {} +
# directorul pentru credentialele DB
mkdir -p /etc/app
chown root:www-data /etc/app
chmod 750 /etc/app
# www-data fara shell
usermod -s /usr/sbin/nologin www-data
# fara binare SUID/SGID
find / -xdev -type f -perm /6000 -exec chmod ug-s {} + 2>/dev/null || true
# entrypoint executabil doar de root
chown root:root /entrypoint.sh
chmod 700 /entrypoint.sh
