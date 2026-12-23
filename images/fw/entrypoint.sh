#!/bin/sh
set -eu

mkdir -p /var/log/ulogd /var/log/suricata /var/spool/rsyslog /run/suricata
touch /var/log/ulogd/nftables.log /var/log/suricata/eve.json
rm -f /run/rsyslogd.pid /run/ulogd.pid /run/suricata.pid

# Wait until ContainerLab assigns IPv4 addresses to eth1 (WAN), eth2 (DMZ), and eth3 (LAN).
wait_for_iface_ip() {
    iface="$1"
    while ! ip -4 addr show dev "$iface" 2>/dev/null | grep -q 'inet '; do
        sleep 1
    done
}

wait_for_iface_ip eth1
wait_for_iface_ip eth2
wait_for_iface_ip eth3

# Enable routing and load nftables policy.
echo 1 > /proc/sys/net/ipv4/ip_forward
nft -f /etc/nftables.conf

# Start NFLOG daemon and syslog forwarder (-x disables reverse-DNS stalls in isolated lab).
ulogd -d -c /etc/ulogd.conf
rsyslogd -x -f /etc/rsyslog.conf

# Include ET Open rules if they were fetched at image build time.
EXTRA_RULES=""
if [ -s /var/lib/suricata/rules/suricata.rules ]; then
    EXTRA_RULES="-s /var/lib/suricata/rules/suricata.rules"
fi

# shellcheck disable=SC2086
exec suricata -c /etc/suricata/suricata.yaml --af-packet $EXTRA_RULES
