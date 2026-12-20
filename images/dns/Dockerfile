FROM debian:bookworm-slim

RUN apt-get update \
 && apt-get install -y --no-install-recommends bind9 bsdutils iproute2 \
 && rm -rf /var/lib/apt/lists/*

COPY named.conf    /etc/bind/named.conf
COPY db.sac.lab    /etc/bind/db.sac.lab
COPY entrypoint.sh /entrypoint.sh

RUN chown root:bind /etc/bind/named.conf /etc/bind/db.sac.lab \
 && chmod 640 /etc/bind/named.conf /etc/bind/db.sac.lab \
 && chmod 700 /entrypoint.sh
RUN find / -xdev -type f -perm /6000 -exec chmod ug-s {} + 2>/dev/null || true

EXPOSE 53/udp 53/tcp
ENTRYPOINT ["/entrypoint.sh"]
