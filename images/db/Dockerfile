FROM postgres:16

ENV POSTGRES_DB=appdb

RUN apt-get update \
 && apt-get install -y --no-install-recommends iproute2 bsdutils \
 && rm -rf /var/lib/apt/lists/* \
 && mkdir -p /var/log/postgresql \
 && chown postgres:postgres /var/log/postgresql

COPY pg_hba.conf   /etc/postgresql/pg_hba.conf
COPY init/         /docker-entrypoint-initdb.d/
COPY entrypoint.sh /usr/local/bin/db-entrypoint.sh
RUN chmod 755 /docker-entrypoint-initdb.d/*.sh \
 && chmod 700 /usr/local/bin/db-entrypoint.sh

ENTRYPOINT ["/usr/local/bin/db-entrypoint.sh"]
CMD ["postgres", \
     "-c", "hba_file=/etc/postgresql/pg_hba.conf", \
     "-c", "listen_addresses=*", \
     "-c", "password_encryption=scram-sha-256", \
     "-c", "logging_collector=on", \
     "-c", "log_directory=/var/log/postgresql", \
     "-c", "log_filename=postgresql.log", \
     "-c", "log_connections=on", \
     "-c", "log_disconnections=on", \
     "-c", "log_statement=all"]
