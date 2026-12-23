FROM debian:bookworm-slim

RUN echo "deb http://deb.debian.org/debian bookworm-backports main" > /etc/apt/sources.list.d/backports.list \
 && apt-get update \
 && apt-get install -y --no-install-recommends \
      nftables \
      ulogd2 \
      rsyslog \
      iproute2 \
      tcpdump \
      ca-certificates \
      suricata-update \
 && apt-get install -y --no-install-recommends -t bookworm-backports \
      suricata \
 && rm -rf /var/lib/apt/lists/* \
 && mkdir -p /var/log/ulogd /var/log/suricata /etc/suricata/rules /var/spool/rsyslog

# Pre-download ET Open rules at build time because fw runs offline (network-mode: none).
RUN suricata-update --no-test || true

COPY entrypoint.sh /entrypoint.sh

RUN chmod 700 /entrypoint.sh \
 && find / -xdev -type f -perm /6000 -exec chmod ug-s {} + 2>/dev/null || true

ENTRYPOINT ["/entrypoint.sh"]
