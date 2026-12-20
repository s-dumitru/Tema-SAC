#!/bin/bash
set -euo pipefail
: "${APP_DB_PASSWORD:?lipseste variabila APP_DB_PASSWORD}"

psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" \
     -v app_pw="$APP_DB_PASSWORD" <<'EOSQL'
REVOKE ALL ON DATABASE appdb    FROM PUBLIC;
REVOKE ALL ON DATABASE postgres FROM PUBLIC;

CREATE ROLE app LOGIN PASSWORD :'app_pw'
    NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION CONNECTION LIMIT 20;
GRANT CONNECT ON DATABASE appdb TO app;
GRANT USAGE   ON SCHEMA public  TO app;
GRANT SELECT  ON products       TO app;

CREATE FUNCTION check_login(p_user text, p_pass text)
RETURNS TABLE (id int, username text, role text)
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    SELECT u.id, u.username, u.role
    FROM users u
    WHERE u.username = p_user
      AND u.password_hash = crypt(p_pass, u.password_hash);
$$;
REVOKE ALL     ON FUNCTION check_login(text, text) FROM PUBLIC;
GRANT  EXECUTE ON FUNCTION check_login(text, text) TO app;
EOSQL
