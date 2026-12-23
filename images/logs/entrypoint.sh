#!/bin/sh
set -e

mkdir -p /var/log/remote /var/spool/rsyslog
rm -f /run/rsyslogd.pid

exec rsyslogd -n -x -f /etc/rsyslog.conf
