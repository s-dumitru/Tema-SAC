FROM debian:bookworm-slim

RUN apt-get update \
 && apt-get install -y --no-install-recommends rsyslog iproute2 logrotate \
 && rm -rf /var/lib/apt/lists/* \
 && mkdir -p /var/log/remote /var/spool/rsyslog

COPY entrypoint.sh /entrypoint.sh

RUN chmod 700 /entrypoint.sh \
 && find / -xdev -type f -perm /6000 -exec chmod ug-s {} + 2>/dev/null || true

EXPOSE 514/udp 514/tcp
ENTRYPOINT ["/entrypoint.sh"]
