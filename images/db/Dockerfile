FROM postgres:16

ENV POSTGRES_DB=appdb

COPY pg_hba.conf /etc/postgresql/pg_hba.conf
COPY init/       /docker-entrypoint-initdb.d/
RUN chmod 755 /docker-entrypoint-initdb.d/03-app.sh

CMD ["postgres", \
     "-c", "hba_file=/etc/postgresql/pg_hba.conf", \
     "-c", "listen_addresses=*", \
     "-c", "password_encryption=scram-sha-256", \
     "-c", "log_connections=on", \
     "-c", "log_disconnections=on", \
     "-c", "log_statement=all"]
