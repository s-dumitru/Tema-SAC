FROM debian:bookworm-slim

RUN apt-get update \
 && apt-get install -y --no-install-recommends nginx php8.2-fpm php8.2-pgsql iproute2 \
 && rm -rf /var/lib/apt/lists/*

COPY nginx-site.conf   /etc/nginx/sites-available/default
COPY php-hardening.ini /etc/php/8.2/fpm/conf.d/99-hardening.ini
COPY www.conf          /etc/php/8.2/fpm/pool.d/www.conf
COPY app/              /var/www/app/
COPY entrypoint.sh     /entrypoint.sh
COPY harden.sh         /tmp/harden.sh

RUN sh /tmp/harden.sh && rm /tmp/harden.sh

EXPOSE 80
ENTRYPOINT ["/entrypoint.sh"]
