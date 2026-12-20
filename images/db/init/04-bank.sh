#!/bin/bash
# Date bancare FICTIVE pentru laborator: IBAN-uri cu banca inexistenta "SACB",
# numere de card = numere publice de TEST (Visa/Mastercard/Amex/Discover).
set -euo pipefail
: "${CARD_ENC_KEY:?lipseste variabila CARD_ENC_KEY}"

psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" \
     -v card_key="$CARD_ENC_KEY" <<'EOSQL'
CREATE TABLE accounts (
    id            serial PRIMARY KEY,
    user_id       int NOT NULL UNIQUE REFERENCES users(id),
    iban          text NOT NULL UNIQUE,
    balance       numeric(12,2) NOT NULL,
    card_pan_enc  bytea NOT NULL,      -- numarul cardului, criptat (pgp_sym_encrypt)
    card_last4    text NOT NULL,       -- doar ultimele 4 cifre, in clar
    card_exp      text NOT NULL        -- CVV-ul NU se stocheaza niciodata
);

CREATE TABLE transactions (
    id          serial PRIMARY KEY,
    account_id  int NOT NULL REFERENCES accounts(id),
    ts          timestamptz NOT NULL,
    description text NOT NULL,
    amount      numeric(12,2) NOT NULL
);

INSERT INTO accounts (user_id, iban, balance, card_pan_enc, card_last4, card_exp)
SELECT u.id, v.iban, v.balance, pgp_sym_encrypt(v.pan, :'card_key'), right(v.pan, 4), v.exp
FROM (VALUES
    ('admin', 'RO19SACB5260181590830166', 152340.75, '4111111111111111', '09/29'),
    ('ana',   'RO57SACB1318609139099603',   8420.10, '5555555555554444', '03/28'),
    ('mihai', 'RO05SACB0824628194821993',   1275.00, '4012888888881881', '11/27'),
    ('ioana', 'RO66SACB5181909378657975',  23999.99, '378282246310005',  '06/30'),
    ('test',  'RO71SACB4323194875749118',     12.34, '6011111111111117', '01/28')
) AS v(username, iban, balance, pan, exp)
JOIN users u ON u.username = v.username;

INSERT INTO transactions (account_id, ts, description, amount)
SELECT a.id, t.ts::timestamptz, t.descr, t.amount
FROM (VALUES
    ('ana',   '2026-12-01 09:12', 'Salariu',                    6500.00),
    ('ana',   '2026-12-03 18:40', 'Supermarket',                -312.45),
    ('ana',   '2026-12-07 12:05', 'Transfer catre mihai',       -200.00),
    ('mihai', '2026-12-07 12:05', 'Transfer de la ana',          200.00),
    ('mihai', '2026-12-09 20:15', 'Abonament streaming',         -59.99),
    ('ioana', '2026-12-02 08:00', 'Chirie',                    -2100.00),
    ('ioana', '2026-12-10 14:30', 'Vanzare echipament',         3400.00),
    ('admin', '2026-12-05 10:00', 'Plata furnizor',           -18000.00),
    ('admin', '2026-12-11 16:20', 'Incasare client',           42500.00),
    ('test',  '2026-12-12 11:11', 'Plata test',                   -1.00)
) AS t(username, ts, descr, amount)
JOIN users u    ON u.username = t.username
JOIN accounts a ON a.user_id  = u.id;

-- app NU primeste drepturi pe accounts/transactions. Vede doar date mascate,
-- prin functii, si niciodata numarul complet al cardului.
CREATE FUNCTION my_account(p_user_id int)
RETURNS TABLE (iban_masked text, balance numeric, card_masked text, card_exp text)
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    SELECT left(a.iban, 4) || ' **** **** **** ' || right(a.iban, 4),
           a.balance,
           '**** **** **** ' || a.card_last4,
           a.card_exp
    FROM accounts a
    WHERE a.user_id = p_user_id;
$$;

CREATE FUNCTION my_transactions(p_user_id int)
RETURNS TABLE (ts timestamptz, description text, amount numeric)
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    SELECT t.ts, t.description, t.amount
    FROM transactions t
    JOIN accounts a ON a.id = t.account_id
    WHERE a.user_id = p_user_id
    ORDER BY t.ts DESC
    LIMIT 20;
$$;

REVOKE ALL     ON FUNCTION my_account(int)      FROM PUBLIC;
REVOKE ALL     ON FUNCTION my_transactions(int) FROM PUBLIC;
GRANT  EXECUTE ON FUNCTION my_account(int)      TO app;
GRANT  EXECUTE ON FUNCTION my_transactions(int) TO app;
EOSQL
